import 'package:hive_flutter/hive_flutter.dart';
import 'package:billshield/models/appliance_item.dart';
import 'package:billshield/models/bill_calculation.dart';
import 'package:billshield/services/supabase_service.dart';

class HiveStorageService {
  static const String _billsBoxName = 'saved_bills';
  static const String _workspaceBoxName = 'active_workspace';

  static Future<void> init() async {
    await Hive.initFlutter();
    await Hive.openBox(_billsBoxName);
    await Hive.openBox(_workspaceBoxName);
  }

  static Box get _billsBox => Hive.box(_billsBoxName);
  static Box get _workspaceBox => Hive.box(_workspaceBoxName);

  static Future<void> saveBill(BillCalculation calculation) async {
    final id = calculation.id;
    if (id != null && id.startsWith('estimate-')) {
      await _billsBox.put(id, calculation.toMap());
    } else {
      await _billsBox.add(calculation.toMap());
    }
  }

  static List<BillCalculation> getSavedBills() {
    final owner = SupabaseService.client?.auth.currentUser?.id;
    return [
      for (final entry in _billsBox.toMap().entries)
        if (entry.value is Map)
          BillCalculation.fromMap(entry.value).copyWith(
            id: entry.key is String ? entry.key as String : 'device-${entry.key}',
          ),
    ].where((bill) => bill.ownerId == null || bill.ownerId == owner).toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
  }

  static Future<void> deleteSavedEstimate(String id) async {
    if (id.startsWith('estimate-')) {
      await _billsBox.delete(id);
    } else if (id.startsWith('device-')) {
      await _billsBox.delete(int.parse(id.substring('device-'.length)));
    }
  }

  static Future<void> deleteBillAt(int reversedIndex) async {
    final actualIndex = _billsBox.length - 1 - reversedIndex;
    if (actualIndex >= 0 && actualIndex < _billsBox.length) {
      await _billsBox.deleteAt(actualIndex);
    }
  }

  static Future<void> clearAllBills() async {
    await _billsBox.clear();
  }

  static Future<void> saveWorkspace({
    required String provider,
    required List<ApplianceItem> appliances,
    required double fpaRate,
    required double qtaRate,
    required double fixedCharges,
    required bool includeMeterRent,
    bool includeTvFee = false,
    bool isThreePhase = false,
    bool is6MonthUnprotectedLocked = false,
  }) async {
    await _workspaceBox.putAll({
      'provider': provider,
      'appliances': appliances.map((a) => a.toMap()).toList(),
      'fpaRate': fpaRate,
      'qtaRate': qtaRate,
      'fixedCharges': fixedCharges,
      'includeMeterRent': includeMeterRent,
      'includeTvFee': includeTvFee,
      'isThreePhase': isThreePhase,
      'is6MonthUnprotectedLocked': is6MonthUnprotectedLocked,
    });
  }

  static Map<String, dynamic>? loadWorkspace() {
    if (_workspaceBox.isEmpty) return null;
    final rawAppliances = _workspaceBox.get('appliances');
    final parsedAppliances = rawAppliances is List
        ? rawAppliances
            .whereType()
            .map((m) => ApplianceItem.fromMap(m))
            .toList()
        : <ApplianceItem>[];

    return {
      'provider': _workspaceBox.get('provider') as String?,
      'appliances': parsedAppliances,
      'fpaRate': (_workspaceBox.get('fpaRate') as num?)?.toDouble() ?? 2.50,
      'qtaRate': (_workspaceBox.get('qtaRate') as num?)?.toDouble() ?? 1.75,
      'fixedCharges':
          (_workspaceBox.get('fixedCharges') as num?)?.toDouble() ?? 0.0,
      'includeMeterRent':
          _workspaceBox.get('includeMeterRent') as bool? ?? true,
      'includeTvFee': _workspaceBox.get('includeTvFee') as bool? ?? false,
      'isThreePhase': _workspaceBox.get('isThreePhase') as bool? ?? false,
      'is6MonthUnprotectedLocked':
          _workspaceBox.get('is6MonthUnprotectedLocked') as bool? ?? false,
    };
  }
}
