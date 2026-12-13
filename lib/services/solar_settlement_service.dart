import 'package:billshield/models/bill_calculation.dart';

class SolarSettlementResult {
  final double importKwh;
  final double exportKwh;
  final double exportRatePkr;
  final double exportCreditPkr;
  final double netEnergyChargePkr;
  final double totalPayablePkr;
  final String mechanism;

  const SolarSettlementResult({
    required this.importKwh,
    required this.exportKwh,
    required this.exportRatePkr,
    required this.exportCreditPkr,
    required this.netEnergyChargePkr,
    required this.totalPayablePkr,
    required this.mechanism,
  });
}

class SolarSettlementService {
  static const double cy2026NaeppRate = 8.13;
  static const double cy2026NapppRate = 25.32;

  static SolarSettlementResult calculateNetBilling({
    required BillCalculation importBill,
    required double exportKwh,
    double exportRatePkr = cy2026NaeppRate,
  }) {
    final credit = exportKwh * exportRatePkr;
    final energy = importBill.baseEnergyCharge;
    final applied = credit < energy ? credit : energy;
    final netEnergy = energy - applied;
    final otherComponents = importBill.fpaCharge +
        importBill.qtaCharge +
        importBill.fixedCharges +
        importBill.meterRent +
        importBill.tvFee +
        importBill.electricityDuty +
        importBill.gstAndDuties;

    final totalPayable = netEnergy + otherComponents;

    return SolarSettlementResult(
      importKwh: importBill.totalUnits,
      exportKwh: exportKwh,
      exportRatePkr: exportRatePkr,
      exportCreditPkr: credit,
      netEnergyChargePkr: netEnergy,
      totalPayablePkr: totalPayable,
      mechanism: 'Net Billing (Prosumer Regulations 2026, Reg. 14)',
    );
  }
}
