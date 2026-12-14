import 'package:flutter/material.dart';
import 'package:billshield/models/bill_calculation.dart';
import 'package:billshield/database/app_database.dart';
import 'package:billshield/services/hive_storage_service.dart';
import 'package:billshield/services/supabase_sync_service.dart';
import 'package:billshield/services/supabase_service.dart';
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
    try {
      final dbBills = await AppDatabase.instance.getSavedBills();
      if (dbBills.isNotEmpty) {
        setState(() {
          _bills = dbBills;
          _filteredBills = dbBills;
          _isLoading = false;
        });
        return;
      }
    } catch (_) {}

    // Fallback to Hive if DB empty
    final hiveBills = HiveStorageService.getSavedBills();
    setState(() {
      _bills = hiveBills;
      _filteredBills = hiveBills;
      _isLoading = false;
    });
  }

  Future<void> _syncWithMysql() async {
    final connected = await SupabaseSyncService.checkConnection();
    setState(() => _isSupabaseConnected = connected);

    if (!connected) {
      if (mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Supabase cloud offline (https://qcczosktrxxvikwqcveg.supabase.co). Using local history.'),
          ),
        );
      }
      return;
    }

    final remoteBills = await SupabaseSyncService.fetchBills();
    if (remoteBills.isNotEmpty) {
      setState(() {
        final Map<String, BillCalculation> map = {};
        for (final b in _bills) {
          map['${b.provider}_${b.totalBill.round()}_${b.totalUnits.round()}'] = b;
        }
        for (final b in remoteBills) {
          map['${b.provider}_${b.totalBill.round()}_${b.totalUnits.round()}'] = b;
        }
        _bills = map.values.toList();
        _filteredBills = _bills;
      });
    }

    if (mounted) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Synced ${remoteBills.length} bills from Supabase PostgreSQL.'),
        ),
      );
    }
  }

  Future<void> _deleteBillWithUndo(BillCalculation bill, int index) async {
    final deletedBill = bill;
    if (bill.id != null) {
      await AppDatabase.instance.deleteBill(bill.id!);
      await SupabaseSyncService.saveBill(bill); // sync delete/save state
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
            await SupabaseSyncService.saveBill(deletedBill);
            _loadBills();
          },
        ),
      ),
    );
  }

  Future<void> _clearAllWithUndo() async {
    if (_bills.isEmpty) return;
    final previousBills = List<BillCalculation>.from(_bills);
    await AppDatabase.instance.clearAllBills();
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
            }
            _loadBills();
          },
        ),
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
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: ActionChip(
              visualDensity: VisualDensity.compact,
              avatar: Icon(
                _isSupabaseConnected ? Icons.cloud_done : Icons.cloud_off,
                size: 14,
                color: _isSupabaseConnected ? Colors.green.shade900 : Colors.red.shade900,
              ),
              label: Text(
                _isSupabaseConnected ? 'MySQL Online' : 'MySQL Offline',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: _isSupabaseConnected ? Colors.green.shade900 : Colors.red.shade900,
                ),
              ),
              backgroundColor: _isSupabaseConnected ? Colors.green.shade100 : Colors.red.shade100,
              onPressed: _syncWithMysql,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.sync_rounded),
            tooltip: 'Sync MySQL',
            onPressed: _syncWithMysql,
          ),
          if (_bills.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_rounded),
              tooltip: 'Clear History',
              onPressed: () {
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
              },
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Column(
            children: [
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
                                  trailing: IconButton(
                                    icon: const Icon(Icons.delete_outline_rounded,
                                        color: Colors.redAccent),
                                    onPressed: () => _deleteBillWithUndo(bill, index),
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
