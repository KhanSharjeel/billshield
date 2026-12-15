import 'dart:math' as math;

import 'package:billshield/models/bill_calculation.dart';

enum ResidentialTariff {
  protected('Protected'),
  unprotected('Unprotected'),
  lifeline('Lifeline'),
  timeOfUse('Time of use (peak and off-peak)');

  const ResidentialTariff(this.label);
  final String label;
}

class ResidentialTariffService {
  // A-1 schedule under S.R.O. 279(I)/2026 and IESCO's published tariff guide.
  static final firstBillingDate = DateTime(2026, 2, 12);
  static final lastBillingDate = DateTime(2026, 12, 31);
  static const sourceUrl = 'https://www.iesco.com.pk/tariff-guide';

  // Monthly consumption ceilings, energy rate, and fixed rate per kW.
  static const _protected = [(100, 10.54, 200), (200, 13.01, 300)];
  static const _unprotected = [
    (100, 22.44, 275),
    (200, 28.91, 300),
    (300, 33.10, 350),
    (400, 36.46, 400),
    (500, 38.95, 500),
    (600, 40.22, 675),
    (700, 41.85, 675),
    (double.infinity, 47.20, 675),
  ];

  static double? quarterlyRate(DateTime billDate, ResidentialTariff category) {
    if (category == ResidentialTariff.lifeline) return 0;
    if (billDate.year != 2026) return null;
    // S.R.O. 2356(I)/2026. Earlier issues may be adjusted on a later bill.
    if (billDate.month == 12 && billDate.day >= 9) return 1.1948;
    // S.R.O. 1501(I)/2026.
    if ((billDate.month == 9 && billDate.day >= 7) ||
        billDate.month == 10 ||
        billDate.month == 11) {
      return 0.5194;
    }
    return null;
  }

  static BillCalculation calculate({
    required String provider,
    required DateTime billDate,
    required ResidentialTariff category,
    required double units,
    required double sanctionedLoad,
    double peakUnits = 0,
    double? maximumDemand,
    bool threePhase = false,
    double fuelAdjustment = 0,
    double? quarterlyAdjustment,
    double? salesTax,
    double otherCharges = 0,
  }) {
    final date = DateTime(billDate.year, billDate.month, billDate.day);
    final timeOfUse = category == ResidentialTariff.timeOfUse;
    if (date.isBefore(firstBillingDate) || date.isAfter(lastBillingDate)) {
      throw ArgumentError('Choose a bill date covered by the tariff schedule.');
    }
    if (!units.isFinite ||
        units < 0 ||
        !sanctionedLoad.isFinite ||
        sanctionedLoad <= 0 ||
        !peakUnits.isFinite ||
        peakUnits < 0 ||
        peakUnits > units ||
        (!timeOfUse && peakUnits != 0) ||
        (timeOfUse ? sanctionedLoad < 5 : sanctionedLoad >= 5) ||
        (maximumDemand != null &&
            (!maximumDemand.isFinite || maximumDemand < 0))) {
      throw ArgumentError('Check the usage and load against your bill.');
    }
    final protected = category == ResidentialTariff.protected;
    final lifeline = category == ResidentialTariff.lifeline;
    if ((protected && units > 200) || (lifeline && units > 100)) {
      throw ArgumentError('The units exceed this tariff category.');
    }

    final offPeak = units - peakUnits;
    final double energy;
    final double fixed;
    switch (category) {
      case ResidentialTariff.timeOfUse:
        energy = peakUnits * 46.85 + offPeak * 34.53;
        fixed = 675 * math.max(sanctionedLoad / 2, maximumDemand ?? 0);
      case ResidentialTariff.lifeline:
        energy = units * (units <= 50 ? 3.95 : 7.74);
        fixed = 0;
      case ResidentialTariff.protected:
        final (_, rate, fixedRate) =
            _protected.firstWhere((row) => units <= row.$1);
        energy = units <= 100
            ? units * rate
            : 100 * _protected.first.$2 + (units - 100) * rate;
        fixed = fixedRate * sanctionedLoad;
      case ResidentialTariff.unprotected:
        final (_, rate, fixedRate) =
            _unprotected.firstWhere((row) => units <= row.$1);
        energy = units * rate;
        fixed = fixedRate * sanctionedLoad;
    }

    final minimum =
        fixed == 0 ? math.max(0.0, (threePhase ? 150 : 75) - energy) : 0.0;
    final quarterly =
        quarterlyAdjustment ?? units * (quarterlyRate(date, category) ?? 0);
    final subtotal = energy + fixed + minimum + fuelAdjustment + quarterly;
    final gst = salesTax ?? math.max(0.0, subtotal) * 0.18;
    final total = subtotal + gst + otherCharges;
    if (!total.isFinite) throw ArgumentError('Check the amounts on your bill.');
    return BillCalculation(
      provider: provider,
      totalUnits: units,
      peakUnits: peakUnits,
      offPeakUnits: offPeak,
      isProtected: protected,
      isThreePhase: threePhase,
      excessUnitsOverProtected: math.max(0.0, units - 200),
      estimatedSavingsIfProtected: 0,
      baseEnergyCharge: energy,
      fixedCharges: fixed,
      fpaCharge: fuelAdjustment,
      qtaCharge: quarterly,
      meterRent: minimum,
      tvFee: 0,
      gstAndDuties: gst,
      otherCharges: otherCharges,
      totalBill: total,
      timestamp: DateTime.now(),
      billingDate: date,
      tariffCategory: category.label,
    );
  }
}
