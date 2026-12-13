import 'package:flutter/material.dart';
import 'package:billshield/models/appliance_item.dart';
import 'package:billshield/database/app_database.dart';
import 'package:billshield/services/hive_storage_service.dart';
import 'package:billshield/services/nepra_tariff_service.dart';
import 'package:billshield/widgets/appliance_tile.dart';
import 'package:billshield/widgets/quick_add_appliance.dart';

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

  @override
  Widget build(BuildContext context) {
    final th = Theme.of(context);
    final calc = NepraTariffService.calculateBill(provider: 'IESCO', appliances: _l);
    final filtered = _l.where((a) => a.name.toLowerCase().contains(_q.toLowerCase())).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Household Appliances')),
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
                        Text('${_l.fold(0.0, (s, a) => s + (a.watts * a.quantity)).toStringAsFixed(0)} W', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      ]),
                      Container(width: 1, height: 30, color: th.colorScheme.outlineVariant),
                      Column(children: [
                        Text('Units', style: TextStyle(color: th.colorScheme.onSurfaceVariant, fontSize: 12)),
                        const SizedBox(height: 4),
                        Text('${calc.totalUnits.toStringAsFixed(1)} kWh', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: th.colorScheme.primary)),
                      ]),
                      Container(width: 1, height: 30, color: th.colorScheme.outlineVariant),
                      Column(children: [
                        Text('Items', style: TextStyle(color: th.colorScheme.onSurfaceVariant, fontSize: 12)),
                        const SizedBox(height: 4),
                        Text('${_l.length}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      ]),
                    ],
                  ),
                ),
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
                  Text('Configured ()', style: th.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                  if (_l.isNotEmpty)
                    TextButton(onPressed: () { setState(() => _l.clear()); _save(); }, child: const Text('Clear All')),
                ],
              ),
              const SizedBox(height: 6),
              if (filtered.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 40, horizontal: 16),
                    child: Column(
                      children: [
                        Icon(Icons.devices_other, size: 48, color: Colors.grey),
                        SizedBox(height: 12),
                        Text('No appliances found', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        SizedBox(height: 4),
                        Text('Tap quick-add presets above to build your load.', textAlign: TextAlign.center),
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
