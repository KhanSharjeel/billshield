import 'package:billshield/screens/nepra_calculator_screen.dart';
import 'package:flutter/material.dart';
import 'package:billshield/models/appliance_item.dart';
import 'package:billshield/models/electricity_provider.dart';
import 'package:billshield/services/appliance_calculator.dart';
import 'package:billshield/widgets/provider_selection_sheet.dart';
import 'package:billshield/widgets/quick_add_appliance.dart';
import 'package:billshield/widgets/appliance_tile.dart';
import 'package:billshield/widgets/energy_donut_chart.dart';
import 'package:billshield/widgets/bill_due_reminder_widget.dart';
import 'package:billshield/services/workspace_state.dart';


class DashboardScreen extends StatefulWidget {
  final bool isDarkMode;
  final ValueChanged<bool>? onThemeChanged;
  final ValueChanged<int>? onNavigateTab;

  const DashboardScreen({
    super.key,
    this.isDarkMode = false,
    this.onThemeChanged,
    this.onNavigateTab,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _workspace = WorkspaceState.instance;

  @override
  void initState() {
    super.initState();
    _workspace.load();
    _workspace.addListener(_onWorkspaceChanged);
  }

  @override
  void dispose() {
    _workspace.removeListener(_onWorkspaceChanged);
    super.dispose();
  }

  void _onWorkspaceChanged() {
    if (mounted) setState(() {});
  }

  List<ApplianceItem> get _appliances => _workspace.appliances;
  set _appliances(List<ApplianceItem> items) => _workspace.updateAppliances(items);

  void _removeApplianceWithUndo(int index) {
    final removedItem = _appliances[index];
    _appliances = List<ApplianceItem>.of(_appliances)..removeAt(index);

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Removed ${removedItem.name}'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            _appliances = List<ApplianceItem>.of(_appliances)..insert(index.clamp(0, _appliances.length), removedItem);
          },
        ),
      ),
    );
  }

  void _clearAllWithUndo() {
    if (_appliances.isEmpty) return;
    final previousList = List<ApplianceItem>.from(_appliances);
    _appliances = [];

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Cleared all appliances'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            setState(() {
              _appliances = previousList;
            });
          },
        ),
      ),
    );
  }

  void _showApplianceDialog({ApplianceItem? existing, int? index}) {
    final nameController = TextEditingController(text: existing?.name ?? '');
    final wattsController = TextEditingController(
      text: existing != null ? existing.watts.toStringAsFixed(0) : '',
    );
    final qtyController = TextEditingController(
      text: (existing?.quantity ?? 1).toString(),
    );
    final hoursController = TextEditingController(
      text: existing != null ? existing.dailyHours.toStringAsFixed(1) : '4.0',
    );
    bool isPeak = existing?.isPeakHours ?? false;
    final isEditing = existing != null && index != null;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            top: 20,
            left: 20,
            right: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      isEditing ? Icons.edit : Icons.add_circle,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      isEditing ? 'Edit Appliance' : 'Add Custom Appliance',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Appliance Name',
                    hintText: 'e.g. Inverter AC, Water Pump',
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: wattsController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Wattage (W)',
                          hintText: '75',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: qtyController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Quantity',
                          hintText: '1',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: hoursController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Daily Operating Hours (0–24)',
                    hintText: '6.0',
                  ),
                ),
                const SizedBox(height: 6),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Runs in Peak Hours (6 PM – 10 PM)'),
                  subtitle: const Text(
                    'Counts this usage toward peak units on a time-of-use bill.',
                    style: TextStyle(fontSize: 11),
                  ),
                  value: isPeak,
                  onChanged: (val) => setModalState(() => isPeak = val),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () {
                        final name = nameController.text.trim();
                        final watts = double.tryParse(wattsController.text) ?? 0;
                        final qty = int.tryParse(qtyController.text) ?? 1;
                        final hours = double.tryParse(hoursController.text) ?? 0;

                        if (name.isNotEmpty && watts > 0 && qty > 0 && hours > 0) {
                          final newItem = ApplianceItem(
                            id: existing?.id,
                            name: name,
                            watts: watts,
                            quantity: qty,
                            dailyHours: hours.clamp(0.1, 24.0),
                            isPeakHours: isPeak,
                          );
                          setState(() {
                            if (isEditing) {
                              _appliances = List<ApplianceItem>.of(_appliances)..[index] = newItem;
                            } else {
                              _appliances = [..._appliances, newItem];
                            }
                          });
                          Navigator.pop(ctx);
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content:
                                  Text('Please enter valid positive values.'),
                            ),
                          );
                        }
                      },
                      child: Text(isEditing ? 'Save Changes' : 'Add Appliance'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currentProvider = ElectricityProvider.findByCode(_workspace.provider);

    final totalUnits = ApplianceCalculator.calculateTotalMonthlyUnits(_appliances);
    final peakUnits = ApplianceCalculator.calculateTotalMonthlyUnits(
      _appliances.where((item) => item.isPeakHours).toList(),
    );

    final actionableSuggestion =
        ApplianceCalculator.getTopActionableSuggestion(
      _appliances,
      totalUnits,
    );

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  color: theme.colorScheme.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            'What might your bill cost?',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              color: theme.colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Use your electricity bill to check your costs before the next one arrives.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onPrimaryContainer,
                          ),
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: widget.onNavigateTab == null
                              ? null
                              : () => widget.onNavigateTab!(1),
                          icon: const Icon(Icons.receipt_long_outlined),
                          label: const Text('Estimate my bill'),
                        ),
                        TextButton(
                          onPressed: widget.onNavigateTab == null
                              ? null
                              : () => widget.onNavigateTab!(2),
                          child: const Text('Estimate from appliances'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // Provider Selector Card
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(color: theme.colorScheme.outlineVariant, width: 1.0),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () {
                      ProviderSelectionSheet.show(
                        context: context,
                        selectedProviderCode: _workspace.provider,
                        onProviderSelected: (p) => _workspace.updateProvider(p.code),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: theme.colorScheme.primary.withAlpha(30),
                            child: Text(
                              currentProvider.code.substring(0, 1),
                              style: TextStyle(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${currentProvider.code} — ${currentProvider.fullName}',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  currentProvider.coverageArea,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 12, color: theme.textTheme.bodySmall?.color),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.arrow_drop_down_rounded),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                if (_appliances.isNotEmpty) ...[
                  ListTile(
                    leading: const Icon(Icons.devices_outlined),
                    title: Text('${totalUnits.toStringAsFixed(1)} kWh per month'),
                    subtitle: const Text('Estimated appliance usage'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => Scaffold(
                          appBar: AppBar(title: const Text('From appliances')),
                          body: NepraCalculatorScreen(
                            applianceUnits: totalUnits,
                            appliancePeakUnits: peakUnits,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                const BillDueReminderWidget(),

                // Actionable Recommendation Card
                if (actionableSuggestion != null && totalUnits > 200) ...[
                  const SizedBox(height: 16),
                  Card(
                    color: Colors.amber.shade50,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(color: Colors.amber.shade400, width: 1.5),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.tips_and_updates_rounded,
                                color: Colors.amber.shade900,
                                size: 22,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  actionableSuggestion.title,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.amber.shade900,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            actionableSuggestion.description,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.brown.shade900,
                              height: 1.35,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.centerRight,
                            child: FilledButton.tonal(
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.amber.shade800,
                                foregroundColor: Colors.white,
                                visualDensity: VisualDensity.compact,
                              ),
                              onPressed: () {
                                final target = actionableSuggestion.targetAppliance;
                                final updated = target.copyWith(
                                  dailyHours: actionableSuggestion.newDailyHours,
                                );
                                setState(() {
                                  _appliances = List<ApplianceItem>.of(_appliances)..[actionableSuggestion.applianceIndex] = updated;
                                });
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Reduced ${target.name} to ${actionableSuggestion.newDailyHours}h/day.',
                                    ),
                                  ),
                                );
                              },
                              child: const Text('Apply Suggestion'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),

                if (_appliances.isNotEmpty) ...[
                  EnergyDonutChart(appliances: _appliances),
                  const SizedBox(height: 16),
                ],

                // Quick-Add Appliances & Bundles
                QuickAddApplianceSection(
                  onAddPreset: (preset) {
                    _appliances = [..._appliances, preset];
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Added ${preset.name} (${preset.watts.toInt()}W)'),
                        duration: const Duration(seconds: 1),
                      ),
                    );
                  },
                  onApplyHouseholdBundle: (bundle) {
                    setState(() {
                      _appliances = List<ApplianceItem>.from(bundle);
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Loaded household preset bundle.'),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 20),

                // Simulated Appliances List Header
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
                      TextButton.icon(
                        icon: const Icon(Icons.clear_all_rounded, size: 16),
                        label: const Text('Clear All'),
                        onPressed: _clearAllWithUndo,
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                if (_appliances.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 16),
                      child: Column(
                        children: [
                          Icon(
                            Icons.power_off_rounded,
                            size: 48,
                            color: theme.colorScheme.outlineVariant,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'No Appliances Simulated',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Tap quick-add buttons above or tap "+ Add Appliance" to build your electricity load.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: theme.textTheme.bodySmall?.color,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ...List.generate(_appliances.length, (index) {
                    final item = _appliances[index];
                    return ApplianceTile(
                      item: item,
                      onTap: () => _showApplianceDialog(existing: item, index: index),
                      onDelete: () => _removeApplianceWithUndo(index),
                      onQuantityChanged: (newQty) {
                        setState(() {
                          _appliances = List<ApplianceItem>.of(_appliances)..[index] = item.copyWith(quantity: newQty);
                        });
                      },
                      onPeakChanged: (isPeak) {
                        setState(() {
                          _appliances = List<ApplianceItem>.of(_appliances)..[index] = item.copyWith(isPeakHours: isPeak);
                        });
                      },
                    );
                  }),
                ],
              ),
            ),
          ),
        ),
      );
  }
}
