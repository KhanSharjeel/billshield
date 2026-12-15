import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:billshield/models/bill_calculation.dart';
import 'package:billshield/services/bill_history_service.dart';
import 'package:billshield/services/pdf_report_service.dart';
import 'package:billshield/screens/comparison_screen.dart';
import 'package:billshield/widgets/calculation_transparency_widget.dart';

class BillBreakdownScreen extends StatefulWidget {
  final BillCalculation calculation;
  final VoidCallback? onEditInputs;
  final bool alreadySaved;

  const BillBreakdownScreen({
    super.key,
    required this.calculation,
    this.onEditInputs,
    this.alreadySaved = false,
  });

  @override
  State<BillBreakdownScreen> createState() => _BillBreakdownScreenState();
}

class _BillBreakdownScreenState extends State<BillBreakdownScreen> {
  late TextEditingController _noteController;
  late BillCalculation _currentCalculation;
  bool _saving = false;
  bool _retryCloud = false;
  late bool _saved;

  @override
  void initState() {
    super.initState();
    _currentCalculation = widget.calculation;
    _saved = widget.alreadySaved;
    _noteController = TextEditingController(text: _currentCalculation.note ?? '');
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  bool get _isScheduled => _currentCalculation.tariffCategory != null;

  Widget _row(String label, double amount, {bool isBold = false}) {
    final style = TextStyle(
      fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
      fontSize: isBold ? 17 : 14,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label, style: style)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              'Rs. ${amount.toStringAsFixed(2)}',
              style: style,
              textAlign: TextAlign.end,
            ),
          ),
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
        Flexible(
          child: Text(
            '$label (${pct.toStringAsFixed(0)}%)',
            style: const TextStyle(fontSize: 12),
          ),
        ),
      ],
    );
  }

  String _buildSummaryText() {
    final status = _currentCalculation.tariffCategory ?? (_currentCalculation.is6MonthUnprotectedLocked
        ? 'Unprotected (6-Month Rule Lock)'
        : (_currentCalculation.isProtected ? 'Protected' : 'Unprotected'));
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

  Future<void> _saveAndSync() async {
    if (_saving) return;
    setState(() => _saving = true);
    _currentCalculation = BillHistoryService.prepare(
      _currentCalculation.copyWith(note: _noteController.text.trim()),
    );
    final estimate = _currentCalculation;
    final bool synced;
    try {
      synced = await BillHistoryService.save(estimate);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Couldn’t save the estimate. Please try again.')),
      );
      return;
    }

    if (mounted) {
      setState(() {
        _saving = false;
        _saved = true;
        _retryCloud = estimate.ownerId != null && !synced;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(synced
            ? 'Estimate saved on this device and to your account.'
            : _retryCloud
                ? 'Saved on this device. Tap Retry cloud save to sync.'
                : 'Estimate saved on this device.')),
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
        title: Text('Tariff report · ${_currentCalculation.provider}'),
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
    final categoryExplanation = _isScheduled
        ? '${_currentCalculation.tariffCategory} · S.R.O. 279(I)/2026'
        : switch (_currentCalculation) {
      BillCalculation(is6MonthUnprotectedLocked: true) =>
        'This estimate uses unprotected rates based on your selection.',
      BillCalculation(totalUnits: 0) =>
        'Enter your expected usage to see how charges change.',
      BillCalculation(isProtected: true) =>
        'This estimate uses protected rates. Check the category and recent usage history on your bill to confirm.',
      _ => 'This estimate uses unprotected rates based on the units entered.',
    };
    final total = _currentCalculation.totalBill > 0 ? _currentCalculation.totalBill : 1.0;
    final otherCharges = _currentCalculation.fpaCharge +
        _currentCalculation.qtaCharge +
        _currentCalculation.fixedCharges +
        _currentCalculation.meterRent +
        _currentCalculation.tvFee + _currentCalculation.otherCharges;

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
        title: const Text('Bill estimate'),
        actions: [
          IconButton(
            icon: const Icon(Icons.article_outlined),
            tooltip: 'View tariff report',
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
                color: theme.colorScheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Estimated bill',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Semantics(
                        header: true,
                        child: Text(
                          'Rs. ${_currentCalculation.totalBill.toStringAsFixed(2)}',
                          style: theme.textTheme.headlineMedium?.copyWith(
                            color: theme.colorScheme.onPrimaryContainer,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${_currentCalculation.provider} · ${_currentCalculation.totalUnits.toStringAsFixed(1)} units',
                        style: TextStyle(color: theme.colorScheme.onPrimaryContainer),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        categoryExplanation,
                        style: TextStyle(color: theme.colorScheme.onPrimaryContainer),
                      ),
                      if (_currentCalculation.billingDate case final DateTime date)
                        Text('Bill issued ${MaterialLocalizations.of(context).formatMediumDate(date)}'),
                      if (_currentCalculation.estimateDetails case final String details when details.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(details),
                        ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.icon(
                            onPressed: _saving || (_saved && !_retryCloud) ? null : _saveAndSync,
                            icon: Icon(_saved ? Icons.check : Icons.bookmark_add_outlined),
                            label: Text(_saving
                                ? 'Saving…'
                                : _retryCloud ? 'Retry cloud save' : _saved ? 'Saved' : 'Save estimate'),
                          ),
                          if (widget.onEditInputs != null)
                            OutlinedButton(
                              onPressed: widget.onEditInputs,
                              child: const Text('Edit inputs'),
                            ),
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
                      Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Text(
                            'Itemized charges',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Chip(
                            label: Text(
                              _currentCalculation.tariffCategory ?? (_currentCalculation.isProtected
                                  ? 'Protected rates'
                                  : 'Unprotected rates'),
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
                          _isScheduled ? 'Minimum monthly charge adjustment' : 'Meter rent',
                          _currentCalculation.meterRent,
                        ),
                      if (_currentCalculation.tvFee > 0)
                        _row('PTV Fee', _currentCalculation.tvFee),
                      if (_currentCalculation.electricityDuty > 0)
                        _row('Electricity Duty', _currentCalculation.electricityDuty),
                      _row('GST', _currentCalculation.gstAndDuties),
                      if (_currentCalculation.otherCharges != 0)
                        _row('Other charges and credits', _currentCalculation.otherCharges),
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
                          Flexible(
                            child: Text('Bill notes', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _noteController,
                        readOnly: _saving || (widget.alreadySaved &&
                            !(_currentCalculation.id?.startsWith('estimate-') ?? false)),
                        maxLines: 3,
                        decoration: const InputDecoration(
                          hintText: 'Add payment notes, meter reading reminders, or receipt references...',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (_saved && (_currentCalculation.id?.startsWith('estimate-') ?? false)) Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0F766E)),
                          icon: const Icon(Icons.check, size: 16),
                          label: const Text('Update note'),
                          onPressed: _saving ? null : _saveAndSync,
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
                icon: const Icon(Icons.article_outlined),
                label: const Text('View tariff report'),
                onPressed: () => _exportPdfReport(context),
              ),
              const SizedBox(height: 12),
              if (!_isScheduled) OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                icon: const Icon(Icons.compare_arrows_rounded),
                label: const Text('Compare scenarios'),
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
              if (!_isScheduled) OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                icon: const Icon(Icons.rule_rounded, color: Colors.teal),
                label: const Text('How we calculated this'),
                onPressed: () => CalculationTransparencyWidget.show(
                  context: context,
                  calculation: _currentCalculation,
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                icon: const Icon(Icons.copy),
                label: const Text('Copy summary'),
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
            ],
          ),
        ),
      ),
    );
  }
}
