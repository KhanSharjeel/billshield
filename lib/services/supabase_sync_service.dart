import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:billshield/models/bill_calculation.dart';
import 'package:billshield/services/supabase_service.dart';

class SupabaseSyncService {
  static String? get signedInUserId => SupabaseService.client?.auth.currentUser?.id;

  static Future<bool> checkConnection() async {
    final client = SupabaseService.client;
    if (client == null || signedInUserId == null) return false;
    try {
      await client.from('electricity_bills').select('id,client_ref').limit(1)
          .timeout(const Duration(seconds: 8));
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<List<BillCalculation>> fetchBills({bool surfaceErrors = false}) async {
    final client = SupabaseService.client;
    if (client == null) return [];
    try {
      final userId = client.auth.currentUser?.id;
      if (userId == null) return [];
      final query = client.from('electricity_bills').select()
          .eq('user_id', userId).order('created_at', ascending: false);

      final List<dynamic> data = await query.timeout(const Duration(seconds: 8));
      if (signedInUserId != userId) return [];
      return data.map((item) {
        final map = item as Map<String, dynamic>;
        final snapshot = map['calculation'];
        if (snapshot is Map) {
          return BillCalculation.fromMap(snapshot).copyWith(
            id: (map['client_ref'] ?? map['id']).toString(),
            ownerId: userId,
          );
        }
        return BillCalculation(
          id: map['id']?.toString(),
          ownerId: userId,
          provider: map['provider'] as String? ?? 'IESCO',
          totalUnits: (map['total_units'] as num?)?.toDouble() ?? 0.0,
          peakUnits: (map['peak_units'] as num?)?.toDouble() ?? 0.0,
          offPeakUnits: ((map['total_units'] as num?)?.toDouble() ?? 0.0) - ((map['peak_units'] as num?)?.toDouble() ?? 0.0),
          isProtected: map['is_protected'] as bool? ?? true,
          isThreePhase: map['meter_type'] == 'Three-Phase',
          excessUnitsOverProtected: 0.0,
          estimatedSavingsIfProtected: 0.0,
          baseEnergyCharge: 0.0,
          fpaCharge: 0.0,
          qtaCharge: 0.0,
          fixedCharges: 0.0,
          meterRent: 0.0,
          tvFee: 35.0,
          electricityDuty: 0.0,
          gstAndDuties: 0.0,
          totalBill: (map['total_bill_pkr'] as num?)?.toDouble() ?? 0.0,
          timestamp: DateTime.tryParse(map['created_at'] as String? ?? '') ?? DateTime.now(),
        );
      }).toList();
    } catch (e) {
      if (surfaceErrors) rethrow;
      debugPrint('Could not load cloud estimates.');
      return [];
    }
  }

  static Future<bool> saveBill(BillCalculation calculation) async {
    final client = SupabaseService.client;
    if (client == null) return false;
    try {
      final userId = client.auth.currentUser?.id;
      final id = calculation.id;
      if (userId == null || calculation.ownerId != userId || id == null) return false;
      final freshEstimate = id.startsWith('estimate-');
      await client.from('electricity_bills').upsert({
        'user_id': userId,
        if (freshEstimate) 'client_ref': id else 'id': id,
        'calculation': calculation.toMap(),
        'provider': calculation.provider,
        'total_units': calculation.totalUnits,
        'peak_units': calculation.peakUnits,
        'total_bill_pkr': calculation.totalBill,
        'is_protected': calculation.isProtected,
        'meter_type': calculation.isThreePhase ? 'Three-Phase' : 'Single-Phase',
      }, onConflict: freshEstimate ? 'user_id,client_ref' : 'id')
          .timeout(const Duration(seconds: 8));
      return true;
    } catch (e) {
      debugPrint('Could not save estimate to the cloud.');
      return false;
    }
  }
  static Future<bool> deleteBill(String id) async {
    final client = SupabaseService.client;
    final userId = signedInUserId;
    if (client == null || userId == null) return false;
    try {
      final column = id.startsWith('estimate-') ? 'client_ref' : 'id';
      await client.from('electricity_bills').delete().eq('user_id', userId)
          .eq(column, id).timeout(const Duration(seconds: 8));
      return true;
    } catch (e) {
      debugPrint('Supabase deleteBill error: $e');
      return false;
    }
  }

  static Future<AuthResponse?> signIn(String email, String password) async {
    final client = SupabaseService.client;
    if (client == null) return null;
    return await client.auth.signInWithPassword(email: email, password: password);
  }

  static Future<AuthResponse?> signUp(
    String email,
    String password, {
    String? fullName,
  }) async {
    final client = SupabaseService.client;
    if (client == null) return null;
    return client.auth.signUp(
      email: email,
      password: password,
      emailRedirectTo: kIsWeb ? Uri.base.resolve('.').toString() : null,
      data: {if (fullName != null && fullName.isNotEmpty) 'full_name': fullName},
    );
  }

  static Future<void> signOut() async {
    final client = SupabaseService.client;
    if (client != null) {
      await client.auth.signOut();
    }
  }

  static Future<void> resetPassword(String email) async {
    final client = SupabaseService.client;
    if (client != null) {
      await client.auth.resetPasswordForEmail(email, redirectTo: 'com.example.billshield://login-callback/');
    }
  }
}
