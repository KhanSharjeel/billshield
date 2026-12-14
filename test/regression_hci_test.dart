import 'package:flutter_test/flutter_test.dart';
import 'package:billshield/models/appliance_item.dart';
import 'package:billshield/services/workspace_state.dart';
import 'package:billshield/services/appliance_calculator.dart';
import 'package:billshield/services/nepra_tariff_service.dart';

void main() {
  group('BillShield HCI & Calculation Regression Tests', () {
    test('Appliance consumption and connected load calculation (Scenario A & B)', () {
      final fans = const ApplianceItem(
        name: 'Ceiling Fan',
        watts: 75,
        quantity: 4,
        dailyHours: 12.0,
      );

      // Connected load = 75W * 4 = 300W
      expect(fans.watts * fans.quantity, 300.0);

      // Monthly consumption = (75 * 4 * 12 * 30) / 1000 = 108 kWh
      expect(fans.monthlyUnits, 108.0);
    });

    test('WorkspaceState authoritative singleton synchronization', () async {
      final ws = WorkspaceState.instance;
      ws.updateProvider('LESCO');
      expect(ws.provider, 'LESCO');

      final testAppliance = const ApplianceItem(
        name: 'Test Inverter AC',
        watts: 1200,
        quantity: 1,
        dailyHours: 8.0,
      );

      ws.updateAppliances([testAppliance]);
      expect(ws.appliances.length, 1);
      expect(ws.appliances.first.name, 'Test Inverter AC');
      expect(ApplianceCalculator.calculateTotalMonthlyUnits(ws.appliances), 288.0);
    });

    test('NepraTariffService bill calculation with appliances', () {
      final appliances = [
        const ApplianceItem(
          name: 'Ceiling Fan',
          watts: 75,
          quantity: 2,
          dailyHours: 10.0,
        ),
      ];

      final calc = NepraTariffService.calculateBill(
        provider: 'IESCO',
        appliances: appliances,
      );

      expect(calc.totalUnits, greaterThan(0));
      expect(calc.totalBill, greaterThan(0));
    });
  });
}
