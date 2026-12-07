/// Inspection Parameter Row & Inspection Report (IIR) models matching `/tasks/:id/iir`.
class IirParameterRow {
  IirParameterRow({
    required this.id,
    this.parameter = '',
    this.spec = '',
    this.minVal = '',
    this.maxVal = '',
    this.nominal = '',
    this.instrument = '',
    this.uom = 'mm',
    this.sampleCount = 3,
    List<String>? observations,
    this.isSaved = false,
  }) : observations = observations ?? List.filled(sampleCount, '');

  final String id;
  String parameter;
  String spec;
  String minVal;
  String maxVal;
  String nominal;
  String instrument;
  String uom;
  int sampleCount;
  List<String> observations;
  bool isSaved;

  bool get isComplete =>
      parameter.trim().isNotEmpty &&
      instrument.trim().isNotEmpty &&
      uom.trim().isNotEmpty;

  void resizeObservations(int newCount) {
    final clamped = newCount.clamp(1, 20);
    sampleCount = clamped;
    if (observations.length < clamped) {
      observations = [
        ...observations,
        ...List.filled(clamped - observations.length, ''),
      ];
    } else if (observations.length > clamped) {
      observations = observations.sublist(0, clamped);
    }
  }

  factory IirParameterRow.fromJson(Map<String, dynamic> json) {
    final count = (json['sampleCount'] as num?)?.toInt() ?? 3;
    final rawObs = (json['observations'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        List.filled(count, '');
    return IirParameterRow(
      id: (json['id'] ?? json['_id'] ?? DateTime.now().microsecondsSinceEpoch)
          .toString(),
      parameter: (json['parameter'] ?? '').toString(),
      spec: (json['spec'] ?? '').toString(),
      minVal: (json['minVal'] ?? json['min'] ?? '').toString(),
      maxVal: (json['maxVal'] ?? json['max'] ?? '').toString(),
      nominal: (json['nominal'] ?? '').toString(),
      instrument: (json['instrument'] ?? '').toString(),
      uom: (json['uom'] ?? 'mm').toString(),
      sampleCount: count,
      observations: rawObs,
      isSaved: json['isSaved'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'parameter': parameter,
      'spec': spec,
      'minVal': minVal,
      'maxVal': maxVal,
      'nominal': nominal,
      'instrument': instrument,
      'uom': uom,
      'sampleCount': sampleCount,
      'observations': observations,
      'isSaved': isSaved,
    };
  }
}

class IirReport {
  IirReport({
    required this.taskId,
    this.deviceSerialNumber = '',
    required this.inspectionDate,
    this.sampledQty = 1,
    this.acceptedQty = 0,
    this.rejectedQty = 0,
    this.disposition = 'Accepted',
    this.remarks = '',
    List<IirParameterRow>? parameters,
  }) : parameters = parameters ?? [];

  final String taskId;
  String deviceSerialNumber;
  String inspectionDate;
  int sampledQty;
  int acceptedQty;
  int rejectedQty;
  String disposition;
  String remarks;
  List<IirParameterRow> parameters;

  int get accountedQty => acceptedQty + rejectedQty;

  factory IirReport.fromJson(Map<String, dynamic> json) {
    final rawParams = (json['parameters'] as List?) ?? const [];
    return IirReport(
      taskId: (json['taskId'] ?? '').toString(),
      deviceSerialNumber: (json['deviceSerialNumber'] ?? '').toString(),
      inspectionDate: (json['inspectionDate'] ??
              DateTime.now().toIso8601String().split('T').first)
          .toString(),
      sampledQty: (json['sampledQty'] as num?)?.toInt() ?? 1,
      acceptedQty: (json['acceptedQty'] as num?)?.toInt() ?? 0,
      rejectedQty: (json['rejectedQty'] as num?)?.toInt() ?? 0,
      disposition: (json['disposition'] ?? 'Accepted').toString(),
      remarks: (json['remarks'] ?? '').toString(),
      parameters: rawParams
          .whereType<Map<String, dynamic>>()
          .map(IirParameterRow.fromJson)
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'taskId': taskId,
      'deviceSerialNumber': deviceSerialNumber,
      'inspectionDate': inspectionDate,
      'sampledQty': sampledQty,
      'acceptedQty': acceptedQty,
      'rejectedQty': rejectedQty,
      'disposition': disposition,
      'remarks': remarks,
      'parameters': parameters.map((p) => p.toJson()).toList(),
    };
  }
}
