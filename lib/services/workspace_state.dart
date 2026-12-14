import 'package:flutter/foundation.dart';
import 'package:billshield/models/appliance_item.dart';
import 'package:billshield/services/hive_storage_service.dart';
import 'package:billshield/database/app_database.dart';

class WorkspaceState extends ChangeNotifier {
  static final WorkspaceState instance = WorkspaceState._internal();
  WorkspaceState._internal();

  String _provider = 'IESCO';
  List<ApplianceItem> _appliances = [];
  double _fpaRate = 2.50;
  double _qtaRate = 1.75;
  double _fixedCharges = 0.0;
  bool _includeMeterRent = true;
  bool _includeTvFee = false;
  bool _isThreePhase = false;
  bool _is6MonthUnprotectedLocked = false;

  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;
  int _writeSequence = 0;
  bool _isLoaded = false;

  String get provider => _provider;
  set provider(String val) { _provider = val; notifyListeners(); save(); }

  List<ApplianceItem> get appliances => List.unmodifiable(_appliances);

  double get fpaRate => _fpaRate;
  set fpaRate(double val) { _fpaRate = val; notifyListeners(); save(); }

  double get qtaRate => _qtaRate;
  set qtaRate(double val) { _qtaRate = val; notifyListeners(); save(); }

  double get fixedCharges => _fixedCharges;
  set fixedCharges(double val) { _fixedCharges = val; notifyListeners(); save(); }

  bool get includeMeterRent => _includeMeterRent;
  set includeMeterRent(bool val) { _includeMeterRent = val; notifyListeners(); save(); }

  bool get includeTvFee => _includeTvFee;
  set includeTvFee(bool val) { _includeTvFee = val; notifyListeners(); save(); }

  bool get isThreePhase => _isThreePhase;
  set isThreePhase(bool val) { _isThreePhase = val; notifyListeners(); save(); }

  bool get is6MonthUnprotectedLocked => _is6MonthUnprotectedLocked;
  set is6MonthUnprotectedLocked(bool val) { _is6MonthUnprotectedLocked = val; notifyListeners(); save(); }

  bool get is6MonthLocked => _is6MonthUnprotectedLocked;
  set is6MonthLocked(bool val) { _is6MonthUnprotectedLocked = val; notifyListeners(); save(); }

  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;
  bool get isLoaded => _isLoaded;

  Future<void> load({bool force = false}) async {
    if (_isLoading || (_isLoaded && !force)) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final ws = HiveStorageService.loadWorkspace();
      if (ws != null) {
        _provider = ws['provider'] ?? 'IESCO';
        _appliances = List<ApplianceItem>.from(ws['appliances'] ?? []);
        _fpaRate = ws['fpaRate'] ?? 2.50;
        _qtaRate = ws['qtaRate'] ?? 1.75;
        _fixedCharges = ws['fixedCharges'] ?? 0.0;
        _includeMeterRent = ws['includeMeterRent'] ?? true;
        _includeTvFee = ws['includeTvFee'] ?? false;
        _isThreePhase = ws['isThreePhase'] ?? false;
        _is6MonthUnprotectedLocked = ws['is6MonthUnprotectedLocked'] ?? false;
      } else {
        _appliances = await AppDatabase.instance.getActiveAppliances();
      }
      _isLoaded = true;
    } catch (e) {
      _errorMessage = 'Failed to load workspace state: ';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> save() async {
    final int currentSeq = ++_writeSequence;
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await AppDatabase.instance.saveActiveAppliances(_appliances);
      await AppDatabase.instance.setSetting('provider', _provider);
      await AppDatabase.instance.setSetting('fpaRate', _fpaRate.toString());
      await AppDatabase.instance.setSetting('qtaRate', _qtaRate.toString());
      await AppDatabase.instance.setSetting('fixedCharges', _fixedCharges.toString());
      await AppDatabase.instance.setSetting('includeMeterRent', _includeMeterRent.toString());
      await AppDatabase.instance.setSetting('includeTvFee', _includeTvFee.toString());
      await AppDatabase.instance.setSetting('isThreePhase', _isThreePhase.toString());
      await AppDatabase.instance.setSetting('is6MonthUnprotectedLocked', _is6MonthUnprotectedLocked.toString());

      await HiveStorageService.saveWorkspace(
        provider: _provider,
        appliances: _appliances,
        fpaRate: _fpaRate,
        qtaRate: _qtaRate,
        fixedCharges: _fixedCharges,
        includeMeterRent: _includeMeterRent,
        includeTvFee: _includeTvFee,
        isThreePhase: _isThreePhase,
        is6MonthUnprotectedLocked: _is6MonthUnprotectedLocked,
      );
    } catch (e) {
      if (currentSeq == _writeSequence) {
        _errorMessage = 'Failed to persist workspace state: ';
      }
    } finally {
      if (currentSeq == _writeSequence) {
        _isSaving = false;
        notifyListeners();
      }
    }
  }

  void updateAppliances(List<ApplianceItem> newAppliances) {
    _appliances = List<ApplianceItem>.from(newAppliances);
    notifyListeners();
    save();
  }

  void updateProvider(String newProvider) {
    _provider = newProvider;
    notifyListeners();
    save();
  }

  Future<void> resetForAuthTransition() async {
    _provider = 'IESCO';
    _appliances = [];
    _isLoaded = false;
    _writeSequence++;
    notifyListeners();
    await load(force: true);
  }
}
