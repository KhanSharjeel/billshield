class BillCalculation {
  final String? id;
  final String provider;
  final double totalUnits;
  final double peakUnits;
  final double offPeakUnits;
  final bool isProtected;
  final bool is6MonthUnprotectedLocked;
  final bool isThreePhase;
  final double excessUnitsOverProtected;
  final double estimatedSavingsIfProtected;
  final double baseEnergyCharge;
  final double fpaCharge;
  final double qtaCharge;
  final double fixedCharges;
  final double meterRent;
  final double tvFee;
  final double electricityDuty;
  final double gstAndDuties;
  final double totalBill;
  final DateTime timestamp;
  final String? note;
  final String? tariffCategory;
  final DateTime? billingDate;
  final double otherCharges;
  final String? ownerId;
  final String? estimateDetails;

  const BillCalculation({
    this.id,
    required this.provider,
    required this.totalUnits,
    required this.peakUnits,
    required this.offPeakUnits,
    required this.isProtected,
    this.is6MonthUnprotectedLocked = false,
    this.isThreePhase = false,
    required this.excessUnitsOverProtected,
    required this.estimatedSavingsIfProtected,
    required this.baseEnergyCharge,
    required this.fpaCharge,
    required this.qtaCharge,
    required this.fixedCharges,
    required this.meterRent,
    this.tvFee = 35.0,
    this.electricityDuty = 0.0,
    required this.gstAndDuties,
    required this.totalBill,
    required this.timestamp,
    this.note,
    this.tariffCategory,
    this.billingDate,
    this.otherCharges = 0,
    this.ownerId,
    this.estimateDetails,
  });

  bool get isWarning => isProtected && totalUnits > 150.0 && totalUnits <= 200.0;

  BillCalculation copyWith({
    String? id,
    String? provider,
    double? totalUnits,
    double? peakUnits,
    double? offPeakUnits,
    bool? isProtected,
    bool? is6MonthUnprotectedLocked,
    bool? isThreePhase,
    double? excessUnitsOverProtected,
    double? estimatedSavingsIfProtected,
    double? baseEnergyCharge,
    double? fpaCharge,
    double? qtaCharge,
    double? fixedCharges,
    double? meterRent,
    double? tvFee,
    double? electricityDuty,
    double? gstAndDuties,
    double? totalBill,
    DateTime? timestamp,
    String? note,
    String? tariffCategory,
    DateTime? billingDate,
    double? otherCharges,
    String? ownerId,
    String? estimateDetails,
  }) {
    return BillCalculation(
      id: id ?? this.id,
      provider: provider ?? this.provider,
      totalUnits: totalUnits ?? this.totalUnits,
      peakUnits: peakUnits ?? this.peakUnits,
      offPeakUnits: offPeakUnits ?? this.offPeakUnits,
      isProtected: isProtected ?? this.isProtected,
      is6MonthUnprotectedLocked: is6MonthUnprotectedLocked ?? this.is6MonthUnprotectedLocked,
      isThreePhase: isThreePhase ?? this.isThreePhase,
      excessUnitsOverProtected: excessUnitsOverProtected ?? this.excessUnitsOverProtected,
      estimatedSavingsIfProtected: estimatedSavingsIfProtected ?? this.estimatedSavingsIfProtected,
      baseEnergyCharge: baseEnergyCharge ?? this.baseEnergyCharge,
      fpaCharge: fpaCharge ?? this.fpaCharge,
      qtaCharge: qtaCharge ?? this.qtaCharge,
      fixedCharges: fixedCharges ?? this.fixedCharges,
      meterRent: meterRent ?? this.meterRent,
      tvFee: tvFee ?? this.tvFee,
      electricityDuty: electricityDuty ?? this.electricityDuty,
      gstAndDuties: gstAndDuties ?? this.gstAndDuties,
      totalBill: totalBill ?? this.totalBill,
      timestamp: timestamp ?? this.timestamp,
      note: note ?? this.note,
      tariffCategory: tariffCategory ?? this.tariffCategory,
      billingDate: billingDate ?? this.billingDate,
      otherCharges: otherCharges ?? this.otherCharges,
      ownerId: ownerId ?? this.ownerId,
      estimateDetails: estimateDetails ?? this.estimateDetails,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'provider': provider,
      'totalUnits': totalUnits,
      'peakUnits': peakUnits,
      'offPeakUnits': offPeakUnits,
      'isProtected': isProtected ? 1 : 0,
      'is6MonthUnprotectedLocked': is6MonthUnprotectedLocked ? 1 : 0,
      'isThreePhase': isThreePhase ? 1 : 0,
      'excessUnitsOverProtected': excessUnitsOverProtected,
      'estimatedSavingsIfProtected': estimatedSavingsIfProtected,
      'baseEnergyCharge': baseEnergyCharge,
      'fpaCharge': fpaCharge,
      'qtaCharge': qtaCharge,
      'fixedCharges': fixedCharges,
      'meterRent': meterRent,
      'tvFee': tvFee,
      'electricityDuty': electricityDuty,
      'gstAndDuties': gstAndDuties,
      'totalBill': totalBill,
      'timestamp': timestamp.toIso8601String(),
      if (note != null) 'note': note,
      if (tariffCategory != null) 'tariffCategory': tariffCategory,
      if (billingDate != null) 'billingDate': billingDate!.toIso8601String(),
      'otherCharges': otherCharges,
      if (ownerId != null) 'ownerId': ownerId,
      if (estimateDetails != null) 'estimateDetails': estimateDetails,
    };
  }

  factory BillCalculation.fromMap(Map<dynamic, dynamic> map) {
    return BillCalculation(
      id: map['id']?.toString(),
      provider: map['provider'] as String? ?? 'IESCO',
      totalUnits: (map['totalUnits'] as num?)?.toDouble() ?? 0.0,
      peakUnits: (map['peakUnits'] as num?)?.toDouble() ?? 0.0,
      offPeakUnits: (map['offPeakUnits'] as num?)?.toDouble() ?? 0.0,
      isProtected: map['isProtected'] == 1 || map['isProtected'] == true,
      is6MonthUnprotectedLocked:
          map['is6MonthUnprotectedLocked'] == 1 || map['is6MonthUnprotectedLocked'] == true,
      isThreePhase: map['isThreePhase'] == 1 || map['isThreePhase'] == true,
      excessUnitsOverProtected:
          (map['excessUnitsOverProtected'] as num?)?.toDouble() ?? 0.0,
      estimatedSavingsIfProtected:
          (map['estimatedSavingsIfProtected'] as num?)?.toDouble() ?? 0.0,
      baseEnergyCharge: (map['baseEnergyCharge'] as num?)?.toDouble() ?? 0.0,
      fpaCharge: (map['fpaCharge'] as num?)?.toDouble() ?? 0.0,
      qtaCharge: (map['qtaCharge'] as num?)?.toDouble() ?? 0.0,
      fixedCharges: (map['fixedCharges'] as num?)?.toDouble() ?? 0.0,
      meterRent: (map['meterRent'] as num?)?.toDouble() ?? 0.0,
      tvFee: (map['tvFee'] as num?)?.toDouble() ?? 35.0,
      electricityDuty: (map['electricityDuty'] as num?)?.toDouble() ?? 0.0,
      gstAndDuties: (map['gstAndDuties'] as num?)?.toDouble() ?? 0.0,
      totalBill: (map['totalBill'] as num?)?.toDouble() ?? 0.0,
      timestamp: DateTime.tryParse(map['timestamp'] as String? ?? '') ??
          DateTime.now(),
      note: map['note'] as String?,
      tariffCategory: map['tariffCategory'] as String?,
      billingDate: DateTime.tryParse(map['billingDate'] as String? ?? ''),
      otherCharges: (map['otherCharges'] as num?)?.toDouble() ?? 0,
      ownerId: map['ownerId'] as String?,
      estimateDetails: map['estimateDetails'] as String?,
    );
  }
}
