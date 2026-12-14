import 'package:flutter/material.dart';
import 'package:billshield/models/bill_calculation.dart';
import 'package:billshield/database/app_database.dart';
import 'package:billshield/services/hive_storage_service.dart';
import 'package:billshield/widgets/consumption_trend_chart.dart';
import 'package:billshield/widgets/energy_donut_chart.dart';
import 'package:billshield/widgets/smart_alerts_card.dart';
import 'package:billshield/widgets/ai_energy_assistant_card.dart';
import 'package:billshield/widgets/electricity_expense_forecast_widget.dart';
import 'package:billshield/models/appliance_item.dart';

class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  List<BillCalculation> _savedBills = [];
  List<ApplianceItem> _workspaceAppliances = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final dbBills = await AppDatabase.instance.getSavedBills();
      final hiveWorkspace = HiveStorageService.loadWorkspace();

      List<ApplianceItem> parsedWorkspace = [];
      if (hiveWorkspace != null && hiveWorkspace['appliances'] != null) {
        final raw = hiveWorkspace['appliances'];
        if (raw is List) {
          parsedWorkspace = raw.map((item) {
            if (item is ApplianceItem) return item;
            if (item is Map) return ApplianceItem.fromMap(item);
            return const ApplianceItem(name: 'Appliance', watts: 100, quantity: 1, dailyHours: 1);
          }).toList();
        }
      }

      if (mounted) {
        setState(() {
          _savedBills = dbBills.isNotEmpty ? dbBills : HiveStorageService.getSavedBills();
          _workspaceAppliances = parsedWorkspace;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final totalSavedKwh = _savedBills.fold(0.0, (sum, b) => sum + b.totalUnits);
    final totalSavedBill = _savedBills.fold(0.0, (sum, b) => sum + b.totalBill);
    final avgMonthlyBill = _savedBills.isNotEmpty ? totalSavedBill / _savedBills.length : 0.0;
    final avgMonthlyUnits = _savedBills.isNotEmpty ? totalSavedKwh / _savedBills.length : 180.0;
    final latestBill = _savedBills.isNotEmpty ? _savedBills.last : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Insights & Analytics'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Summary Stats Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Saved Simulations',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${_savedBills.length} (${totalSavedKwh.toStringAsFixed(0)}u)',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 36,
                        color: theme.colorScheme.outlineVariant,
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(left: 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Avg. Bill Estimate',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Rs. ${avgMonthlyBill.toStringAsFixed(0)}',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // AI Energy Coach & Advisor Card
              AiEnergyAssistantCard(
                calculation: latestBill,
                appliances: _workspaceAppliances,
              ),
              const SizedBox(height: 12),

              // Electricity Expense Forecast Card
              ElectricityExpenseForecastWidget(
                latestCalculation: latestBill,
              ),
              const SizedBox(height: 12),

              // Smart Alerts & Recommendations Card
              SmartAlertsCard(
                latestCalculation: latestBill,
                totalUnits: avgMonthlyUnits,
                isProtected: latestBill?.isProtected ?? (avgMonthlyUnits <= 200),
              ),
              const SizedBox(height: 12),

              // Historical Trend Chart
              ConsumptionTrendChart(savedBills: _savedBills),
              const SizedBox(height: 12),

              // Category Donut Chart
              if (_workspaceAppliances.isNotEmpty)
                EnergyDonutChart(
                  appliances: _workspaceAppliances,
                  totalBillPkr: avgMonthlyBill,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
