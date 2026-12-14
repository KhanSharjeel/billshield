import 'package:flutter/material.dart';
import 'package:billshield/models/bill_calculation.dart';

class SmartAlertsCard extends StatelessWidget {
  final BillCalculation? latestCalculation;
  final double totalUnits;
  final bool isProtected;

  const SmartAlertsCard({
    super.key,
    this.latestCalculation,
    required this.totalUnits,
    required this.isProtected,
  });

  @override
  Widget build(BuildContext context) {
    final alerts = _generateAlerts();

    if (alerts.isEmpty) return const SizedBox.shrink();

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
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade100,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.notifications_active_rounded, color: Colors.amber.shade800, size: 22),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Smart Tariff Alerts & Recommendations',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const Divider(height: 24),
            ...alerts.map((alert) => _buildAlertItem(context, alert)).toList(),
          ],
        ),
      ),
    );
  }

  List<Map<String, dynamic>> _generateAlerts() {
    final list = <Map<String, dynamic>>[];

    // 1. Protected Status Threshold Alert
    if (isProtected && totalUnits > 170 && totalUnits <= 200) {
      list.add({
        'title': 'Approaching 200 kWh Slab Limit',
        'desc': 'You are at ${totalUnits.toStringAsFixed(0)} kWh. Exceeding 200 kWh will forfeit your Protected consumer status and shift you to progressive unprotected slab rates.',
        'icon': Icons.warning_amber_rounded,
        'color': Colors.amber.shade800,
        'bg': Colors.amber.shade50,
      });
    } else if (!isProtected && totalUnits <= 200) {
      list.add({
        'title': 'Unprotected Status Lock Notice',
        'desc': 'Your meter is currently locked into Unprotected slab rates due to historical consumption exceeding 200 kWh in past months.',
        'icon': Icons.info_outline_rounded,
        'color': Colors.blue.shade700,
        'bg': Colors.blue.shade50,
      });
    } else if (totalUnits > 400) {
      list.add({
        'title': 'High Consumption Tier Alert',
        'desc': 'Your monthly consumption exceeds 400 kWh. Consider adopting inverter appliances or a solar PV net-metering setup to reduce heavy baseline grid costs.',
        'icon': Icons.bolt_rounded,
        'color': Colors.red.shade700,
        'bg': Colors.red.shade50,
      });
    }

    // 2. Peak Hours TOU Alert
    if (latestCalculation != null && latestCalculation!.peakUnits > 25) {
      list.add({
        'title': 'High Peak Hours (TOU) Usage',
        'desc': '${latestCalculation!.peakUnits.toStringAsFixed(0)} kWh consumed during peak hours (6 PM – 10 PM) billed at Rs. 48.00/kWh. Shifting heavy loads saves significant utility costs.',
        'icon': Icons.access_time_rounded,
        'color': Colors.deepOrange.shade700,
        'bg': Colors.deepOrange.shade50,
      });
    }

    // 3. FPA Surcharge Notice
    if (latestCalculation != null && latestCalculation!.fpaCharge > 0) {
      final fpaRate = latestCalculation!.totalUnits > 0
          ? latestCalculation!.fpaCharge / latestCalculation!.totalUnits
          : 2.50;
      list.add({
        'title': 'Active Fuel Price Adjustment (FPA)',
        'desc': 'An active FPA surcharge of Rs. ${fpaRate.toStringAsFixed(2)}/kWh adds Rs. ${latestCalculation!.fpaCharge.toStringAsFixed(0)} to your monthly bill.',
        'icon': Icons.local_fire_department_rounded,
        'color': Colors.purple.shade700,
        'bg': Colors.purple.shade50,
      });
    }

    // Default general tip if few alerts
    if (list.isEmpty) {
      list.add({
        'title': 'Energy Optimization Tip',
        'desc': 'Your household energy profile is within optimal NEPRA tariff thresholds. Keep monitoring appliance runtime during peak hours.',
        'icon': Icons.check_circle_outline_rounded,
        'color': Colors.teal.shade700,
        'bg': Colors.teal.shade50,
      });
    }

    return list;
  }

  Widget _buildAlertItem(BuildContext context, Map<String, dynamic> alert) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? (alert['color'] as Color).withAlpha(25) : alert['bg'],
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: (alert['color'] as Color).withAlpha(60)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(alert['icon'] as IconData, color: alert['color'] as Color, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  alert['title'] as String,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5,
                    color: alert['color'] as Color,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  alert['desc'] as String,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.grey.shade300 : Colors.grey.shade800,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
