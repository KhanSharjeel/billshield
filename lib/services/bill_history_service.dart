import 'dart:math';

import 'package:billshield/database/app_database.dart';
import 'package:billshield/models/bill_calculation.dart';
import 'package:billshield/services/hive_storage_service.dart';
import 'package:billshield/services/supabase_sync_service.dart';

class BillHistoryService {
  static Future<void> _write = Future.value();

  static Future<T> _serialize<T>(Future<T> Function() operation) {
    final result = _write.then((_) => operation());
    _write = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  static String _newId() {
    final random = Random.secure();
    return 'estimate-${List.generate(16, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')).join()}';
  }

  static BillCalculation prepare(BillCalculation bill, {bool restore = false}) {
    final owner = bill.id == null && !restore
        ? SupabaseSyncService.signedInUserId
        : bill.ownerId;
    return bill.copyWith(
      id: restore ? _newId() : bill.id ?? _newId(),
      ownerId: owner,
    );
  }

  static Future<bool> save(BillCalculation bill) => _serialize(() async {
        final owner = bill.ownerId;
        if (owner != null && owner != SupabaseSyncService.signedInUserId) {
          throw StateError('The signed-in account changed.');
        }
        await HiveStorageService.saveBill(bill);
        return owner != null && await SupabaseSyncService.saveBill(bill);
      });

  static Future<({List<BillCalculation> bills, bool cloudAvailable})>
      load() async {
    final owner = SupabaseSyncService.signedInUserId;
    final device = HiveStorageService.getSavedBills();
    final stored = <String, BillCalculation>{
      for (final bill in device) bill.id!: bill,
    };
    final recordedTimestamps = device.map((bill) => bill.timestamp).toSet();
    try {
      for (final bill in await AppDatabase.instance.getSavedBills()) {
        if (!recordedTimestamps.contains(bill.timestamp) && bill.id != null) {
          stored.putIfAbsent(bill.id!, () => bill);
        }
      }
    } catch (_) {
      // Hive remains the primary store for new estimates.
    }
    var cloudAvailable = false;
    if (owner != null) {
      try {
        for (final bill
            in await SupabaseSyncService.fetchBills(surfaceErrors: true)) {
          if (bill.id != null) stored.putIfAbsent(bill.id!, () => bill);
        }
        cloudAvailable = true;
      } catch (_) {
        // Display device estimates when the cloud cannot be reached.
      }
    }
    if (owner != SupabaseSyncService.signedInUserId) return load();
    return (
      bills: stored.values.toList()
        ..sort((a, b) => b.timestamp.compareTo(a.timestamp)),
      cloudAvailable: cloudAvailable,
    );
  }

  static Future<void> delete(BillCalculation bill) => _serialize(() async {
        final id = bill.id!;
        final owner = bill.ownerId;
        if (owner != null &&
            (owner != SupabaseSyncService.signedInUserId ||
                !await SupabaseSyncService.deleteBill(id))) {
          throw StateError('Could not remove this estimate from the cloud.');
        }
        if (id.startsWith('device-') || id.startsWith('estimate-')) {
          await HiveStorageService.deleteSavedEstimate(id);
        } else if (int.tryParse(id) != null) {
          await AppDatabase.instance.deleteBill(id);
        }
      });
}
