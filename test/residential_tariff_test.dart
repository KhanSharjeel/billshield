import 'dart:io';

import 'package:billshield/services/bill_history_service.dart';
import 'package:billshield/services/hive_storage_service.dart';
import 'package:billshield/services/residential_tariff_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';

void main() {
  final december = DateTime(2026, 12, 15);

  test('Protected applies the previous slab and fixed charge per sanctioned kW',
      () {
    final bill = ResidentialTariffService.calculate(
      provider: 'IESCO',
      billDate: december,
      category: ResidentialTariff.protected,
      units: 180,
      sanctionedLoad: 2,
      fuelAdjustment: 50,
      salesTax: 400,
      otherCharges: -10,
    );
    expect(bill.baseEnergyCharge, closeTo(2094.80, 0.001));
    expect(bill.fixedCharges, 600);
    expect(bill.qtaCharge, closeTo(215.064, 0.001));
    expect(bill.totalBill, closeTo(3349.864, 0.001));
  });

  test('Unprotected uses one slab and time of use bills against demand', () {
    final unprotected = ResidentialTariffService.calculate(
      provider: 'LESCO',
      billDate: december,
      category: ResidentialTariff.unprotected,
      units: 301,
      sanctionedLoad: 1,
    );
    expect(unprotected.baseEnergyCharge, closeTo(301 * 36.46, 0.001));
    expect(unprotected.fixedCharges, 400);

    final timeOfUse = ResidentialTariffService.calculate(
      provider: 'KE',
      billDate: december,
      category: ResidentialTariff.timeOfUse,
      units: 220,
      peakUnits: 40,
      sanctionedLoad: 6,
      maximumDemand: 4,
    );
    expect(
        timeOfUse.baseEnergyCharge, closeTo(40 * 46.85 + 180 * 34.53, 0.001));
    expect(timeOfUse.fixedCharges, 2700);
  });

  test('Lifeline has no quarterly charge and no previous slab benefit', () {
    final bill = ResidentialTariffService.calculate(
      provider: 'IESCO',
      billDate: december,
      category: ResidentialTariff.lifeline,
      units: 51,
      sanctionedLoad: 1,
    );
    expect(bill.baseEnergyCharge, closeTo(51 * 7.74, 0.001));
    expect(bill.fixedCharges, 0);
    expect(bill.qtaCharge, 0);
  });

  test('An updated local estimate keeps one itemized record', () async {
    final directory = await Directory.systemTemp.createTemp('billshield-test-');
    Hive.init(directory.path);
    await Hive.openBox<dynamic>('saved_bills');
    addTearDown(() async {
      await Hive.close();
      await directory.delete(recursive: true);
    });
    final bill = BillHistoryService.prepare(ResidentialTariffService.calculate(
      provider: 'IESCO',
      billDate: december,
      category: ResidentialTariff.protected,
      units: 180,
      sanctionedLoad: 2,
    ));
    await BillHistoryService.save(bill);
    await BillHistoryService.save(bill.copyWith(note: 'December estimate'));
    final saved = HiveStorageService.getSavedBills().single;
    expect(saved.id, bill.id);
    expect(saved.note, 'December estimate');
    expect(saved.billingDate, december);
    expect(saved.fixedCharges, 600);
    await BillHistoryService.delete(saved);
    expect(HiveStorageService.getSavedBills(), isEmpty);
  });
}
