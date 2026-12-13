import 'package:flutter/material.dart';
import 'package:billshield/widgets/status_badge.dart';
import 'package:billshield/widgets/source_badge.dart';
import 'package:billshield/widgets/consumption_gauge_card.dart';

class ComponentShowcaseScreen extends StatelessWidget {
  const ComponentShowcaseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Figma Design System Showcase'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Figma Make UI & Token Reference',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Demonstrating native Flutter implementation of exact Figma design tokens, typography, and interactive components.',
            style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 13),
          ),
          const SizedBox(height: 20),

          // 1. Status Badges
          const Text('Status Badges', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 8),
          const Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              StatusBadge(label: 'Protected', status: BadgeStatus.ok, icon: Icons.shield),
              StatusBadge(label: 'Warning', status: BadgeStatus.warn, icon: Icons.warning),
              StatusBadge(label: 'Unprotected', status: BadgeStatus.bad, icon: Icons.error),
              StatusBadge(label: 'Active DISCO', status: BadgeStatus.brand, icon: Icons.bolt),
              StatusBadge(label: 'Offline Cache', status: BadgeStatus.mute, icon: Icons.cloud_off),
            ],
          ),
          const SizedBox(height: 20),

          // 2. Source Badges
          const Text('Source Provenance Badges', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 8),
          const Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              SourceBadge(sourceLabel: 'NEPRA Official S.R.O. 251(I)/2026', isVerified: true),
              SourceBadge(sourceLabel: 'User Entered Estimate', isVerified: false),
            ],
          ),
          const SizedBox(height: 20),

          // 3. Consumption Gauges
          const Text('Consumption Threshold Gauges', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 8),
          const ConsumptionGaugeCard(totalUnits: 147.5, isProtected: true),
          const SizedBox(height: 12),
          const ConsumptionGaugeCard(totalUnits: 285.0, isProtected: false),
          const SizedBox(height: 20),

          // 4. Buttons
          const Text('Action Buttons', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: () {},
            icon: const Icon(Icons.analytics_outlined),
            label: const Text('Calculate Itemized Bill'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () {},
            icon: const Icon(Icons.sync),
            label: const Text('Test MySQL Sync Connection'),
          ),
          const SizedBox(height: 20),

          // 5. Input Fields
          const Text('Form Inputs', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 8),
          const TextField(
            decoration: InputDecoration(
              labelText: 'Monthly Consumed Units (kWh)',
              hintText: 'e.g. 180',
              prefixIcon: Icon(Icons.speed_rounded),
            ),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }
}
