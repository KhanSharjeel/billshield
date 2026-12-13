import 'package:flutter_test/flutter_test.dart';
import 'package:billshield/services/provenance_service.dart';
import 'package:billshield/services/protected_evaluator_service.dart';
import 'package:billshield/services/solar_settlement_service.dart';
import 'package:billshield/services/nepra_tariff_service.dart';
import 'package:billshield/models/appliance_item.dart';

void main() {
  group('Provenance & Protected History Evaluator', () {
    test('distinguishes verified vs estimated provenance', () {
      const p1 = DataProvenance(source: DataProvenanceSource.measured, origin: DataOrigin.meterRegister);
      const p2 = DataProvenance(source: DataProvenanceSource.estimated, origin: DataOrigin.userEstimate);

      expect(p1.isVerified, isTrue);
      expect(p2.isVerified, isFalse);
    });

    test('evaluates 6-cycle protected consistency correctly', () {
      const prov = DataProvenance(source: DataProvenanceSource.measured, origin: DataOrigin.utilityBill);
      final cycles = List.generate(6, (i) => const CycleRecord(
            id: 'c',
            startDate: '2025-01-01',
            endDate: '2025-01-28',
            units: 180.0,
            provenance: prov,
          ));

      final assessment = ProtectedEvaluatorService.assess(cycles);
      expect(assessment.isEligibleForProtected, isTrue);
      expect(assessment.verdict, 'six_of_six');
    });
  });

  group('Solar Net-Billing Settlement (Prosumer Regulations 2026)', () {
    test('calculates net billing credit against energy charge only', () {
      final bill = NepraTariffService.calculateBill(
        provider: 'IESCO',
        appliances: const [
          ApplianceItem(name: 'AC', watts: 1500, quantity: 1, dailyHours: 6),
        ],
      );

      final settlement = SolarSettlementService.calculateNetBilling(
        importBill: bill,
        exportKwh: 200.0,
        exportRatePkr: 8.13,
      );

      expect(settlement.exportCreditPkr, closeTo(200.0 * 8.13, 0.01));
      expect(settlement.netEnergyChargePkr, lessThan(bill.baseEnergyCharge));
      expect(settlement.totalPayablePkr, lessThan(bill.totalBill));
      expect(settlement.mechanism, contains('Prosumer Regulations 2026'));
    });
  });
}
