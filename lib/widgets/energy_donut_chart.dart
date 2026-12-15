import 'dart:math';
import 'package:flutter/material.dart';
import 'package:billshield/models/appliance_item.dart';
import 'package:billshield/services/appliance_calculator.dart';

class EnergyDonutChart extends StatefulWidget {
  final List<ApplianceItem> appliances;
  final double? totalBillPkr;

  const EnergyDonutChart({
    super.key,
    required this.appliances,
    this.totalBillPkr,
  });

  static const Map<String, Color> categoryColors = {
    'Cooling & HVAC': Color(0xFF00897B),
    'Refrigeration': Color(0xFF0288D1),
    'Water & Heating': Color(0xFFF57C00),
    'Lighting': Color(0xFFFBC02D),
    'Electronics': Color(0xFF7B1FA2),
    'Other': Color(0xFF78909C),
  };

  @override
  State<EnergyDonutChart> createState() => _EnergyDonutChartState();
}

class _EnergyDonutChartState extends State<EnergyDonutChart> {
  String? _selectedCategory;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final categoryUnits = ApplianceCalculator.getUnitsByCategory(widget.appliances);
    final totalUnits = ApplianceCalculator.calculateTotalMonthlyUnits(widget.appliances);
    final safeTotal = totalUnits > 0 ? totalUnits : 1.0;

    final activeEntries = categoryUnits.entries.where((e) => e.value > 0).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.donut_large_rounded,
                      color: theme.colorScheme.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Load Distribution by Category',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Text(
                  '${widget.appliances.length} Appliances',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (activeEntries.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text('No active load to visualize.'),
                ),
              )
            else ...[
              Row(
                children: [
                  SizedBox(
                    width: 140,
                    height: 140,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CustomPaint(
                          size: const Size(140, 140),
                          painter: _DonutChartPainter(
                            entries: activeEntries,
                            total: safeTotal,
                            colors: EnergyDonutChart.categoryColors,
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${totalUnits.toStringAsFixed(0)} kWh',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            if (widget.totalBillPkr case final double totalBill) Text(
                              'Rs. ${totalBill.toStringAsFixed(0)}',
                              style: TextStyle(
                                fontSize: 11,
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: activeEntries.map((entry) {
                        final color = EnergyDonutChart.categoryColors[entry.key] ?? Colors.grey;
                        final pct = (entry.value / safeTotal) * 100;
                        final isSelected = _selectedCategory == entry.key;

                        return InkWell(
                          onTap: () {
                            setState(() {
                              _selectedCategory = isSelected ? null : entry.key;
                            });
                          },
                          borderRadius: BorderRadius.circular(6),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            child: Row(
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: color,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    entry.key,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${entry.value.toStringAsFixed(0)}u (${pct.toStringAsFixed(0)}%)',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DonutChartPainter extends CustomPainter {
  final List<MapEntry<String, double>> entries;
  final double total;
  final Map<String, Color> colors;

  _DonutChartPainter({
    required this.entries,
    required this.total,
    required this.colors,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = min(size.width, size.height) / 2 - 8;
    const strokeWidth = 18.0;

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    double startAngle = -pi / 2;

    for (final entry in entries) {
      final sweepAngle = (entry.value / total) * 2 * pi;
      paint.color = colors[entry.key] ?? Colors.grey;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle + 0.04, // slight segment gap
        max(0.01, sweepAngle - 0.08),
        false,
        paint,
      );

      startAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutChartPainter oldDelegate) {
    return oldDelegate.total != total || oldDelegate.entries != entries;
  }
}
