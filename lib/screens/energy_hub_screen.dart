import 'package:flutter/material.dart';
import 'package:billshield/models/appliance_item.dart';
import 'package:billshield/models/solar_system.dart';
import 'package:billshield/models/ups_battery.dart';
import 'package:billshield/models/scenario_comparison.dart';
import 'package:billshield/services/nepra_tariff_service.dart';
import 'package:billshield/database/app_database.dart';
import 'package:billshield/services/workspace_state.dart';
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
    WorkspaceState.instance.load();
    WorkspaceState.instance.addListener(_onStateChanged);
  }

  @override
  void dispose() {
    WorkspaceState.instance.removeListener(_onStateChanged);
    _tabController.dispose();
    super.dispose();
  }

  void _onStateChanged() {
    if (mounted) setState(() {});
  }

  List<ApplianceItem> get _appliances => WorkspaceState.instance.appliances;

  Future<void> _persistWorkspace() async {
    await WorkspaceState.instance.save();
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
                      WorkspaceState.instance.updateAppliances(List.from(_appliances)..add(preset));
                      _persistWorkspace();
                    },
                    onApplyHouseholdBundle: (bundle) {
                      WorkspaceState.instance.updateAppliances(bundle);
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
                            WorkspaceState.instance.updateAppliances([]);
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
                          WorkspaceState.instance.updateAppliances(List.from(_appliances)..removeAt(index));
                          _persistWorkspace();
                        },
                        onQuantityChanged: (qty) {
                          final updated = List<ApplianceItem>.from(_appliances);
                          updated[index] = item.copyWith(quantity: qty);
                          WorkspaceState.instance.updateAppliances(updated);
                          _persistWorkspace();
                        },
                        onPeakChanged: (peak) {
                          final updated = List<ApplianceItem>.from(_appliances);
                          updated[index] = item.copyWith(isPeakHours: peak);
                          WorkspaceState.instance.updateAppliances(updated);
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
