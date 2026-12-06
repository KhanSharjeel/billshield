import 'dart:math';
import 'package:flutter/material.dart';
import 'package:billshield/models/bill_calculation.dart';

class ConsumptionTrendChart extends StatelessWidget {
  final List<BillCalculation> savedBills;

  const ConsumptionTrendChart({super.key, required this.savedBills});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (savedBills.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
          child: Column(
            children: [
              Icon(Icons.auto_graph_rounded, size: 40, color: theme.colorScheme.outline),
              const SizedBox(height: 8),
              const Text(
                'No Saved Consumption Records',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              const SizedBox(height: 4),
              Text(
                'Save calculation simulations to view your monthly consumption trends.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      );
    }

    final recentBills = savedBills.take(6).toList().reversed.toList();
    final maxUnits = recentBills.map((b) => b.totalUnits).fold(250.0, max);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.show_chart_rounded,
                      color: theme.colorScheme.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Monthly Consumption Trend',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Text(
                  '200u Limit Line',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.orange.shade800,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 150,
              child: CustomPaint(
                size: const Size(double.infinity, 150),
                painter: _TrendChartPainter(
                  bills: recentBills,
                  maxUnits: maxUnits,
                  primaryColor: theme.colorScheme.primary,
                  warningColor: Colors.orange.shade800,
                  gridColor: theme.colorScheme.outlineVariant.withOpacity(0.5),
                  textColor: theme.textTheme.bodySmall?.color ?? Colors.grey,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrendChartPainter extends CustomPainter {
  final List<BillCalculation> bills;
  final double maxUnits;
  final Color primaryColor;
  final Color warningColor;
  final Color gridColor;
  final Color textColor;

  _TrendChartPainter({
    required this.bills,
    required this.maxUnits,
    required this.primaryColor,
    required this.warningColor,
    required this.gridColor,
    required this.textColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const bottomPadding = 24.0;
    const topPadding = 12.0;
    final chartHeight = size.height - bottomPadding - topPadding;
    final barWidth = size.width / (bills.length * 2);

    final linePaint = Paint()
      ..color = warningColor.withOpacity(0.7)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    // Draw 200 unit threshold line
    final limitY = topPadding + chartHeight * (1 - (200.0 / maxUnits).clamp(0.0, 1.0));
    final path = Path()
      ..moveTo(0, limitY)
      ..lineTo(size.width, limitY);

    canvas.drawPath(path, linePaint);

    final barPaint = Paint()..style = PaintingStyle.fill;

    final textPainter = TextPainter(
      textDirection: TextDirection.ltr,
    );

    for (int i = 0; i < bills.length; i++) {
      final bill = bills[i];
      final x = (i * 2 + 0.5) * barWidth + barWidth / 2;
      final barHeight = (bill.totalUnits / maxUnits).clamp(0.05, 1.0) * chartHeight;
      final y = topPadding + chartHeight - barHeight;

      barPaint.color = bill.isProtected ? primaryColor : const Color(0xFFD95757);

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, barWidth, barHeight),
          const Radius.circular(6),
        ),
        barPaint,
      );

      // Value label
      textPainter.text = TextSpan(
        text: '${bill.totalUnits.round()}u',
        style: TextStyle(
          color: textColor,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(x + (barWidth - textPainter.width) / 2, y - 14),
      );

      // Month label
      final monthStr = '${bill.timestamp.month}/${bill.timestamp.day}';
      textPainter.text = TextSpan(
        text: monthStr,
        style: TextStyle(
          color: textColor,
          fontSize: 10,
        ),
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(x + (barWidth - textPainter.width) / 2, size.height - 18),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TrendChartPainter oldDelegate) {
    return oldDelegate.bills != bills || oldDelegate.maxUnits != maxUnits;
  }
}
