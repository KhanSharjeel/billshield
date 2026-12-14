import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:billshield/models/bill_calculation.dart';
import 'package:billshield/database/app_database.dart';
import 'package:billshield/services/hive_storage_service.dart';
import 'package:billshield/services/supabase_sync_service.dart';
import 'package:billshield/services/pdf_report_service.dart';
import 'package:billshield/screens/comparison_screen.dart';
import 'package:billshield/widgets/calculation_transparency_widget.dart';

class BillBreakdownScreen extends StatefulWidget {
  final BillCalculation calculation;

  const BillBreakdownScreen({super.key, required this.calculation});

  @override
  State<BillBreakdownScreen> createState() => _BillBreakdownScreenState();
}

class _BillBreakdownScreenState extends State<BillBreakdownScreen> {
  late TextEditingController _noteController;
  late BillCalculation _currentCalculation;

  @override
  void initState() {
    super.initState();
    _currentCalculation = widget.calculation;
    _noteController = TextEditingController(text: _currentCalculation.note ?? '');
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _saveNote() async {
    HapticFeedback.mediumImpact();
    final updated = _currentCalculation.copyWith(note: _noteController.text.trim());
    setState(() => _currentCalculation = updated);

    await AppDatabase.instance.insertBill(updated);
    await HiveStorageService.saveBill(updated);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bill note saved successfully!')),
      );
    }
  }

  Widget _row(String label, double amount, {bool isBold = false}) {
    final style = TextStyle(
      fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
      fontSize: isBold ? 17 : 14,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(label, style: style)),
          Text('Rs. ${amount.toStringAsFixed(2)}', style: style),
        ],
      ),
    );
  }

  Widget _legendItem(Color color, String label, double pct) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          '$label (${pct.toStringAsFixed(0)}%)',
          style: const TextStyle(fontSize: 12),
        ),
      ],
    );
  }

  String _buildSummaryText() {
    final status = _currentCalculation.is6MonthUnprotectedLocked
        ? 'Unprotected (6-Month Rule Lock)'
        : (_currentCalculation.isProtected ? 'Protected (<=200 kWh)' : 'Unprotected (>200 kWh)');
    final buffer = StringBuffer()
      ..writeln('BillShield — ${_currentCalculation.provider} Estimate')
      ..writeln('Status: $status')
      ..writeln('Meter: ${_currentCalculation.isThreePhase ? "Three-Phase" : "Single-Phase"}')
      ..writeln(
        'Units: ${_currentCalculation.totalUnits.toStringAsFixed(1)} kWh '
        '(Off-Peak: ${_currentCalculation.offPeakUnits.toStringAsFixed(1)}, '
        'Peak: ${_currentCalculation.peakUnits.toStringAsFixed(1)})',
      )
      ..writeln('Base Energy: Rs. ${_currentCalculation.baseEnergyCharge.toStringAsFixed(2)}')
      ..writeln('FPA: Rs. ${_currentCalculation.fpaCharge.toStringAsFixed(2)}')
      ..writeln('QTA: Rs. ${_currentCalculation.qtaCharge.toStringAsFixed(2)}');

    if (_currentCalculation.fixedCharges > 0) {
      buffer.writeln('Fixed Charges: Rs. ${_currentCalculation.fixedCharges.toStringAsFixed(2)}');
    }
    if (_currentCalculation.meterRent > 0) {
      buffer.writeln('Meter Rent: Rs. ${_currentCalculation.meterRent.toStringAsFixed(2)}');
    }
    if (_currentCalculation.tvFee > 0) {
      buffer.writeln('TV Fee: Rs. ${_currentCalculation.tvFee.toStringAsFixed(2)}');
    }

    if (_currentCalculation.note != null && _currentCalculation.note!.isNotEmpty) {
      buffer.writeln('Notes: ${_currentCalculation.note}');
    }

    buffer
      ..writeln('GST & Duties: Rs. ${_currentCalculation.gstAndDuties.toStringAsFixed(2)}')
      ..writeln('Total Payable: Rs. ${_currentCalculation.totalBill.toStringAsFixed(2)}');

    return buffer.toString().trimRight();
  }

  Future<void> _saveAndSync(BuildContext context) async {
    await AppDatabase.instance.insertBill(_currentCalculation);
    await HiveStorageService.saveBill(_currentCalculation);
    final synced = await SupabaseSyncService.saveBill(_currentCalculation);

    if (context.mounted) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                synced ? Icons.cloud_done : Icons.cloud_off,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  synced
                      ? 'Saved locally & synced to Supabase PostgreSQL'
                      : 'Saved locally offline (Supabase cloud offline)',
                ),
              ),
            ],
          ),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  void _exportPdfReport(BuildContext context) {
    final reportText = PdfReportService.generateAuditReportText(
      calculation: _currentCalculation,
      appliances: [],
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Energy Audit & Tariff Report — ${_currentCalculation.provider}'),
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
    final total = _currentCalculation.totalBill > 0 ? _currentCalculation.totalBill : 1.0;
    final otherCharges = _currentCalculation.fpaCharge +
        _currentCalculation.qtaCharge +
        _currentCalculation.fixedCharges +
        _currentCalculation.meterRent +
        _currentCalculation.tvFee;

    final energyFlex =
        ((_currentCalculation.baseEnergyCharge / total) * 1000).round().clamp(0, 1000);
    final otherFlex =
        ((otherCharges / total) * 1000).round().clamp(0, 1000);
    final taxFlex =
        ((_currentCalculation.gstAndDuties / total) * 1000).round().clamp(0, 1000);

    final energyPct =
        _currentCalculation.totalBill > 0 ? (_currentCalculation.baseEnergyCharge / total) * 100 : 0.0;
    final otherPct =
        _currentCalculation.totalBill > 0 ? (otherCharges / total) * 100 : 0.0;
    final taxPct =
        _currentCalculation.totalBill > 0 ? (_currentCalculation.gstAndDuties / total) * 100 : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Itemized Bill Breakdown'),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_rounded),
            tooltip: 'Export Audit PDF',
            onPressed: () => _exportPdfReport(context),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Cost Distribution',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: SizedBox(
                          height: 14,
                          child: Row(
                            children: [
                              if (energyFlex > 0)
                                Expanded(
                                  flex: energyFlex,
                                  child: Container(color: Colors.blue),
                                ),
                              if (otherFlex > 0)
                                Expanded(
                                  flex: otherFlex,
                                  child: Container(color: Colors.amber.shade700),
                                ),
                              if (taxFlex > 0)
                                Expanded(
                                  flex: taxFlex,
                                  child: Container(color: Colors.teal),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 16,
                        runSpacing: 4,
                        alignment: WrapAlignment.center,
                        children: [
                          _legendItem(Colors.blue, 'Base Energy', energyPct),
                          _legendItem(Colors.amber.shade700, 'Adjustments & Rent', otherPct),
                          _legendItem(Colors.teal, 'GST & Duties', taxPct),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'DISCO: ${_currentCalculation.provider}',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Chip(
                            label: Text(
                              _currentCalculation.is6MonthUnprotectedLocked
                                  ? 'Unprotected (6M Lock)'
                                  : (_currentCalculation.isProtected ? 'Protected' : 'Unprotected'),
                              style: TextStyle(
                                color: _currentCalculation.isProtected
                                    ? Colors.green.shade900
                                    : Colors.red.shade900,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                            backgroundColor: _currentCalculation.isProtected
                                ? Colors.green.shade100
                                : Colors.red.shade100,
                            visualDensity: VisualDensity.compact,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Meter: ${_currentCalculation.isThreePhase ? "Three-Phase (3P)" : "Single-Phase (1P)"} • Units: ${_currentCalculation.totalUnits.toStringAsFixed(1)} kWh '
                        '(Off-Peak: ${_currentCalculation.offPeakUnits.toStringAsFixed(1)}, Peak: ${_currentCalculation.peakUnits.toStringAsFixed(1)})',
                        style: const TextStyle(fontSize: 13),
                      ),
                      const Divider(height: 20),
                      _row('Base Energy Charge', _currentCalculation.baseEnergyCharge),
                      _row('Fuel Price Adjustment (FPA)', _currentCalculation.fpaCharge),
                      _row('Quarterly Tariff Adj. (QTA)', _currentCalculation.qtaCharge),
                      if (_currentCalculation.fixedCharges > 0)
                        _row('Fixed Charges', _currentCalculation.fixedCharges),
                      if (_currentCalculation.meterRent > 0)
                        _row(
                          _currentCalculation.isThreePhase ? 'Meter Rent (3-Phase)' : 'Meter Rent (1-Phase)',
                          _currentCalculation.meterRent,
                        ),
                      if (_currentCalculation.tvFee > 0)
                        _row('PTV Fee', _currentCalculation.tvFee),
                      if (_currentCalculation.electricityDuty > 0)
                        _row('Electricity Duty', _currentCalculation.electricityDuty),
                      _row('GST & Duties (18%)', _currentCalculation.gstAndDuties),
                      const Divider(height: 20),
                      _row(
                        'Estimated Total Bill',
                        _currentCalculation.totalBill,
                        isBold: true,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Bill Notes & Memos Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.edit_note_rounded, color: Colors.teal),
                          SizedBox(width: 8),
                          Text('Bill Notes & Memos', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _noteController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          hintText: 'Add payment notes, meter reading reminders, or receipt references...',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0F766E)),
                          icon: const Icon(Icons.check, size: 16),
                          label: const Text('Save Note'),
                          onPressed: _saveNote,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF0F766E),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                icon: const Icon(Icons.picture_as_pdf_rounded),
                label: const Text('Export Energy Audit PDF Report', style: TextStyle(fontWeight: FontWeight.bold)),
                onPressed: () => _exportPdfReport(context),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                icon: const Icon(Icons.compare_arrows_rounded),
                label: const Text('Compare Scenarios (What-If)', style: TextStyle(fontWeight: FontWeight.bold)),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ComparisonScreen(currentBill: _currentCalculation),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                icon: const Icon(Icons.rule_rounded, color: Colors.teal),
                label: const Text('Calculation Transparency Mode', style: TextStyle(fontWeight: FontWeight.bold)),
                onPressed: () => CalculationTransparencyWidget.show(
                  context: context,
                  calculation: _currentCalculation,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.copy),
                      label: const Text('Copy Summary'),
                      onPressed: () async {
                        await Clipboard.setData(
                          ClipboardData(text: _buildSummaryText()),
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Bill summary copied to clipboard.'),
                            ),
                          );
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      icon: const Icon(Icons.cloud_sync),
                      label: const Text('Save & Sync'),
                      onPressed: () => _saveAndSync(context),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
