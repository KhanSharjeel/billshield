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

  void _nextStep() {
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
  }

  void _prevStep() {
    if (_currentStep > 0) {
      setState(() => _currentStep -= 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = ElectricityProvider.findByCode(_providerCode);
    final isLastStep = _currentStep == 3;

    return Scaffold(
      appBar: AppBar(
        title: const Text('NEPRA Bill Calculator'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
            children: [
              // Step Indicator header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: List.generate(4, (i) {
                  const titles = ['DISCO', 'Consumption', 'Peak TOU', 'Surcharges'];
                  final active = i == _currentStep;
                  final passed = i < _currentStep;
                  return InkWell(
                    onTap: () => setState(() => _currentStep = i),
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 14,
                          backgroundColor: active
                              ? theme.colorScheme.primary
                              : (passed ? Colors.green : Colors.grey.shade300),
                          child: Text(
                            '',
                            style: TextStyle(
                              color: active || passed ? Colors.white : Colors.black87,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          titles[i],
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: active ? FontWeight.bold : FontWeight.normal,
                            color: active ? theme.colorScheme.primary : theme.textTheme.bodySmall?.color,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ),
              const Divider(height: 24),

              // Active Step Card Content
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        _getStepTitle(_currentStep),
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 16),
                      _buildStepBody(provider, theme),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          if (_currentStep > 0) ...[
                            OutlinedButton(
                              onPressed: _prevStep,
                              child: const Text('Back'),
                            ),
                            const SizedBox(width: 12),
                          ],
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: _nextStep,
                              icon: Icon(isLastStep ? Icons.calculate : Icons.arrow_forward),
                              label: Text(isLastStep ? 'Calculate Total Bill' : 'Next Step'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getStepTitle(int step) {
    switch (step) {
      case 0:
        return '1. Electricity DISCO & Connection';
      case 1:
        return '2. Electricity Consumption (kWh)';
      case 2:
        return '3. Time-Of-Use Peak Units';
      case 3:
      default:
        return '4. FPA, QTA & Surcharges';
    }
  }

  Widget _buildStepBody(ElectricityProvider provider, ThemeData theme) {
    switch (_currentStep) {
      case 0:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                ProviderSelectionSheet.show(
                  context: context,
                  selectedProviderCode: _providerCode,
                  onProviderSelected: (p) {
                    setState(() => _providerCode = p.code);
                  },
                );
              },
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Electricity DISCO',
                  border: OutlineInputBorder(),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${provider.code} — ${provider.fullName}', style: const TextStyle(fontWeight: FontWeight.w600)),
                    const Icon(Icons.arrow_drop_down),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Three-Phase Connection'),
              subtitle: const Text('Applies Rs. 100 meter rent and heavy load rules'),
              value: _isThreePhase,
              onChanged: (val) => setState(() => _isThreePhase = val),
            ),
          ],
        );
      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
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
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('6-Month Unprotected Rule Lock'),
              subtitle: const Text('Exceeding 200u in any past 6 months forces Unprotected status'),
              value: _is6MonthLocked,
              onChanged: (val) => setState(() => _is6MonthLocked = val),
            ),
          ],
        );
      case 2:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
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
            const SizedBox(height: 10),
            Text(
              'Peak hours are billed at Rs. 48.00/kWh as per NEPRA TOU regulations.',
              style: theme.textTheme.bodySmall,
            ),
          ],
        );
      case 3:
      default:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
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
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _qtaController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'QTA (Rs./u)'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Include Meter Rent'),
              value: _includeMeterRent,
              onChanged: (v) => setState(() => _includeMeterRent = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Include PTV Fee (Rs. 35)'),
              value: _includeTvFee,
              onChanged: (v) => setState(() => _includeTvFee = v),
            ),
          ],
        );
    }
  }
}
