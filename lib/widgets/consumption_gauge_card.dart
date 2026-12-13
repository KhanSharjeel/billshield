import 'package:flutter/material.dart';
import 'package:billshield/theme/app_theme.dart';
import 'package:billshield/widgets/status_badge.dart';

class ConsumptionGaugeCard extends StatelessWidget {
  final double totalUnits;
  final bool isProtected;
  final VoidCallback? onTap;

  const ConsumptionGaugeCard({
    super.key,
    required this.totalUnits,
    required this.isProtected,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final progress = (totalUnits / 200.0).clamp(0.0, 1.0);
    final isOver = totalUnits > 200.0;
    final isWarn = totalUnits > 150.0 && !isOver;

    BadgeStatus badgeStatus;
    String badgeText;
    if (!isProtected || isOver) {
      badgeStatus = BadgeStatus.bad;
      badgeText = 'UNPROTECTED (>200 kWh)';
    } else if (isWarn) {
      badgeStatus = BadgeStatus.warn;
      badgeText = 'APPROACHING LIMIT (150-200 kWh)';
    } else {
      badgeStatus = BadgeStatus.ok;
      badgeText = 'PROTECTED CONSUMER (≤200 kWh)';
    }

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Protected Slab Threshold',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  StatusBadge(label: badgeText, status: badgeStatus),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${totalUnits.toStringAsFixed(1)} kWh',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      fontFamily: 'Inter',
                    ),
                  ),
                  const Text(
                    'Limit: 200 kWh',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 10,
                  backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    isOver ? AppColors.bad : (isWarn ? AppColors.warn : AppColors.ok),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                isOver
                    ? 'Exceeding protected tier by ${(totalUnits - 200).toStringAsFixed(1)} units.'
                    : '${(200 - totalUnits).toStringAsFixed(1)} units remaining in subsidized protected tier.',
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
