import 'package:flutter/material.dart';
import 'package:billshield/models/electricity_provider.dart';
import 'package:billshield/database/app_database.dart';
import 'package:billshield/services/supabase_sync_service.dart';
import 'package:billshield/services/supabase_service.dart';
import 'package:billshield/screens/auth_screen.dart';
import 'package:billshield/widgets/bill_shield_logo.dart';

class SettingsScreen extends StatefulWidget {
  final bool isDarkMode;
  final ValueChanged<bool>? onThemeChanged;

  const SettingsScreen({
    super.key,
    this.isDarkMode = false,
    this.onThemeChanged,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _defaultProvider = 'IESCO';
  bool _isThreePhase = false;
  bool _is6MonthLocked = false;
  bool _isCheckingSupabase = false;
  bool? _supabaseConnected;

  @override
  void initState() {
    super.initState();
    _loadSettings();
    _checkSupabaseStatus();
  }

  Future<void> _loadSettings() async {
    final provider = await AppDatabase.instance.getSetting('provider');
    final threePhase = await AppDatabase.instance.getSetting('isThreePhase');
    final sixMonth = await AppDatabase.instance.getSetting('is6MonthUnprotectedLocked');
    if (mounted) {
      setState(() {
        if (provider != null) _defaultProvider = provider;
        if (threePhase != null) _isThreePhase = threePhase == 'true';
        if (sixMonth != null) _is6MonthLocked = sixMonth == 'true';
      });
    }
  }

  Future<void> _checkSupabaseStatus() async {
    setState(() => _isCheckingSupabase = true);
    final connected = await SupabaseSyncService.checkConnection();
    if (mounted) {
      setState(() {
        _supabaseConnected = connected;
        _isCheckingSupabase = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings & Info')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              
              // Account & Cloud Sync Section
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Supabase Cloud Account',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        SupabaseService.client?.auth.currentUser != null
                            ? 'Signed in as: ${SupabaseService.client?.auth.currentUser?.email}'
                            : 'Operating in Guest Mode. Optional cloud sync is available.',
                        style: const TextStyle(fontSize: 13),
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton.icon(
                          icon: Icon(SupabaseService.client?.auth.currentUser != null ? Icons.logout : Icons.login),
                          label: Text(SupabaseService.client?.auth.currentUser != null ? 'Sign Out' : 'Sign In / Register'),
                          onPressed: () async {
                            if (SupabaseService.client?.auth.currentUser != null) {
                              await SupabaseSyncService.signOut();
                              if (!context.mounted) return;
                              setState(() {});
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Signed out from Supabase.')),
                              );
                            } else {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const AuthScreen()),
                              );
                              if (!context.mounted) return;
                              setState(() {});
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
// General Section
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'General Preferences',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      const SizedBox(height: 12),
                      if (widget.onThemeChanged != null)
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Dark Mode Theme'),
                          subtitle: const Text('Switch between Light and Dark interface modes'),
                          value: widget.isDarkMode,
                          onChanged: widget.onThemeChanged,
                        ),
                      DropdownButtonFormField<String>(
                        initialValue: _defaultProvider,
                        decoration: const InputDecoration(
                          labelText: 'Default Electricity DISCO',
                        ),
                        items: ElectricityProvider.allProviders
                            .map((p) => DropdownMenuItem(
                                  value: p.code,
                                  child: Text('${p.code} — ${p.fullName}'),
                                ))
                            .toList(),
                        onChanged: (val) async {
                          if (val != null) {
                            setState(() => _defaultProvider = val);
                            await AppDatabase.instance.setSetting('provider', val);
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Three-Phase Meter Connection'),
                        subtitle: const Text(
                          'Applies 3-Phase higher meter rent (Rs. 100) and commercial/heavy load rules',
                          style: TextStyle(fontSize: 11),
                        ),
                        value: _isThreePhase,
                        onChanged: (val) async {
                          setState(() => _isThreePhase = val);
                          await AppDatabase.instance
                              .setSetting('isThreePhase', val.toString());
                        },
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('6-Month Unprotected Lock'),
                        subtitle: const Text(
                          'NEPRA Rule: Exceeding 200 units in recent months locks tariff to Unprotected',
                          style: TextStyle(fontSize: 11),
                        ),
                        value: _is6MonthLocked,
                        onChanged: (val) async {
                          setState(() => _is6MonthLocked = val);
                          await AppDatabase.instance
                              .setSetting('is6MonthUnprotectedLocked', val.toString());
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Data & Synchronization Section
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Database & Synchronization',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          if (_isCheckingSupabase)
                            const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          else
                            Chip(
                              avatar: Icon(
                                _supabaseConnected == true
                                    ? Icons.cloud_done
                                    : Icons.cloud_off,
                                size: 14,
                                color: _supabaseConnected == true
                                    ? Colors.green.shade900
                                    : Colors.red.shade900,
                              ),
                              label: Text(
                                _supabaseConnected == true
                                    ? 'Supabase Connected'
                                    : 'Supabase Offline',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: _supabaseConnected == true
                                      ? Colors.green.shade900
                                      : Colors.red.shade900,
                                ),
                              ),
                              backgroundColor: _supabaseConnected == true
                                  ? Colors.green.shade100
                                  : Colors.red.shade100,
                              visualDensity: VisualDensity.compact,
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Local Storage: SQLite billshield.db + Hive Cache\nCloud Database: https://qcczosktrxxvikwqcveg.supabase.co',
                        style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerRight,
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.sync, size: 16),
                          label: const Text('Test Supabase Connection'),
                          onPressed: () async {
                            final messenger = ScaffoldMessenger.of(context);
                            await _checkSupabaseStatus();
                            if (!mounted) return;
                            final isConn = _supabaseConnected == true;
                            final url = 'https://qcczosktrxxvikwqcveg.supabase.co';
                            messenger.clearSnackBars();
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  isConn
                                      ? 'Successfully connected to Supabase PostgreSQL cloud database!'
                                      : 'Supabase cloud is offline at $url. Operating in offline-first mode.',
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // NEPRA Guide Section
              Card(
                child: ExpansionTile(
                  leading: Icon(
                    Icons.info_outline,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  title: const Text(
                    'NEPRA Tariff Regulations Guide',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  children: const [
                    Text(
                      '• Protected Consumers (≤ 200 kWh/month):\n'
                      '  Consistently consume <= 200 units per month for 6 consecutive months. Benefit from subsidized base energy rates (Rs. 11.69 to 14.16/u).\n\n'
                      '• 6-Month Unprotected Rule:\n'
                      '  Exceeding 200 units in any single month locks the consumer into Unprotected slab rates for the next 6 months.\n\n'
                      '• Unprotected Consumers (> 200 kWh/month):\n'
                      '  Crossing 200 units activates steep progressive slab rates (Rs. 23.59 up to 48.84/u).\n\n'
                      '• Peak Hours (TOU):\n'
                      '  Heavy appliances running during Peak Hours (6 PM to 10 PM) are billed at Rs. 48.00/kWh.\n\n'
                      '• Additional Charges:\n'
                      '  FPA (Fuel Price Adjustment), QTA (Quarterly Tariff Adjustment), 18% GST, PTV Fee (Rs. 35), and Meter Rent (Rs. 50 single-phase / Rs. 100 three-phase).',
                      style: TextStyle(height: 1.4, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Reset Section
              Card(
                child: ListTile(
                  leading: const Icon(Icons.delete_forever, color: Colors.redAccent),
                  title: const Text('Reset All Saved Workspace & Data'),
                  subtitle: const Text('Clears local storage & saved bill history'),
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Reset App Data?'),
                        content: const Text(
                          'This will clear all saved bills and restore default settings.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Cancel'),
                          ),
                          FilledButton(
                            onPressed: () async {
                              Navigator.pop(ctx);
                              await AppDatabase.instance.clearAllBills();
                              await AppDatabase.instance.setSetting('provider', 'IESCO');
                              await AppDatabase.instance.setSetting('fpaRate', '2.50');
                              await AppDatabase.instance.setSetting('qtaRate', '1.75');
                              await AppDatabase.instance.setSetting('fixedCharges', '0.0');
                              await AppDatabase.instance.setSetting('isThreePhase', 'false');
                              await AppDatabase.instance.setSetting('is6MonthUnprotectedLocked', 'false');
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('App data reset.')),
                                );
                                Navigator.pop(context);
                              }
                            },
                            child: const Text('Reset'),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 24),
              const Center(
                child: Column(
                  children: [
                    BillShieldLogo(size: 40),
                    SizedBox(height: 6),
                    Text(
                      'BillShield v1.0.0',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Offline-First Electricity Billing & Appliance Simulator',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
