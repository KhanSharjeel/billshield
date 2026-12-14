import 'package:flutter/foundation.dart';
import 'package:billshield/models/bill_calculation.dart';
import 'package:billshield/services/supabase_service.dart';

class SupabaseSyncService {
  static Future<bool> checkConnection() async {
    final client = SupabaseService.client;
    if (client == null) return false;
    try {
      await client.from('electricity_bills').select('id').limit(1);
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<List<BillCalculation>> fetchBills() async {
    final client = SupabaseService.client;
    if (client == null) return [];
    try {
      final userId = client.auth.currentUser?.id;
      final query = userId != null
          ? client.from('electricity_bills').select().eq('user_id', userId).order('created_at', ascending: false)
          : client.from('electricity_bills').select().order('created_at', ascending: false);

      final List<dynamic> data = await query;
      return data.map((item) {
        final map = item as Map<String, dynamic>;
        return BillCalculation(
          id: map['id']?.toString(),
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
      debugPrint('Supabase fetchBills error: ');
      return [];
    }
  }

  static Future<bool> saveBill(BillCalculation calculation) async {
    final client = SupabaseService.client;
    if (client == null) return false;
    try {
      final userId = client.auth.currentUser?.id;
      if (userId == null) return false;
      await client.from('electricity_bills').insert({
        'user_id': userId,
        'provider': calculation.provider,
        'total_units': calculation.totalUnits,
        'peak_units': calculation.peakUnits,
        'total_bill_pkr': calculation.totalBill,
        'is_protected': calculation.isProtected,
        'meter_type': calculation.isThreePhase ? 'Three-Phase' : 'Single-Phase',
      });
      return true;
    } catch (e) {
      debugPrint('Supabase saveBill error: ');
      return false;
    }
  }
  static Future<bool> deleteBill(String id) async {
    final client = SupabaseService.client;
    if (client == null) return false;
    try {
      await client.from('electricity_bills').delete().eq('id', id);
      return true;
    } catch (e) {
      debugPrint('Supabase deleteBill error: $e');
      return false;
    }
  }

  static Future<dynamic> signIn(String email, String password) async {
    final client = SupabaseService.client;
    if (client == null) return null;
    return await client.auth.signInWithPassword(email: email, password: password);
  }

  static Future<dynamic> signUp(String email, String password) async {
    final client = SupabaseService.client;
    if (client == null) return null;
    return await client.auth.signUp(email: email, password: password);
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
