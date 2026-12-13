import 'package:flutter/material.dart';
import 'package:billshield/theme/app_theme.dart';

enum BadgeStatus { ok, warn, bad, brand, mute }

class StatusBadge extends StatelessWidget {
  final String label;
  final BadgeStatus status;
  final IconData? icon;

  const StatusBadge({
    super.key,
    required this.label,
    this.status = BadgeStatus.brand,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    Color bg;
    Color fg;

    switch (status) {
      case BadgeStatus.ok:
        bg = isDark ? AppColors.darkOk.withAlpha(40) : AppColors.ok.withAlpha(30);
        fg = isDark ? AppColors.darkOk : AppColors.ok;
        break;
      case BadgeStatus.warn:
        bg = isDark ? AppColors.darkWarn.withAlpha(40) : AppColors.warn.withAlpha(40);
        fg = isDark ? AppColors.darkWarn : AppColors.warnFg;
        break;
      case BadgeStatus.bad:
        bg = isDark ? AppColors.darkBad.withAlpha(40) : AppColors.bad.withAlpha(30);
        fg = isDark ? AppColors.darkBad : AppColors.bad;
        break;
      case BadgeStatus.brand:
        bg = isDark ? AppColors.darkBrand.withAlpha(40) : AppColors.brandSoft;
        fg = isDark ? AppColors.darkBrand : AppColors.brand;
        break;
      case BadgeStatus.mute:
        bg = isDark ? AppColors.darkSeg : AppColors.seg;
        fg = isDark ? AppColors.darkMute : AppColors.mute;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}
