import 'package:flutter/material.dart';

class LimelightNavigationBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const LimelightNavigationBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final largeText = MediaQuery.textScalerOf(context).scale(12) > 15;
    return NavigationBar(
      selectedIndex: currentIndex,
      onDestinationSelected: onTap,
      height: largeText ? 86 : 72,
      labelBehavior: largeText
          ? NavigationDestinationLabelBehavior.onlyShowSelected
          : NavigationDestinationLabelBehavior.alwaysShow,
      destinations: const [
        NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home'),
        NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined), label: 'Estimate'),
        NavigationDestination(
            icon: Icon(Icons.devices_outlined), label: 'Appliances'),
        NavigationDestination(icon: Icon(Icons.bolt_outlined), label: 'Energy'),
        NavigationDestination(
            icon: Icon(Icons.history_rounded), label: 'History'),
      ],
    );
  }
}
