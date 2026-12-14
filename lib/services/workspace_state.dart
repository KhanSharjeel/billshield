import 'package:flutter/foundation.dart';
import 'package:billshield/models/appliance_item.dart';
import 'package:billshield/services/hive_storage_service.dart';
import 'package:billshield/database/app_database.dart';

class WorkspaceState extends ChangeNotifier {
  static final WorkspaceState instance = WorkspaceState._internal();
  WorkspaceState._internal();

  String provider = 'IESCO';
  List<ApplianceItem> appliances = [];
  double fpaRate = 2.50;
  double qtaRate = 1.75;
  double fixedCharges = 0.0;
  bool includeMeterRent = true;
  bool includeTvFee = false;
  bool isThreePhase = false;
  bool is6MonthUnprotectedLocked = false;

  bool get is6MonthLocked => is6MonthUnprotectedLocked;
  set is6MonthLocked(bool val) {
    is6MonthUnprotectedLocked = val;
  }

  Future<void> load() async {
    try {
      final ws = HiveStorageService.loadWorkspace();
      if (ws != null) {
        provider = ws['provider'] ?? 'IESCO';
        appliances = List<ApplianceItem>.from(ws['appliances'] ?? []);
        fpaRate = ws['fpaRate'] ?? 2.50;
        qtaRate = ws['qtaRate'] ?? 1.75;
        fixedCharges = ws['fixedCharges'] ?? 0.0;
        includeMeterRent = ws['includeMeterRent'] ?? true;
        includeTvFee = ws['includeTvFee'] ?? false;
        isThreePhase = ws['isThreePhase'] ?? false;
        is6MonthUnprotectedLocked = ws['is6MonthUnprotectedLocked'] ?? false;
      } else {
        appliances = await AppDatabase.instance.getActiveAppliances();
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<void> save() async {
    try {
      await AppDatabase.instance.saveActiveAppliances(appliances);
      await AppDatabase.instance.setSetting('provider', provider);
      await AppDatabase.instance.setSetting('fpaRate', fpaRate.toString());
      await AppDatabase.instance.setSetting('qtaRate', qtaRate.toString());
      await AppDatabase.instance.setSetting('fixedCharges', fixedCharges.toString());
      await AppDatabase.instance.setSetting('includeMeterRent', includeMeterRent.toString());
      await AppDatabase.instance.setSetting('includeTvFee', includeTvFee.toString());
      await AppDatabase.instance.setSetting('isThreePhase', isThreePhase.toString());
      await AppDatabase.instance.setSetting('is6MonthUnprotectedLocked', is6MonthUnprotectedLocked.toString());

      await HiveStorageService.saveWorkspace(
        provider: provider,
        appliances: appliances,
        fpaRate: fpaRate,
        qtaRate: qtaRate,
        fixedCharges: fixedCharges,
        includeMeterRent: includeMeterRent,
        includeTvFee: includeTvFee,
        isThreePhase: isThreePhase,
        is6MonthUnprotectedLocked: is6MonthUnprotectedLocked,
      );
      notifyListeners();
    } catch (_) {}
  }

  void updateAppliances(List<ApplianceItem> newAppliances) {
    appliances = List<ApplianceItem>.from(newAppliances);
    save();
  }

  void updateProvider(String newProvider) {
    provider = newProvider;
    save();
  }
}
