import 'package:flutter/material.dart';
import 'package:billshield/services/protected_evaluator_service.dart';
import 'package:billshield/services/provenance_service.dart';
import 'package:billshield/widgets/status_badge.dart';
import 'package:billshield/widgets/source_badge.dart';

class ProtectedEvidenceCard extends StatelessWidget {
  const ProtectedEvidenceCard({super.key});

  @override
  Widget build(BuildContext context) {
    const prov = DataProvenance(source: DataProvenanceSource.measured, origin: DataOrigin.utilityBill);
    final assessment = ProtectedEvaluatorService.assess([
      const CycleRecord(id: 'c1', startDate: '2026-06-01', endDate: '2026-06-28', units: 175.0, provenance: prov),
      const CycleRecord(id: 'c2', startDate: '2026-07-01', endDate: '2026-07-28', units: 182.0, provenance: prov),
      const CycleRecord(id: 'c3', startDate: '2026-08-01', endDate: '2026-08-28', units: 190.0, provenance: prov),
      const CycleRecord(id: 'c4', startDate: '2026-09-01', endDate: '2026-09-28', units: 165.0, provenance: prov),
      const CycleRecord(id: 'c5', startDate: '2026-10-01', endDate: '2026-10-28', units: 170.0, provenance: prov),
      const CycleRecord(id: 'c6', startDate: '2026-11-01', endDate: '2026-11-28', units: 185.0, provenance: prov),
    ]);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  '6-Cycle Protected Evidence Status',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                StatusBadge(
                  label: assessment.isEligibleForProtected ? '6/6 QUALIFYING' : 'INCONSISTENT',
                  status: assessment.isEligibleForProtected ? BadgeStatus.ok : BadgeStatus.bad,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              assessment.headline,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            const Row(
              children: [
                SourceBadge(sourceLabel: 'NEPRA S.R.O. 42(I)/2026 Rule', isVerified: true),
                SizedBox(width: 8),
                SourceBadge(sourceLabel: 'Measured Meter Registers', isVerified: true),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: assessment.cycles.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (ctx, i) {
                  final c = assessment.cycles[i];
                  final isQ = c.units <= 200.0;
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: isQ ? Colors.green.withAlpha(20) : Colors.red.withAlpha(20),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: isQ ? Colors.green.withAlpha(100) : Colors.red.withAlpha(100)),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Cycle ', style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold)),
                        Text(' kWh', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: isQ ? Colors.green.shade800 : Colors.red.shade800)),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
