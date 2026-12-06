import 'package:flutter/material.dart';
import 'package:billshield/models/appliance_item.dart';
import 'package:billshield/models/bill_calculation.dart';
import 'package:billshield/models/electricity_provider.dart';
import 'package:billshield/services/nepra_tariff_service.dart';
import 'package:billshield/widgets/provider_selection_sheet.dart';
import 'package:billshield/screens/bill_breakdown_screen.dart';

class NepraCalculatorScreen extends StatefulWidget {
  const NepraCalculatorScreen({super.key});

  @override
  State<NepraCalculatorScreen> createState() => _NepraCalculatorScreenState();
}

class _NepraCalculatorScreenState extends State<NepraCalculatorScreen> {
  int _currentStep = 0;

  String _providerCode = 'IESCO';
  bool _isThreePhase = false;
  final TextEditingController _unitsController = TextEditingController(text: '180');
  bool _is6MonthLocked = false;

  final TextEditingController _peakUnitsController = TextEditingController(text: '0');
  final TextEditingController _fpaController = TextEditingController(text: '2.50');
  final TextEditingController _qtaController = TextEditingController(text: '1.75');
  final TextEditingController _fixedController = TextEditingController(text: '0.00');
  bool _includeMeterRent = true;
  bool _includeTvFee = false;

  BillCalculation? _resultCalculation;

  @override
  void dispose() {
    _unitsController.dispose();
    _peakUnitsController.dispose();
    _fpaController.dispose();
    _qtaController.dispose();
    _fixedController.dispose();
    super.dispose();
  }

  void _calculate() {
    final totalUnits = double.tryParse(_unitsController.text.trim()) ?? 0.0;
    final peakUnits = double.tryParse(_peakUnitsController.text.trim()) ?? 0.0;
    final offPeakUnits = (totalUnits - peakUnits).clamp(0.0, totalUnits);
    final fpaRate = double.tryParse(_fpaController.text.trim()) ?? 2.50;
    final qtaRate = double.tryParse(_qtaController.text.trim()) ?? 1.75;
    final fixedCharges = double.tryParse(_fixedController.text.trim()) ?? 0.0;

    // Build synthetic appliance list matching the user input units for NepraTariffService
    final mockAppliances = <ApplianceItem>[];
    if (offPeakUnits > 0) {
      mockAppliances.add(
        ApplianceItem(
          name: 'Off-Peak Energy',
          watts: (offPeakUnits * 1000) / 30,
          quantity: 1,
          dailyHours: 1,
          isPeakHours: false,
        ),
      );
    }
    if (peakUnits > 0) {
      mockAppliances.add(
        ApplianceItem(
          name: 'Peak Energy',
          watts: (peakUnits * 1000) / 30,
          quantity: 1,
          dailyHours: 1,
          isPeakHours: true,
        ),
      );
    }

    final calc = NepraTariffService.calculateBill(
      provider: _providerCode,
      appliances: mockAppliances,
      fpaRatePerUnit: fpaRate,
      qtaRatePerUnit: qtaRate,
      fixedChargesRate: fixedCharges,
      includeMeterRent: _includeMeterRent,
      includeTvFee: _includeTvFee,
      isThreePhase: _isThreePhase,
      is6MonthUnprotectedLocked: _is6MonthLocked,
    );

    setState(() {
      _resultCalculation = calc;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = ElectricityProvider.findByCode(_providerCode);

    return Scaffold(
      appBar: AppBar(
        title: const Text('NEPRA Bill Calculator'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Stepper(
            type: StepperType.vertical,
            currentStep: _currentStep,
            onStepTapped: (step) => setState(() => _currentStep = step),
            onStepContinue: () {
              if (_currentStep < 3) {
                setState(() => _currentStep += 1);
              } else {
                _calculate();
                if (_resultCalculation != null) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => BillBreakdownScreen(calculation: _resultCalculation!),
                    ),
                  );
                }
              }
            },
            onStepCancel: () {
              if (_currentStep > 0) {
                setState(() => _currentStep -= 1);
              }
            },
            controlsBuilder: (context, details) {
              final isLastStep = _currentStep == 3;
              return Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: details.onStepContinue,
                        icon: Icon(isLastStep ? Icons.calculate : Icons.arrow_forward),
                        label: Text(isLastStep ? 'Calculate Total Bill' : 'Next Step'),
                      ),
                    ),
                    if (_currentStep > 0) ...[
                      const SizedBox(width: 10),
                      OutlinedButton(
                        onPressed: details.onStepCancel,
                        child: const Text('Back'),
                      ),
                    ],
                  ],
                ),
              );
            },
            steps: [
              // Step 1: Connection & DISCO
              Step(
                title: const Text('1. Electricity DISCO & Connection'),
                subtitle: Text('${provider.code} • ${provider.fullName}'),
                isActive: _currentStep >= 0,
                content: Column(
                  children: [
                    Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.12),
                          child: Text(
                            provider.code.substring(0, 1),
                            style: TextStyle(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        title: Text('${provider.code} — ${provider.fullName}'),
                        subtitle: Text(provider.coverageArea),
                        trailing: const Icon(Icons.arrow_drop_down),
                        onTap: () {
                          ProviderSelectionSheet.show(
                            context: context,
                            selectedProviderCode: _providerCode,
                            onProviderSelected: (p) {
                              setState(() => _providerCode = p.code);
                            },
                          );
                        },
                      ),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Three-Phase Connection'),
                      subtitle: const Text('Applies Rs. 100 meter rent and heavy load rules'),
                      value: _isThreePhase,
                      onChanged: (val) => setState(() => _isThreePhase = val),
                    ),
                  ],
                ),
              ),

              // Step 2: Consumption
              Step(
                title: const Text('2. Electricity Consumption (kWh)'),
                subtitle: Text('${_unitsController.text} units/month'),
                isActive: _currentStep >= 1,
                content: Column(
                  children: [
                    TextField(
                      controller: _unitsController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Monthly Consumed Units (kWh)',
                        hintText: 'e.g. 180',
                        prefixIcon: Icon(Icons.speed_rounded),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('6-Month Unprotected Rule Lock'),
                      subtitle: const Text('Exceeding 200u in any past 6 months forces Unprotected status'),
                      value: _is6MonthLocked,
                      onChanged: (val) => setState(() => _is6MonthLocked = val),
                    ),
                  ],
                ),
              ),

              // Step 3: TOU Peak Hours
              Step(
                title: const Text('3. Time-Of-Use Peak Units'),
                subtitle: Text('${_peakUnitsController.text} peak kWh'),
                isActive: _currentStep >= 2,
                content: Column(
                  children: [
                    TextField(
                      controller: _peakUnitsController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Peak Hours Consumed Units (6 PM – 10 PM)',
                        hintText: '0',
                        prefixIcon: Icon(Icons.flash_on_rounded),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Peak hours are billed at Rs. 48.00/kWh as per NEPRA TOU regulations.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),

              // Step 4: Surcharges & Fees
              Step(
                title: const Text('4. FPA, QTA & Surcharges'),
                subtitle: Text('FPA: Rs. ${_fpaController.text} • QTA: Rs. ${_qtaController.text}'),
                isActive: _currentStep >= 3,
                content: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _fpaController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(labelText: 'FPA (Rs./u)'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _qtaController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(labelText: 'QTA (Rs./u)'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Meter Rent'),
                            value: _includeMeterRent,
                            onChanged: (v) => setState(() => _includeMeterRent = v ?? true),
                          ),
                        ),
                        Expanded(
                          child: CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('PTV Fee (Rs. 35)'),
                            value: _includeTvFee,
                            onChanged: (v) => setState(() => _includeTvFee = v ?? false),
                          ),
                        ),
                      ],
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
