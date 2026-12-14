import 'package:flutter/material.dart';
import 'package:billshield/models/bill_calculation.dart';
import 'package:billshield/database/app_database.dart';
import 'package:billshield/services/hive_storage_service.dart';
import 'package:billshield/services/supabase_sync_service.dart';
import 'package:billshield/services/pdf_report_service.dart';
import 'package:billshield/screens/bill_breakdown_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<BillCalculation> _bills = [];
  List<BillCalculation> _filteredBills = [];
  final TextEditingController _searchController = TextEditingController();
  bool _isLoading = true;
  bool _isSupabaseConnected = false;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_filterBills);
    _checkServerAndLoadBills();
  }

  @override
  void dispose() {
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

  Future<void> _checkServerAndLoadBills() async {
    final connected = await SupabaseSyncService.checkConnection();
    if (mounted) {
      setState(() {
        _isSupabaseConnected = connected;
      });
    }
    await _loadBills();
  }

  Future<void> _loadBills() async {
    setState(() => _isLoading = true);
    List<BillCalculation> bills = [];

    if (_isSupabaseConnected) {
      try {
        final remoteBills = await SupabaseSyncService.fetchBills();
        if (remoteBills.isNotEmpty) {
          bills = remoteBills;
        }
      } catch (e) {
        debugPrint('Supabase fetch error in history: $e');
      }
    }

    if (bills.isEmpty) {
      try {
        final dbBills = await AppDatabase.instance.getSavedBills();
        if (dbBills.isNotEmpty) {
          bills = dbBills;
        }
      } catch (_) {}
    }

    if (bills.isEmpty) {
      bills = HiveStorageService.getSavedBills();
    }

    if (mounted) {
      setState(() {
        _bills = bills;
        _filteredBills = bills;
        _isLoading = false;
      });
    }
  }

  Future<void> _syncWithSupabase() async {
    final connected = await SupabaseSyncService.checkConnection();
    setState(() => _isSupabaseConnected = connected);
    await _loadBills();

    if (mounted) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isSupabaseConnected
              ? 'Successfully synced bill history from Supabase PostgreSQL.'
              : 'Supabase cloud offline (https://qcczosktrxxvikwqcveg.supabase.co). Using local fallback history.'),
        ),
      );
    }
  }
  Future<void> _deleteBillWithUndo(BillCalculation bill, int index) async {
    final deletedBill = bill;
    if (bill.id != null) {
      if (_isSupabaseConnected) {
        await SupabaseSyncService.deleteBill(bill.id!);
      }
      await AppDatabase.instance.deleteBill(bill.id!);
    }
    await HiveStorageService.deleteBillAt(index);
    await _loadBills();

    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Deleted simulation for ${deletedBill.provider}'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () async {
            await AppDatabase.instance.insertBill(deletedBill);
            await HiveStorageService.saveBill(deletedBill);
            if (_isSupabaseConnected) {
              await SupabaseSyncService.saveBill(deletedBill);
            }
            _loadBills();
          },
        ),
      ),
    );
  }

  Future<void> _clearAllWithUndo() async {
    if (_bills.isEmpty) return;
    final previousBills = List<BillCalculation>.from(_bills);
    for (final b in previousBills) {
      if (b.id != null) {
        if (_isSupabaseConnected) {
          await SupabaseSyncService.deleteBill(b.id!);
        }
        await AppDatabase.instance.deleteBill(b.id!);
      }
    }
    await HiveStorageService.clearAllBills();
    await _loadBills();

    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Cleared all saved bill history'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () async {
            for (final b in previousBills) {
              await AppDatabase.instance.insertBill(b);
              await HiveStorageService.saveBill(b);
              if (_isSupabaseConnected) {
                await SupabaseSyncService.saveBill(b);
              }
            }
            _loadBills();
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
            tooltip: 'Sync Supabase',
            onPressed: _syncWithSupabase,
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
                            _clearAllWithUndo();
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
                    Text(
                      _isSupabaseConnected ? 'Supabase Connected' : 'Supabase Offline (Local Fallback)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _isSupabaseConnected ? Colors.green.shade800 : Colors.red.shade800,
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
                      hintText: 'Search by DISCO, units, or bill amount...',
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
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.history_toggle_off_rounded,
                                  size: 64,
                                  color: theme.colorScheme.outline,
                                ),
                                const SizedBox(height: 16),
                                const Text(
                                  'No Saved Simulations Found',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Saved calculations will appear here.',
                                  style: TextStyle(color: theme.textTheme.bodySmall?.color),
                                ),
                              ],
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
                                    '${bill.totalUnits.toStringAsFixed(1)} kWh • ${bill.isProtected ? "Protected" : "Unprotected"}${bill.isThreePhase ? " • 3-Phase" : ""}\n$dateStr',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  isThreeLine: true,
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.picture_as_pdf_rounded, color: Colors.blueAccent),
                                        tooltip: 'Export Audit PDF',
                                        onPressed: () => _exportPdfReport(bill),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete_outline_rounded,
                                            color: Colors.redAccent),
                                        tooltip: 'Delete',
                                        onPressed: () => _deleteBillWithUndo(bill, index),
                                      ),
                                    ],
                                  ),
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            BillBreakdownScreen(calculation: bill),
                                      ),
                                    );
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

