import 'package:flutter/material.dart';
import 'package:billshield/models/bill_calculation.dart';

class ElectricityExpenseForecastWidget extends StatelessWidget {
  final BillCalculation? latestCalculation;

  const ElectricityExpenseForecastWidget({super.key, this.latestCalculation});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final baseBill = latestCalculation?.totalBill ?? 8500.0;
    final baseUnits = latestCalculation?.totalUnits ?? 180.0;

    // Seasonal multipliers for Pakistan utility forecasting (Summer peak AC vs Winter heating vs Shoulder)
    final List<Map<String, dynamic>> forecastMonths = [
      {'month': 'Current / Next', 'multiplier': 1.0, 'season': 'Baseline'},
      {'month': '+1 Month (Spring)', 'multiplier': 0.85, 'season': 'Shoulder'},
      {'month': '+2 Months (Summer)', 'multiplier': 1.38, 'season': 'Peak AC'},
      {'month': '+3 Months (Monsoon)', 'multiplier': 1.30, 'season': 'High Humidity'},
      {'month': '+4 Months (Autumn)', 'multiplier': 0.90, 'season': 'Shoulder'},
      {'month': '+5 Months (Winter)', 'multiplier': 1.15, 'season': 'Heating / Geyser'},
    ];

    final totalForecastAnnual = forecastMonths.fold(0.0, (sum, m) => sum + (baseBill * (m['multiplier'] as double) * 2));

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade700,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.trending_up_rounded, color: Colors.white, size: 22),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Electricity Expense Forecast',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Seasonal 6-Month Utility Expenditure Projection',
                        style: TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Text(
              'Projected Annual Run-Rate: Rs. ${totalForecastAnnual.toStringAsFixed(0)}',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 15,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 14),
            ...forecastMonths.map((m) {
              final mult = m['multiplier'] as double;
              final projectedBill = baseBill * mult;
              final projectedUnits = baseUnits * mult;

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: isDark ? Colors.grey.shade900.withAlpha(50) : Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          m['month'] as String,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${m['season']} • ${projectedUnits.toStringAsFixed(0)} kWh',
                          style: TextStyle(fontSize: 11.5, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                    Text(
                      'Rs. ${projectedBill.toStringAsFixed(0)}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14.5,
                        color: mult > 1.1 ? Colors.red.shade700 : Colors.teal.shade700,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ],
        ),
      ),
    );
  }
}
