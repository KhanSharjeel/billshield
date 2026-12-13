import 'package:flutter/material.dart';

class SourceBadge extends StatelessWidget {
  final String sourceLabel;
  final bool isVerified;

  const SourceBadge({
    super.key,
    required this.sourceLabel,
    this.isVerified = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: isVerified ? Colors.green.withAlpha(25) : Colors.orange.withAlpha(25),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isVerified ? Colors.green.withAlpha(100) : Colors.orange.withAlpha(100),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isVerified ? Icons.verified_rounded : Icons.info_outline_rounded,
            size: 10,
            color: isVerified ? Colors.green.shade700 : Colors.orange.shade800,
          ),
          const SizedBox(width: 4),
          Text(
            sourceLabel,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: isVerified ? Colors.green.shade900 : Colors.orange.shade900,
            ),
          ),
        ],
      ),
    );
  }
}
