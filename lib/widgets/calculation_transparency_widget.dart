import 'package:flutter/material.dart';
import 'package:billshield/models/bill_calculation.dart';

class CalculationTransparencyWidget extends StatelessWidget {
  final BillCalculation calculation;

  const CalculationTransparencyWidget({super.key, required this.calculation});

  static void show({required BuildContext context, required BillCalculation calculation}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => FractionallySizedBox(
        heightFactor: 0.85,
        child: CalculationTransparencyWidget(calculation: calculation),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.rule_rounded, color: Colors.teal, size: 28),
                  SizedBox(width: 10),
                  Text(
                    'Calculation Transparency Mode',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Step-by-step NEPRA tariff formula and marginal rate breakdown for ${calculation.provider}.',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
          const Divider(height: 24),
          Expanded(
            child: ListView(
              children: [
                _buildStep(
                  stepNumber: '1',
                  title: 'Consumer Category & Slab Resolution',
                  description: calculation.isProtected
                      ? 'Consumer is classified as PROTECTED (Total units ≤ 200 kWh, with no 6-month unprotected rule violation). Lower subsidized slab rates apply.'
                      : (calculation.is6MonthUnprotectedLocked
                          ? 'Consumer is classified as UNPROTECTED (Forced by 6-Month Unprotected Rule Lock due to exceeding 200 kWh in past consecutive months).'
                          : 'Consumer is classified as UNPROTECTED (Total units > 200 kWh). Progressive standard slab rates apply.'),
                ),
                _buildStep(
                  stepNumber: '2',
                  title: 'Base Energy Charge Formula',
                  description: calculation.isProtected
                      ? '• First 100 units @ Rs. 11.69/kWh\n• Remaining units (up to 200) @ Rs. 14.16/kWh\nCalculated Base Energy: Rs. ${calculation.baseEnergyCharge.toStringAsFixed(2)}'
                      : '• Progressive Unprotected Slabs:\n  - 1st 100u @ Rs. 23.59/kWh\n  - 101-200u @ Rs. 30.07/kWh\n  - 201-300u @ Rs. 34.26/kWh\n  - Above 300u @ Rs. 39.15/kWh\n• TOU Peak Units @ Rs. 48.00/kWh\nCalculated Base Energy: Rs. ${calculation.baseEnergyCharge.toStringAsFixed(2)}',
                ),
                _buildStep(
                  stepNumber: '3',
                  title: 'Adjustments (FPA & QTA)',
                  description: '• Fuel Price Adjustment (FPA) Total = Rs. \\n• Quarterly Tariff Adjustment (QTA) Total = Rs. ',// ${calculation.totalUnits.toStringAsFixed(1)} kWh × Rs. ${calculation.fpaRatePerUnit.toStringAsFixed(2)}Charge = Rs. ${calculation.fpaCharge.toStringAsFixed(2)}\n• Quarterly Tariff Adjustment (QTA): ${calculation.totalUnits.toStringAsFixed(1)} kWh × Rs. ${calculation.qtaRatePerUnit.toStringAsFixed(2)}Charge = Rs. ${calculation.qtaCharge.toStringAsFixed(2)}',
                ),
                _buildStep(
                  stepNumber: '4',
                  title: 'Fixed Charges & Meter Rent',
                  description: '• Fixed Charges: Rs. ${calculation.fixedCharges.toStringAsFixed(2)}\n• Meter Rent (${calculation.isThreePhase ? "Three-Phase" : "Single-Phase"}): Rs. ${calculation.meterRent.toStringAsFixed(2)}\n• PTV Fee: Rs. ${calculation.tvFee.toStringAsFixed(2)}',
                ),
                _buildStep(
                  stepNumber: '5',
                  title: 'Taxation & GST (18%)',
                  description: '• Taxable Subtotal = Base Energy + FPA + QTA + Fixed Charges + Electricity Duty\n• GST (18%) = Taxable Subtotal × 18% = Rs. ${calculation.gstAndDuties.toStringAsFixed(2)}\n• Total Payable = Taxable Subtotal + GST + Meter Rent + PTV Fee = Rs. ${calculation.totalBill.toStringAsFixed(2)}',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep({required String stepNumber, required String title, required String description}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.teal.withAlpha(12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.teal.withAlpha(40)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 12,
                backgroundColor: Colors.teal,
                child: Text(
                  stepNumber,
                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5, color: Color(0xFF0F766E)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: const TextStyle(fontSize: 12.5, height: 1.4),
          ),
        ],
      ),
    );
  }
}
