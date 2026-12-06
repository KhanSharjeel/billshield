import 'package:flutter/material.dart';
import 'package:billshield/models/appliance_item.dart';
import 'package:billshield/models/solar_system.dart';
import 'package:billshield/models/ups_battery.dart';
import 'package:billshield/models/scenario_comparison.dart';
import 'package:billshield/services/nepra_tariff_service.dart';
import 'package:billshield/database/app_database.dart';
import 'package:billshield/services/hive_storage_service.dart';
import 'package:billshield/widgets/quick_add_appliance.dart';
import 'package:billshield/widgets/appliance_tile.dart';
import 'package:billshield/widgets/solar_simulator_card.dart';
import 'package:billshield/widgets/ups_backup_card.dart';
import 'package:billshield/widgets/scenario_comparator_widget.dart';

class EnergyHubScreen extends StatefulWidget {
  const EnergyHubScreen({super.key});

  @override
  State<EnergyHubScreen> createState() => _EnergyHubScreenState();
}

class _EnergyHubScreenState extends State<EnergyHubScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  List<ApplianceItem> _appliances = [
    const ApplianceItem(name: '1.5T Inverter AC', watts: 1500, quantity: 1, dailyHours: 6),
    const ApplianceItem(name: 'Ceiling Fan', watts: 75, quantity: 3, dailyHours: 10),
    const ApplianceItem(name: 'Refrigerator', watts: 160, quantity: 1, dailyHours: 14),
  ];

  SolarSystem _solarSystem = const SolarSystem(
    systemCapacityKw: 5.0,
    dailyPeakSunHours: 5.0,
    exportBuybackRate: 22.0,
    systemCostPkr: 850000.0,
  );

  UpsBattery _battery = const UpsBattery(
    batteryVoltage: 12,
    capacityAh: 200.0,
    batteryType: 'Tubular Lead-Acid',
  );

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadWorkspace();
  }

  Future<void> _loadWorkspace() async {
    final workspace = HiveStorageService.loadWorkspace();
    if (workspace != null && workspace['appliances'] != null) {
      final raw = workspace['appliances'];
      if (raw is List) {
        final parsed = raw.map((item) {
          if (item is ApplianceItem) return item;
          if (item is Map) return ApplianceItem.fromMap(item);
          return const ApplianceItem(name: 'Appliance', watts: 100, quantity: 1, dailyHours: 1);
        }).toList();
        if (parsed.isNotEmpty && mounted) {
          setState(() {
            _appliances = parsed;
          });
        }
      }
    }
  }

  Future<void> _persistWorkspace() async {
    await AppDatabase.instance.saveActiveAppliances(_appliances);
    await HiveStorageService.saveWorkspace(
      provider: 'IESCO',
      appliances: _appliances,
      fpaRate: 2.50,
      qtaRate: 1.75,
      fixedCharges: 0.0,
      includeMeterRent: true,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final calculation = NepraTariffService.calculateBill(
      provider: 'IESCO',
      appliances: _appliances,
    );

    final comparison = ScenarioComparison(
      scenarioNameA: 'Current Load',
      scenarioNameB: 'Inverter Optimized',
      unitsA: calculation.totalUnits,
      unitsB: (calculation.totalUnits * 0.65).clamp(20.0, 1000.0),
      billA: calculation.totalBill,
      billB: calculation.totalBill * 0.65,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Energy Tools & Simulators'),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(icon: Icon(Icons.devices), text: 'Appliances'),
            Tab(icon: Icon(Icons.wb_sunny_outlined), text: 'Solar PV'),
            Tab(icon: Icon(Icons.battery_charging_full), text: 'UPS Backup'),
            Tab(icon: Icon(Icons.compare_arrows), text: 'What-If'),
          ],
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: TabBarView(
            controller: _tabController,
            children: [
              // Tab 1: Appliances
              ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  QuickAddApplianceSection(
                    onAddPreset: (preset) {
                      setState(() => _appliances.add(preset));
                      _persistWorkspace();
                    },
                    onApplyHouseholdBundle: (bundle) {
                      setState(() => _appliances = List<ApplianceItem>.from(bundle));
                      _persistWorkspace();
                    },
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Simulated Appliances (${_appliances.length})',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (_appliances.isNotEmpty)
                        TextButton(
                          onPressed: () {
                            setState(() => _appliances.clear());
                            _persistWorkspace();
                          },
                          child: const Text('Clear All'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (_appliances.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 32),
                        child: Text('No appliances added. Tap preset chips above.'),
                      ),
                    )
                  else
                    ...List.generate(_appliances.length, (index) {
                      final item = _appliances[index];
                      final cost = NepraTariffService.estimateApplianceMonthlyCost(
                        item: item,
                        isProtected: calculation.isProtected,
                      );
                      return ApplianceTile(
                        item: item,
                        estimatedMonthlyCost: cost,
                        onDelete: () {
                          setState(() => _appliances.removeAt(index));
                          _persistWorkspace();
                        },
                        onQuantityChanged: (qty) {
                          setState(() {
                            _appliances[index] = item.copyWith(quantity: qty);
                          });
                          _persistWorkspace();
                        },
                        onPeakChanged: (peak) {
                          setState(() {
                            _appliances[index] = item.copyWith(isPeakHours: peak);
                          });
                          _persistWorkspace();
                        },
                      );
                    }),
                ],
              ),

              // Tab 2: Solar
              ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  SolarSimulatorCard(
                    currentBill: calculation,
                    initialSolar: _solarSystem,
                    onSolarChanged: (updated) => setState(() => _solarSystem = updated),
                  ),
                ],
              ),

              // Tab 3: UPS
              ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  UpsBackupCard(
                    appliances: _appliances,
                    initialBattery: _battery,
                    onBatteryChanged: (updated) => setState(() => _battery = updated),
                  ),
                ],
              ),

              // Tab 4: What-If
              ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  ScenarioComparatorWidget(comparison: comparison),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
