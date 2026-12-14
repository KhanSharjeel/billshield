import 'package:flutter/material.dart';
import 'package:billshield/models/appliance_item.dart';
import 'package:billshield/database/app_database.dart';
import 'package:billshield/services/hive_storage_service.dart';
import 'package:billshield/services/nepra_tariff_service.dart';
import 'package:billshield/widgets/appliance_tile.dart';
import 'package:billshield/widgets/quick_add_appliance.dart';
import 'package:billshield/screens/bill_breakdown_screen.dart';
import 'package:billshield/services/appliance_calculator.dart';



class AppliancesScreen extends StatefulWidget {
  const AppliancesScreen({super.key});

  @override
  State<AppliancesScreen> createState() => _AppliancesScreenState();
}

class _AppliancesScreenState extends State<AppliancesScreen> {
  List<ApplianceItem> _l = [];
  String _q = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final ws = HiveStorageService.loadWorkspace();
      List<ApplianceItem> items = [];
      if (ws != null && ws['appliances'] is List) {
        items = (ws['appliances'] as List).map((x) => x is ApplianceItem ? x : ApplianceItem.fromMap(x)).toList();
      }
      if (items.isEmpty) items = await AppDatabase.instance.getActiveAppliances();
      if (mounted) setState(() => _l = items);
    } catch (_) {}
  }

  Future<void> _save() async {
    await AppDatabase.instance.saveActiveAppliances(_l);
    final ws = HiveStorageService.loadWorkspace() ?? {};
    await HiveStorageService.saveWorkspace(provider: ws['provider'] ?? 'IESCO', appliances: _l, fpaRate: ws['fpaRate'] ?? 2.50, qtaRate: ws['qtaRate'] ?? 1.75, fixedCharges: ws['fixedCharges'] ?? 0.0, includeMeterRent: ws['includeMeterRent'] ?? true);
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
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Appliance Name', hintText: 'e.g. Inverter AC, Water Pump'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: wattsController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Wattage (W)', hintText: '75'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: qtyController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Quantity', hintText: '1'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: hoursController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Daily Operating Hours (0–24)', hintText: '6.0'),
                ),
                const SizedBox(height: 6),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Runs in Peak Hours (6 PM – 10 PM)'),
                  subtitle: const Text('Applies Peak TOU tariff rate (Rs. 48.00/kWh)', style: TextStyle(fontSize: 11)),
                  value: isPeak,
                  onChanged: (val) => setModalState(() => isPeak = val),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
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
                              _l[index] = newItem;
                            } else {
                              _l.add(newItem);
                            }
                          });
                          _save();
                          Navigator.pop(ctx);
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
    final th = Theme.of(context);
    final calc = NepraTariffService.calculateBill(provider: 'IESCO', appliances: _l);
    final filtered = _l.where((a) => a.name.toLowerCase().contains(_q.toLowerCase())).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Household Appliances'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            tooltip: 'Add Custom Appliance',
            onPressed: () => _showApplianceDialog(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showApplianceDialog(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add Appliance'),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: th.colorScheme.surface,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Total Monthly Est.', style: TextStyle(fontSize: 11, color: Colors.grey)),
                    Text(
                      'Rs. ${calc.totalBill.toStringAsFixed(0)}',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: th.colorScheme.primary),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: _l.isEmpty
                    ? null
                    : () async {
                        await _save();
                        if (!context.mounted) return;
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => BillBreakdownScreen(calculation: calc),
                          ),
                        );
                      },
                icon: const Icon(Icons.calculate_rounded),
                label: const Text('Calculate Electricity Bill'),
              ),
            ],
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Column(children: [
                        Text('Load', style: TextStyle(color: th.colorScheme.onSurfaceVariant, fontSize: 12)),
                        const SizedBox(height: 4),
                        Text('${_l.fold(0.0, (s, i) => s + (i.watts * i.quantity)).toStringAsFixed(0)} W', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      ]),
                      Container(width: 1, height: 30, color: th.colorScheme.outlineVariant),
                      Column(children: [
                        Text('Units', style: TextStyle(color: th.colorScheme.onSurfaceVariant, fontSize: 12)),
                        const SizedBox(height: 4),
                        Text('${ApplianceCalculator.calculateTotalMonthlyUnits(_l).toStringAsFixed(1)} kWh', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: th.colorScheme.primary)),
                      ]),
                      Container(width: 1, height: 30, color: th.colorScheme.outlineVariant),
                      Column(children: [
                        Text('Items', style: TextStyle(color: th.colorScheme.onSurfaceVariant, fontSize: 12)),
                        const SizedBox(height: 4),
                        Text('${_l.fold(0, (s, i) => s + i.quantity)} total', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      ]),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // Permanent Visible Action Buttons
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _showApplianceDialog(),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Add Appliance'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _showApplianceDialog(),
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Add Custom'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              QuickAddApplianceSection(
                onAddPreset: (p) { setState(() => _l.add(p)); _save(); },
                onApplyHouseholdBundle: (b) { setState(() => _l = List<ApplianceItem>.from(b)); _save(); },
              ),
              const SizedBox(height: 16),
              TextField(
                onChanged: (val) => setState(() => _q = val),
                decoration: const InputDecoration(hintText: 'Search appliances...', prefixIcon: Icon(Icons.search, size: 20), isDense: true),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Configured (${_l.length} types, ${_l.fold(0, (s, i) => s + i.quantity)} total items)', style: th.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                  if (_l.isNotEmpty)
                    TextButton(onPressed: () { setState(() => _l.clear()); _save(); }, child: const Text('Clear All')),
                ],
              ),
              const SizedBox(height: 6),
              if (filtered.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 16),
                    child: Column(
                      children: [
                        const Icon(Icons.devices_other, size: 48, color: Colors.grey),
                        const SizedBox(height: 12),
                        const Text('No appliances added yet', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        const SizedBox(height: 4),
                        const Text('Add appliances to calculate your household electricity consumption.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.grey)),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: () => _showApplianceDialog(),
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Add Your First Appliance'),
                        ),
                      ],
                    ),
                  ),
                )
              else
                ...List.generate(filtered.length, (index) {
                  final item = filtered[index];
                  final cost = NepraTariffService.estimateApplianceMonthlyCost(item: item, isProtected: calc.isProtected);
                  return ApplianceTile(
                    item: item,
                    estimatedMonthlyCost: cost,
                    onDelete: () { setState(() => _l.remove(item)); _save(); },
                    onQuantityChanged: (q) {
                      final i = _l.indexOf(item);
                      setState(() => _l[i] = item.copyWith(quantity: q));
                      _save();
                    },
                    onPeakChanged: (p) {
                      final i = _l.indexOf(item);
                      setState(() => _l[i] = item.copyWith(isPeakHours: p));
                      _save();
                    },
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }
}
