import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:billshield/models/bill_calculation.dart';

class MysqlSyncService {
  static String get baseUrl {
    if (kIsWeb) {
      return 'http://localhost:5000';
    }
    if (Platform.isAndroid) {
      return 'http://10.0.2.2:5000';
    }
    return 'http://localhost:5000';
  }

  static const Duration timeoutDuration = Duration(seconds: 4);

  static Future<bool> checkConnection() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/health'))
          .timeout(timeoutDuration);
      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        return data['database'] == 'connected';
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  static Future<List<BillCalculation>> fetchBills() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/bills'))
          .timeout(timeoutDuration);
      if (response.statusCode == 200) {
        final List<dynamic> list = json.decode(response.body) as List<dynamic>;
        return list.map((item) {
          final map = item as Map<String, dynamic>;
          return BillCalculation(
            id: map['id'] as int?,
            provider: map['provider'] as String? ?? 'IESCO',
            totalUnits: (map['totalUnits'] as num?)?.toDouble() ?? 0.0,
            peakUnits: (map['peakUnits'] as num?)?.toDouble() ?? 0.0,
            offPeakUnits: (map['offPeakUnits'] as num?)?.toDouble() ?? 0.0,
            isProtected: map['isProtected'] as bool? ?? true,
            isThreePhase: map['isThreePhase'] as bool? ?? false,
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
            totalBill: (map['totalBill'] as num?)?.toDouble() ?? 0.0,
            timestamp: DateTime.tryParse(map['timestamp'] as String? ?? '') ??
                DateTime.now(),
          );
        }).toList();
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  static Future<bool> saveBill(BillCalculation calculation) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/bills'),
            headers: {'Content-Type': 'application/json'},
            body: json.encode(calculation.toMap()),
          )
          .timeout(timeoutDuration);
      return response.statusCode == 201 || response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> deleteBill(int id) async {
    try {
      final response = await http
          .delete(Uri.parse('$baseUrl/bills/$id'))
          .timeout(timeoutDuration);
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
