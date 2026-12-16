import 'package:flutter/material.dart';
import 'package:billshield/models/electricity_provider.dart';
import 'package:billshield/screens/bill_breakdown_screen.dart';
import 'package:billshield/services/residential_tariff_service.dart';
import 'package:billshield/services/workspace_state.dart';
import 'package:billshield/widgets/provider_selection_sheet.dart';

class NepraCalculatorScreen extends StatefulWidget {
  const NepraCalculatorScreen(
      {super.key, this.applianceUnits, this.appliancePeakUnits});
  final double? applianceUnits;
  final double? appliancePeakUnits;

  @override
  State<NepraCalculatorScreen> createState() => _NepraCalculatorScreenState();
}

class _NepraCalculatorScreenState extends State<NepraCalculatorScreen> {
  final _workspace = WorkspaceState.instance;
  final _form = GlobalKey<FormState>();
  final _adjustments = ExpansibleController();
  final _units = TextEditingController();
  final _load = TextEditingController();
  final _peak = TextEditingController();
  final _demand = TextEditingController();
  final _fuel = TextEditingController();
  final _quarterly = TextEditingController();
  final _gst = TextEditingController();
  final _other = TextEditingController();
  DateTime? _billDate;
  ResidentialTariff? _category;
  String? _provider;
  bool? _threePhase;
  bool _submitted = false;
  bool _showApplianceBillDetails = false;

  bool get _usesPeak => _category == ResidentialTariff.timeOfUse;

  @override
  void initState() {
    super.initState();
    final now = DateUtils.dateOnly(DateTime.now());
    if (!now.isBefore(ResidentialTariffService.firstBillingDate) &&
        !now.isAfter(ResidentialTariffService.lastBillingDate)) {
      _billDate = now;
    }
    final units = widget.applianceUnits;
    if (units != null) {
      _units.text = units.toStringAsFixed(2);
      _peak.text = (widget.appliancePeakUnits ?? 0).toStringAsFixed(2);
    }
  }

  @override
  void dispose() {
    _adjustments.dispose();
    for (final field in [
      _units,
      _load,
      _peak,
      _demand,
      _fuel,
      _quarterly,
      _gst,
      _other
    ]) {
      field.dispose();
    }
    super.dispose();
  }

  double? _number(TextEditingController field) =>
      double.tryParse(field.text.trim());

  String? _validateNumber(String? value,
      {bool required = false, bool signed = false}) {
    final input = value?.trim() ?? '';
    if (input.isEmpty) {
      return required ? 'Enter the value from your bill.' : null;
    }
    final number = double.tryParse(input);
    if (number == null || !number.isFinite) return 'Enter a valid number.';
    if (!signed && number < 0) return 'Enter zero or a positive number.';
    return null;
  }

  Future<void> _chooseDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _billDate ?? ResidentialTariffService.lastBillingDate,
      firstDate: ResidentialTariffService.firstBillingDate,
      lastDate: ResidentialTariffService.lastBillingDate,
      helpText: 'Choose the bill issue date',
    );
    if (date != null && mounted) setState(() => _billDate = date);
  }

  String? _validateUnits(String? value) {
    final error = _validateNumber(value, required: true);
    if (error != null) return error;
    final units = double.parse(value!.trim());
    if (_category == ResidentialTariff.lifeline && units > 100) {
      return 'Lifeline covers up to 100 units.';
    }
    if (_category == ResidentialTariff.protected && units > 200) {
      return 'Protected covers up to 200 units.';
    }
    return null;
  }

  String? _validateLoad(String? value) {
    final error = _validateNumber(value, required: true);
    if (error != null) return error;
    final load = double.parse(value!.trim());
    if (load == 0) return 'Enter a load greater than zero.';
    if (_category == null) return null;
    if (_usesPeak && load < 5) return 'Time of use requires 5 kW or more.';
    if (!_usesPeak && load >= 5) {
      return 'Check “Sanctioned Load” on your bill. For 5 kW or more, check whether it lists Peak and Off-Peak units.';
    }
    return null;
  }

  void _estimate() {
    setState(() => _submitted = true);
    final valid = _form.currentState!.validate();
    if (!valid || _billDate == null) {
      if ([_fuel, _quarterly, _other].any(
            (field) => _validateNumber(field.text, signed: true) != null,
          ) ||
          _validateNumber(_gst.text) != null) {
        _adjustments.expand();
      }
      return;
    }

    final BillBreakdownScreen result;
    try {
      final calculation = ResidentialTariffService.calculate(
        provider: _provider ?? _workspace.provider,
        billDate: _billDate!,
        category: _category!,
        units: _number(_units)!,
        sanctionedLoad: _number(_load)!,
        peakUnits: _usesPeak ? _number(_peak)! : 0,
        maximumDemand: _usesPeak ? _number(_demand) : null,
        threePhase: _threePhase ?? _workspace.isThreePhase,
        fuelAdjustment: _number(_fuel) ?? 0,
        quarterlyAdjustment: _number(_quarterly),
        salesTax: _number(_gst),
        otherCharges: _number(_other) ?? 0,
      );
      final omitted = <String>[
        if (_number(_fuel) == null) 'fuel adjustment',
        if (_number(_quarterly) == null &&
            ResidentialTariffService.quarterlyRate(_billDate!, _category!) ==
                null)
          'quarterly adjustment',
        if (_number(_other) == null) 'other bill-specific charges',
      ];
      result = BillBreakdownScreen(
        calculation: calculation.copyWith(
            estimateDetails: [
          if (_number(_gst) == null) 'GST estimated at 18%.',
          if (omitted.isNotEmpty)
            'Add ${omitted.join(', ')} under Refine estimate if shown on your bill.',
        ].join(' ')),
        onEditInputs: () => Navigator.of(context).pop(),
      );
    } on ArgumentError {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Check the units, load and charges on your bill.')),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => result));
  }

  Widget _numberField(
    TextEditingController controller,
    String label, {
    String? hint,
    String? help,
    bool required = false,
    bool signed = false,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          helperText: help,
          helperMaxLines: 3,
          errorMaxLines: 4,
        ),
        keyboardType:
            TextInputType.numberWithOptions(decimal: true, signed: signed),
        textInputAction: TextInputAction.next,
        validator: validator ??
            (value) =>
                _validateNumber(value, required: required, signed: signed),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final applianceUnits = widget.applianceUnits;
    if (applianceUnits != null && !_showApplianceBillDetails) {
      final displayUnits = applianceUnits.toStringAsFixed(
        applianceUnits == applianceUnits.truncateToDouble() ? 0 : 1,
      );
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text('Your monthly electricity use',
                      style: theme.textTheme.headlineSmall),
                ),
                const SizedBox(height: 16),
                Card(
                  color: theme.colorScheme.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$displayUnits units',
                          style: theme.textTheme.headlineMedium?.copyWith(
                            color: theme.colorScheme.onPrimaryContainer,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Estimated from your appliances and how long you run them.',
                          style: TextStyle(
                              color: theme.colorScheme.onPrimaryContainer),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Have a recent electricity bill? Add the details printed on it to estimate the cost in rupees.',
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () =>
                      setState(() => _showApplianceBillDetails = true),
                  child: const Text('Add details from my bill'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final date = _billDate;
    final dateLabel = date == null
        ? 'Choose issue date'
        : MaterialLocalizations.of(context).formatMediumDate(date);
    final quarterRate = date == null || _category == null
        ? null
        : ResidentialTariffService.quarterlyRate(date, _category!);

    return ListenableBuilder(
      listenable: _workspace,
      builder: (context, _) {
        final provider =
            ElectricityProvider.findByCode(_provider ?? _workspace.provider);
        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Form(
              key: _form,
              autovalidateMode: _submitted
                  ? AutovalidateMode.onUserInteraction
                  : AutovalidateMode.disabled,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                        header: true,
                        child: Text('Estimate your bill',
                            style: theme.textTheme.headlineSmall)),
                    const SizedBox(height: 8),
                    Text(applianceUnits == null
                        ? 'Have your electricity bill handy. It shows your units, tariff and sanctioned load.'
                        : 'Your units are filled in from your appliances. Copy the remaining details from a recent bill.'),
                    if (applianceUnits != null)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: () =>
                              setState(() => _showApplianceBillDetails = false),
                          child: const Text('Back to monthly usage'),
                        ),
                      ),
                    const ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      title: Text('Where do I find these on my bill?'),
                      childrenPadding: EdgeInsets.only(bottom: 12),
                      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                            'Tariff category is the billing group shown on your bill, such as Protected or Unprotected. If your bill gives separate Peak and Off-Peak readings, look for Time of Use.'),
                        SizedBox(height: 10),
                        Text(
                            'Sanctioned Load is the power capacity assigned to your connection. Look for “Sanctioned Load” near your account or meter details. Copy the value in kW, for example 2.00 kW. Your monthly Units Consumed is a separate number.'),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Card(
                      child: Column(
                        children: [
                          ListTile(
                            leading: const Icon(Icons.location_city_outlined),
                            title: const Text('Electricity provider'),
                            subtitle: Text(provider.code),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => ProviderSelectionSheet.show(
                              context: context,
                              selectedProviderCode: provider.code,
                              onProviderSelected: (value) =>
                                  setState(() => _provider = value.code),
                            ),
                          ),
                          const Divider(height: 1),
                          ListTile(
                            leading: const Icon(Icons.calendar_today_outlined),
                            title: const Text('Bill issue date'),
                            subtitle: Text(dateLabel),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: _chooseDate,
                          ),
                        ],
                      ),
                    ),
                    if (_submitted && date == null)
                      Text('Choose a date from 12 Feb to 31 Dec 2026.',
                          style: TextStyle(color: theme.colorScheme.error)),
                    const SizedBox(height: 14),
                    _numberField(_units, 'Total units (kWh)',
                        hint: 'Look for Units Consumed',
                        validator: _validateUnits),
                    DropdownButtonFormField<ResidentialTariff>(
                      initialValue: _category,
                      isExpanded: true,
                      decoration: const InputDecoration(
                          labelText: 'Tariff category on your bill'),
                      items: [
                        for (final category in ResidentialTariff.values)
                          DropdownMenuItem(
                              value: category, child: Text(category.label)),
                      ],
                      onChanged: (value) => setState(() => _category = value),
                      validator: (value) => value == null
                          ? 'Choose the category shown on your bill.'
                          : null,
                    ),
                    const SizedBox(height: 14),
                    _numberField(_load, 'Sanctioned load (kW)',
                        hint: 'Example: 2.00',
                        help: 'Copy “Sanctioned Load” from your bill.',
                        validator: _validateLoad),
                    if (_usesPeak) ...[
                      _numberField(_peak, 'Peak units (kWh)',
                          validator: (value) {
                        final error = _validateNumber(value, required: true);
                        if (error != null) return error;
                        final total = _number(_units);
                        return total != null &&
                                double.parse(value!.trim()) > total
                            ? 'Peak units must be within your total units.'
                            : null;
                      }),
                      _numberField(_demand, 'Maximum demand (MDI, kW)',
                          required: date?.month != 2),
                    ],
                    if (_category == ResidentialTariff.lifeline)
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Three-phase meter'),
                        value: _threePhase ?? _workspace.isThreePhase,
                        onChanged: (value) =>
                            setState(() => _threePhase = value),
                      ),
                    FilledButton.icon(
                      onPressed: _workspace.isLoading ? null : _estimate,
                      icon: const Icon(Icons.calculate_outlined),
                      label: const Text('See my estimate'),
                      style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(52)),
                    ),
                    const SizedBox(height: 10),
                    Text(
                        'Residential schedule for bills issued 12 Feb to 31 Dec 2026.',
                        style: theme.textTheme.bodySmall),
                    ExpansionTile(
                      controller: _adjustments,
                      maintainState: true,
                      tilePadding: EdgeInsets.zero,
                      leading: const Icon(Icons.tune_rounded),
                      title: const Text('Refine estimate'),
                      subtitle: const Text(
                          'Copy adjustments and taxes from your bill'),
                      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _numberField(_fuel, 'Fuel adjustment (Rs.)',
                            signed: true),
                        _numberField(
                          _quarterly,
                          'Quarterly adjustment (Rs.)',
                          hint: quarterRate == null
                              ? null
                              : 'Automatic rate Rs. ${quarterRate.toStringAsFixed(4)} per unit',
                          signed: true,
                        ),
                        _numberField(_gst, 'GST on your bill (Rs.)',
                            hint: 'Defaults to an 18% estimate'),
                        _numberField(_other, 'Other charges or credits (Rs.)',
                            hint: 'Enter the net amount', signed: true),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
