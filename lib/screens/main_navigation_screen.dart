import 'package:flutter/material.dart';
import 'package:billshield/screens/dashboard_screen.dart';
import 'package:billshield/screens/nepra_calculator_screen.dart';
import 'package:billshield/screens/appliances_screen.dart';
import 'package:billshield/screens/energy_hub_screen.dart';
import 'package:billshield/screens/history_screen.dart';
import 'package:billshield/screens/settings_screen.dart';
import 'package:billshield/screens/component_showcase_screen.dart';
import 'package:billshield/widgets/limelight_navigation_bar.dart';

class MainNavigationScreen extends StatefulWidget {
  final bool isDarkMode;
  final ValueChanged<bool>? onThemeChanged;

  const MainNavigationScreen({
    super.key,
    this.isDarkMode = false,
    this.onThemeChanged,
  });

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final List<Widget> screens = [
      SizedBox.expand(
        child: DashboardScreen(
          isDarkMode: widget.isDarkMode,
          onThemeChanged: widget.onThemeChanged,
          onNavigateTab: (index) {
            setState(() => _currentIndex = index);
          },
        ),
      ),
      const SizedBox.expand(child: NepraCalculatorScreen()),
      const SizedBox.expand(child: AppliancesScreen()),
      const SizedBox.expand(child: EnergyHubScreen()),
      const SizedBox.expand(child: HistoryScreen()),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.electric_bolt_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            const Text('BillShield'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('No new notifications. All tariffs are up to date.')),
              );
            },
          ),
          IconButton(
            tooltip: 'Design System Showcase',
            icon: const Icon(Icons.palette_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ComponentShowcaseScreen()),
              );
            },
          ),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SettingsScreen(
                    isDarkMode: widget.isDarkMode,
                    onThemeChanged: widget.onThemeChanged,
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      bottomNavigationBar: LimelightNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
      ),
    );
  }
}
