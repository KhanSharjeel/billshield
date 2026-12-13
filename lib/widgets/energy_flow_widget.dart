import 'package:flutter/material.dart';
import 'package:billshield/theme/app_theme.dart';
import 'package:billshield/models/bill_calculation.dart';

class EnergyFlowWidget extends StatelessWidget {
  final BillCalculation calculation;
  final double solarGenerationKwh;
  final double batteryDischargeKwh;

  const EnergyFlowWidget({
    super.key,
    required this.calculation,
    this.solarGenerationKwh = 0.0,
    this.batteryDischargeKwh = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    final totalConsumption = calculation.totalUnits + solarGenerationKwh;
    final gridImport = calculation.totalUnits;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Interactive Energy Flow Balance',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.brand.withAlpha(25),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text('Simulated Flow', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.brand)),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _flowSourceNode(context, Icons.bolt, 'Grid Import', ' kWh', AppColors.brand),
                const Icon(Icons.arrow_forward_rounded, color: Colors.grey, size: 20),
                _flowSourceNode(context, Icons.home, 'Household Load', ' kWh', AppColors.navy),
                const Icon(Icons.arrow_forward_rounded, color: Colors.grey, size: 20),
                _flowSourceNode(context, Icons.wb_sunny, 'Solar Generation', ' kWh', Colors.amber.shade700),
              ],
            ),
            const SizedBox(height: 16),
            LinearProgressIndicator(
              value: totalConsumption > 0 ? (gridImport / totalConsumption).clamp(0.0, 1.0) : 1.0,
              minHeight: 8,
              backgroundColor: Colors.amber.shade100,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.brand),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Grid Dependency: %', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                Text('Solar Self-Consumption: %', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _flowSourceNode(BuildContext context, IconData icon, String label, String value, Color color) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withAlpha(30),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500)),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color)),
      ],
    );
  }
}
