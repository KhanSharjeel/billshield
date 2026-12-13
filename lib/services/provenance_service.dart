enum DataProvenanceSource { measured, manual, estimated }
enum DataOrigin { meterRegister, utilityBill, userEstimate, defaultPreset }

class DataProvenance {
  final DataProvenanceSource source;
  final DataOrigin origin;
  final String? verifiedBy;

  const DataProvenance({
    required this.source,
    required this.origin,
    this.verifiedBy,
  });

  bool get isVerified => source == DataProvenanceSource.measured || (source == DataProvenanceSource.manual && origin == DataOrigin.utilityBill);
}
