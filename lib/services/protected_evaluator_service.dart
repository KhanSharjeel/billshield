import 'package:billshield/services/provenance_service.dart';

class CycleRecord {
  final String id;
  final String startDate;
  final String endDate;
  final double units;
  final DataProvenance provenance;

  const CycleRecord({
    required this.id,
    required this.startDate,
    required this.endDate,
    required this.units,
    required this.provenance,
  });

  bool get isQualifying => units <= 200.0 && provenance.isVerified;
}

class ProtectedHistoryAssessment {
  final int requiredCycles;
  final int qualifyingCount;
  final List<CycleRecord> cycles;
  final bool isConsistent;
  final String verdict;

  const ProtectedHistoryAssessment({
    required this.requiredCycles,
    required this.qualifyingCount,
    required this.cycles,
    required this.isConsistent,
    required this.verdict,
  });

  bool get isEligibleForProtected => qualifyingCount >= requiredCycles && isConsistent;

  String get headline => verdict == 'six_of_six' 
      ? '$qualifyingCount/$requiredCycles qualifying recorded cycles' 
      : (verdict == 'inconsistent' ? 'History inconsistent with protected threshold' : 'History incomplete');
}

class ProtectedEvaluatorService {
  static const double limitKwh = 200.0;
  static const int requiredCycles = 6;

  static ProtectedHistoryAssessment assess(List<CycleRecord> recordedCycles) {
    final sorted = List<CycleRecord>.from(recordedCycles)
      ..sort((a, b) => a.startDate.compareTo(b.startDate));

    final recent = sorted.length > requiredCycles
        ? sorted.sublist(sorted.length - requiredCycles)
        : sorted;

    int qualifying = 0;
    bool consistent = true;

    for (final c in recent) {
      if (!c.provenance.isVerified) {
        consistent = false;
      }
      if (c.units <= limitKwh) {
        qualifying++;
      } else {
        consistent = false;
      }
    }

    String verdict;
    if (recent.length < requiredCycles) {
      verdict = 'incomplete';
    } else if (qualifying == requiredCycles && consistent) {
      verdict = 'six_of_six';
    } else {
      verdict = 'inconsistent';
    }

    return ProtectedHistoryAssessment(
      requiredCycles: requiredCycles,
      qualifyingCount: qualifying,
      cycles: recent,
      isConsistent: consistent,
      verdict: verdict,
    );
  }
}
