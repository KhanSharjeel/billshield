import 'package:flutter/material.dart';

class BillShieldLogo extends StatelessWidget {
  final double size;
  final bool showText;
  final TextStyle? textStyle;

  const BillShieldLogo({
    super.key,
    this.size = 36.0,
    this.showText = true,
    this.textStyle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(size * 0.22),
          child: Image.asset(
            'images/billshield_logo.png',
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                borderRadius: BorderRadius.circular(size * 0.22),
              ),
              child: Icon(
                Icons.electric_bolt_rounded,
                color: Colors.white,
                size: size * 0.6,
              ),
            ),
          ),
        ),
        if (showText) ...[
          const SizedBox(width: 10),
          Text(
            'BillShield',
            style: textStyle ??
                TextStyle(
                  fontSize: size * 0.55,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.3,
                  color: isDark ? Colors.white : theme.colorScheme.secondary,
                ),
          ),
        ],
      ],
    );
  }
}
