import 'package:flutter/material.dart';
import 'package:billshield/models/electricity_provider.dart';
import 'package:billshield/database/app_database.dart';

class OnboardingScreen extends StatefulWidget {
  final VoidCallback onCompleted;

  const OnboardingScreen({super.key, required this.onCompleted});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _step = 0;
  String _disco = 'IESCO';
  bool _isThreePhase = false;
  bool _hasSolar = false;
  bool _hasBattery = true;
  String _printedCategory = 'protected';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Household Onboarding (Step  of 4)'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LinearProgressIndicator(value: (_step + 1) / 4.0, minHeight: 6),
                const SizedBox(height: 24),
                Expanded(
                  child: SingleChildScrollView(
                    child: _buildStepContent(),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (_step > 0)
                      OutlinedButton(
                        onPressed: () => setState(() => _step--),
                        child: const Text('Back'),
                      )
                    else
                      const SizedBox.shrink(),
                    FilledButton(
                      onPressed: () async {
                        if (_step < 3) {
                          setState(() => _step++);
                        } else {
                          await AppDatabase.instance.setSetting('onboarding_completed', 'true');
                          await AppDatabase.instance.setSetting('provider', _disco);
                          await AppDatabase.instance.setSetting('isThreePhase', _isThreePhase.toString());
                          widget.onCompleted();
                        }
                      },
                      child: Text(_step == 3 ? 'Get Started' : 'Continue'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStepContent() {
    switch (_step) {
      case 0:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Welcome to BillShield', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Set up your electricity provider and connection type for accurate NEPRA tariff calculations.'),
            const SizedBox(height: 20),
            DropdownButtonFormField<String>(
              value: _disco,
              decoration: const InputDecoration(labelText: 'Electric Distribution Company (DISCO)'),
              items: ElectricityProvider.allProviders
                  .map((p) => DropdownMenuItem(value: p.code, child: Text('${p.code} — ${p.fullName}')))
                  .toList(),
              onChanged: (val) {
                if (val != null) setState(() => _disco = val);
              },
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Three-Phase Meter Connection'),
              subtitle: const Text('Applies higher meter rent (Rs. 100) and commercial rules'),
              value: _isThreePhase,
              onChanged: (val) => setState(() => _isThreePhase = val),
            ),
          ],
        );
      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Protected Status & History', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Select your usual consumption category or estimated billing tier.'),
            const SizedBox(height: 20),
            RadioListTile<String>(
              title: const Text('Protected Consumer (≤ 200 kWh/month)'),
              subtitle: const Text('Subsidized base energy slab rates'),
              value: 'protected',
              groupValue: _printedCategory,
              onChanged: (val) => setState(() => _printedCategory = val ?? 'protected'),
            ),
            RadioListTile<String>(
              title: const Text('Unprotected Consumer (> 200 kWh/month)'),
              subtitle: const Text('Standard progressive slab rates'),
              value: 'unprotected',
              groupValue: _printedCategory,
              onChanged: (val) => setState(() => _printedCategory = val ?? 'unprotected'),
            ),
          ],
        );
      case 2:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Solar & Backup Systems', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Configure your solar PV net-metering and UPS backup equipment.'),
            const SizedBox(height: 20),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Solar PV System Installed'),
              subtitle: const Text('Enables net-metering and net-billing export credit simulation'),
              value: _hasSolar,
              onChanged: (val) => setState(() => _hasSolar = val),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('UPS / Battery Backup Installed'),
              subtitle: const Text('Enables autonomy runtime calculations during load shedding'),
              value: _hasBattery,
              onChanged: (val) => setState(() => _hasBattery = val),
            ),
          ],
        );
      case 3:
      default:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Ready to Forecast', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Your household configuration is prepared. BillShield will now track your slabs, appliances, and energy flows offline-first.'),
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('DISCO: ', style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text('Connection: '),
                    Text('Category: '),
                    Text('Solar PV: '),
                    Text('Battery Backup: '),
                  ],
                ),
              ),
            ),
          ],
        );
    }
  }
}
