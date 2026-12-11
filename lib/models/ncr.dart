class NcrRejectionItem {
  const NcrRejectionItem({
    required this.qty,
    required this.reason,
    this.observedMeasurement = '',
  });

  final int qty;
  final String reason;
  final String observedMeasurement;

  factory NcrRejectionItem.fromJson(Map<String, dynamic> json) {
    return NcrRejectionItem(
      qty: (json['qty'] as num?)?.toInt() ?? 0,
      reason: (json['reason'] ?? '').toString(),
      observedMeasurement: (json['observedMeasurement'] ?? '').toString(),
    );
  }
}

/// Non-Conformance Report (NCR) & DRN model matching `/api/ncrs`.
class NcrRecord {
  const NcrRecord({
    required this.id,
    required this.ncrNumber,
    required this.title,
    required this.status,
    this.taskId,
    this.taskCode,
    this.iirNumber,
    this.category,
    this.subCategory,
    this.partName,
    this.partNumber,
    this.vendorName,
    this.grnNumber,
    this.receivedQty = 0,
    this.sampledQty = 0,
    this.acceptedQty = 0,
    this.rejectedQty = 0,
    this.rejections = const [],
    this.dispositionPath,
    this.drnNumber,
    this.drnStatus,
    this.invoiceNumber,
    this.poNumber,
    this.managerDecision,
    this.assignedToName,
    this.createdByName,
    this.grnClosed = false,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String ncrNumber;
  final String title;
  final String status;
  final String? taskId;
  final String? taskCode;
  final String? iirNumber;
  final String? category;
  final String? subCategory;
  final String? partName;
  final String? partNumber;
  final String? vendorName;
  final String? grnNumber;
  final int receivedQty;
  final int sampledQty;
  final int acceptedQty;
  final int rejectedQty;
  final List<NcrRejectionItem> rejections;
  final String? dispositionPath;
  final String? drnNumber;
  final String? drnStatus;
  final String? invoiceNumber;
  final String? poNumber;
  final String? managerDecision;
  final String? assignedToName;
  final String? createdByName;
  final bool grnClosed;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get hasDrn =>
      (drnNumber != null && drnNumber!.trim().isNotEmpty) ||
      dispositionPath == 'DRN';

  factory NcrRecord.fromJson(Map<String, dynamic> json) {
    final rawRejections = (json['rejections'] as List?) ?? const [];
    return NcrRecord(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      ncrNumber: (json['ncrNumber'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      status: (json['status'] ?? 'Open').toString(),
      taskId: json['taskId']?.toString(),
      taskCode: json['taskCode']?.toString(),
      iirNumber: json['iirNumber']?.toString(),
      category: json['category']?.toString(),
      subCategory: json['subCategory']?.toString(),
      partName: json['partName']?.toString(),
      partNumber: json['partNumber']?.toString(),
      vendorName: json['vendorName']?.toString(),
      grnNumber: json['grnNumber']?.toString(),
      receivedQty: (json['receivedQty'] as num?)?.toInt() ?? 0,
      sampledQty: (json['sampledQty'] as num?)?.toInt() ?? 0,
      acceptedQty: (json['acceptedQty'] as num?)?.toInt() ?? 0,
      rejectedQty: (json['rejectedQty'] as num?)?.toInt() ?? 0,
      rejections: rawRejections
          .whereType<Map<String, dynamic>>()
          .map(NcrRejectionItem.fromJson)
          .toList(),
      dispositionPath: json['dispositionPath']?.toString(),
      drnNumber: json['drnNumber']?.toString(),
      drnStatus: json['drnStatus']?.toString(),
      invoiceNumber: json['invoiceNumber']?.toString(),
      poNumber: json['poNumber']?.toString(),
      managerDecision: json['managerDecision']?.toString(),
      assignedToName: json['assignedToName']?.toString(),
      createdByName: json['createdByName']?.toString(),
      grnClosed: json['grnClosed'] as bool? ?? false,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString())
          : null,
    );
  }
}
