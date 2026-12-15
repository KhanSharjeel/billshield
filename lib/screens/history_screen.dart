import 'package:flutter/material.dart';
import 'package:billshield/models/bill_calculation.dart';
import 'dart:async';
import 'package:billshield/services/bill_history_service.dart';
import 'package:billshield/services/supabase_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:billshield/services/pdf_report_service.dart';
import 'package:billshield/screens/bill_breakdown_screen.dart';

class HistoryScreen extends StatefulWidget {
  final bool isVisible;
  final VoidCallback? onStartEstimate;

  const HistoryScreen({super.key, this.isVisible = true, this.onStartEstimate});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<BillCalculation> _bills = [];
  List<BillCalculation> _filteredBills = [];
  final TextEditingController _searchController = TextEditingController();
  bool _isLoading = true;
  bool _isSupabaseConnected = false;
  int _loadRequest = 0;
  StreamSubscription<AuthState>? _authChanges;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_filterBills);
    if (widget.isVisible) _loadBills();
    _authChanges = SupabaseService.client?.auth.onAuthStateChange.listen((event) {
      if (!mounted || !widget.isVisible) return;
      setState(() { _bills = []; _filteredBills = []; });
      _loadBills();
    });
  }

  @override
  void didUpdateWidget(covariant HistoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isVisible && !oldWidget.isVisible) _loadBills();
  }

  @override
  void dispose() {
    _authChanges?.cancel();
    _searchController.removeListener(_filterBills);
    _searchController.dispose();
    super.dispose();
  }

  void _filterBills() {
    final query = _searchController.text.trim().toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filteredBills = _bills;
      } else {
        _filteredBills = _bills.where((b) {
          return b.provider.toLowerCase().contains(query) ||
              b.totalUnits.toString().contains(query) ||
              b.totalBill.toString().contains(query);
        }).toList();
      }
    });
  }

  Future<void> _loadBills() async {
    if (!mounted) return;
    final request = ++_loadRequest;
    setState(() => _isLoading = true);
    try {
      final result = await BillHistoryService.load();
      if (!mounted || request != _loadRequest) return;
      setState(() {
        _isSupabaseConnected = result.cloudAvailable;
        _bills = result.bills;
      });
      _filterBills();
    } catch (_) {
      if (mounted && request == _loadRequest) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Couldn’t load saved estimates. Try refreshing.')),
        );
      }
    } finally {
      if (mounted && request == _loadRequest) setState(() => _isLoading = false);
    }
  }

  Future<void> _removeEstimates(List<BillCalculation> bills) async {
    final removed = <BillCalculation>[];
    for (final bill in bills) {
      try {
        await BillHistoryService.delete(bill);
        removed.add(bill);
      } catch (_) {
        // Leave estimates that could not be removed available for retry.
      }
    }
    await _loadBills();
    if (!mounted) return;
    final message = removed.length == bills.length
        ? (removed.length == 1 ? 'Estimate removed.' : 'Estimates removed.')
        : 'Some estimates could not be removed. Try again when your account is online.';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        action: removed.isEmpty ? null : SnackBarAction(
          label: 'Undo',
          onPressed: () async {
            try {
              for (final bill in removed) {
                await BillHistoryService.save(BillHistoryService.prepare(bill, restore: true));
              }
              await _loadBills();
            } catch (_) {
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Couldn’t restore all removed estimates.')),
              );
            }
          },
        ),
      ),
    );
  }

  void _exportPdfReport(BillCalculation bill) {
    final reportText = PdfReportService.generateAuditReportText(
      calculation: bill,
      appliances: [],
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Energy Audit & Tariff Report — ${bill.provider}'),
        content: SizedBox(
          width: 500,
          child: SingleChildScrollView(
            child: SelectableText(
              reportText,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Saved Bill History'),
        actions: [
          IconButton(
            icon: const Icon(Icons.sync_rounded),
            tooltip: 'Refresh history',
            onPressed: _isLoading ? null : _loadBills,
          ),
          if (_bills.isNotEmpty)
            PopupMenuButton<String>(
              onSelected: (val) {
                if (val == 'clear') {
                  showDialog(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Clear History'),
                      content: const Text(
                        'Are you sure you want to delete all saved bill simulations?',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Cancel'),
                        ),
                        FilledButton(
                          onPressed: () {
                            Navigator.pop(ctx);
                            _removeEstimates(List.of(_bills));
                          },
                          child: const Text('Clear All'),
                        ),
                      ],
                    ),
                  );
                }
              },
              itemBuilder: (ctx) => [
                const PopupMenuItem(
                  value: 'clear',
                  child: Row(
                    children: [
                      Icon(Icons.delete_sweep_rounded, color: Colors.red, size: 20),
                      SizedBox(width: 8),
                      Text('Clear History', style: TextStyle(color: Colors.red)),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    Icon(
                      _isSupabaseConnected ? Icons.cloud_done : Icons.cloud_off,
                      size: 16,
                      color: _isSupabaseConnected ? Colors.green.shade700 : Colors.red.shade700,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        _isSupabaseConnected ? 'Cloud sync available' : 'Estimates saved on this device',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
              if (_bills.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search by provider, units or amount',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 18),
                              onPressed: () => _searchController.clear(),
                            )
                          : null,
                    ),
                  ),
                ),

              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _filteredBills.isEmpty
                        ? Center(
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.history_toggle_off_rounded,
                                    size: 64,
                                    color: theme.colorScheme.outline,
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    _bills.isEmpty
                                        ? 'No saved estimates yet'
                                        : 'No matching estimates',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    _bills.isEmpty
                                        ? 'Save a bill estimate to find it here later.'
                                        : 'Try a different provider, number of units or amount.',
                                    textAlign: TextAlign.center,
                                  ),
                                  if (_bills.isEmpty && widget.onStartEstimate != null)
                                    TextButton(
                                      onPressed: widget.onStartEstimate,
                                      child: const Text('Estimate my bill'),
                                    ),
                                ],
                              ),
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(12),
                            itemCount: _filteredBills.length,
                            itemBuilder: (context, index) {
                              final bill = _filteredBills[index];
                              final dateStr =
                                  '${bill.timestamp.day}/${bill.timestamp.month}/${bill.timestamp.year} ${bill.timestamp.hour}:${bill.timestamp.minute.toString().padLeft(2, '0')}';
                              return Card(
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: bill.isProtected
                                        ? Colors.green.shade100
                                        : Colors.orange.shade100,
                                    child: Icon(
                                      bill.isProtected
                                          ? Icons.shield_outlined
                                          : Icons.warning_amber_rounded,
                                      color: bill.isProtected
                                          ? Colors.green.shade800
                                          : Colors.orange.shade800,
                                    ),
                                  ),
                                  title: Text(
                                    '${bill.provider} • Rs. ${bill.totalBill.toStringAsFixed(0)}',
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  subtitle: Text(
                                    '${bill.totalUnits.toStringAsFixed(1)} kWh • ${bill.tariffCategory ?? (bill.isProtected ? "Protected" : "Unprotected")}${bill.isThreePhase ? " • 3-Phase" : ""}\n$dateStr',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  isThreeLine: true,
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.article_outlined),
                                        tooltip: 'View tariff report',
                                        onPressed: () => _exportPdfReport(bill),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete_outline_rounded,
                                            color: Colors.redAccent),
                                        tooltip: 'Delete',
                                        onPressed: () => _removeEstimates([bill]),
                                      ),
                                    ],
                                  ),
                                  onTap: () async {
                                    await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            BillBreakdownScreen(
                                              calculation: bill,
                                              alreadySaved: true,
                                            ),
                                      ),
                                    );
                                    if (mounted) await _loadBills();
                                  },
                                ),
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
