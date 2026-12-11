import 'iir_report.dart';

/// Client-side synchronization state (never serialized into backend payloads).
enum SyncState {
  synced,
  savedLocally,
  syncFailed,
}

/// Inspection Task model matching MongoDB document from `/api/tasks`.
class InspectionTask {
  const InspectionTask({
    required this.id,
    required this.taskCode,
    required this.title,
    required this.category,
    required this.subCategory,
    required this.priority,
    required this.status,
    required this.reference,
    this.partName,
    this.vendorName,
    this.receivedQty,
    this.deviceModel,
    this.serialNumber,
    this.firmwareVersion,
    this.testRigId,
    this.deviceStage,
    this.assignedToId,
    this.assignedToName,
    this.assignedById,
    this.assignedByName,
    this.acceptedAt,
    this.acceptedByName,
    this.createdBy,
    this.dueDate,
    this.notes,
    this.progressCompleted = 0,
    this.progressTotal = 4,
    this.iirReport,
    this.createdAt,
    this.updatedAt,
    this.syncState = SyncState.synced,
  });

  final String id;
  final String taskCode;
  final String title;
  final String category;
  final String subCategory;
  final String priority;
  final String status;
  final String reference;

  // Inward / Vendor-line fields
  final String? partName;
  final String? vendorName;
  final int? receivedQty;

  // Device Inspection fields
  final String? deviceModel;
  final String? serialNumber;
  final String? firmwareVersion;
  final String? testRigId;
  final String? deviceStage;

  final String? assignedToId;
  final String? assignedToName;
  final String? assignedById;
  final String? assignedByName;
  final DateTime? acceptedAt;
  final String? acceptedByName;
  final String? createdBy;
  final String? dueDate;
  final String? notes;
  final int progressCompleted;
  final int progressTotal;
  final IirReport? iirReport;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final SyncState syncState;

  bool get isDeviceInspection => category == 'Device Inspection';
  bool get isIntermediateQc => subCategory == 'Intermediate QC';
  bool get isFinalQc => subCategory == 'Final QC';

  String get subtitle {
    if (isDeviceInspection) {
      final parts = <String>[
        if (deviceModel != null && deviceModel!.isNotEmpty) deviceModel!,
        if (serialNumber != null && serialNumber!.isNotEmpty)
          'SN: $serialNumber',
      ];
      return parts.isNotEmpty ? parts.join(' · ') : (deviceStage ?? 'Device QC');
    }
    final parts = <String>[
      if (vendorName != null && vendorName!.isNotEmpty) vendorName!,
      if (receivedQty != null) 'Qty $receivedQty',
    ];
    return parts.isNotEmpty ? parts.join(' · ') : (partName ?? '');
  }

  factory InspectionTask.fromJson(Map<String, dynamic> json) {
    final assignedTo = json['assignedTo'];
    final assignedBy = json['assignedBy'];
    final details = json['details'] is Map
        ? Map<String, dynamic>.from(json['details'] as Map)
        : const <String, dynamic>{};

    final rawPartName = details['partName'] ?? json['partName'];
    final rawVendorName = details['vendorName'] ?? json['vendorName'];
    final rawQty = details['receivedQty'] ?? json['receivedQty'];
    final rawModel = details['deviceModel'] ?? json['deviceModel'];
    final rawSerial = details['serialNumber'] ?? json['serialNumber'];
    final rawFirmware = details['firmwareVersion'] ?? json['firmwareVersion'];
    final rawRig = details['testRigId'] ?? json['testRigId'];
    final rawStage = details['deviceStage'] ?? json['deviceStage'];

    return InspectionTask(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      taskCode: (json['taskCode'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      category: (json['category'] ?? 'Inward Inspection').toString(),
      subCategory: (json['subCategory'] ?? '').toString(),
      priority: (json['priority'] ?? 'Medium').toString(),
      status: (json['status'] ?? 'To Do').toString(),
      reference: (json['iirNumber'] ??
              json['reference'] ??
              json['iirReference'] ??
              '')
          .toString(),
      partName: rawPartName?.toString(),
      vendorName: rawVendorName?.toString(),
      receivedQty: rawQty is num
          ? rawQty.toInt()
          : int.tryParse(rawQty?.toString() ?? ''),
      deviceModel: rawModel?.toString(),
      serialNumber: rawSerial?.toString(),
      firmwareVersion: rawFirmware?.toString(),
      testRigId: rawRig?.toString(),
      deviceStage: rawStage?.toString(),
      assignedToId: assignedTo is Map
          ? (assignedTo['_id'] ?? assignedTo['id'])?.toString()
          : json['assignedToEmail']?.toString(),
      assignedToName: assignedTo is Map
          ? assignedTo['name']?.toString()
          : (json['assignedToName'] ?? assignedTo)?.toString(),
      assignedById: assignedBy is Map
          ? (assignedBy['_id'] ?? assignedBy['id'])?.toString()
          : assignedBy?.toString(),
      assignedByName: assignedBy is Map
          ? assignedBy['name']?.toString()
          : (json['assignedByName'] ?? assignedBy)?.toString(),
      acceptedAt: json['acceptedAt'] != null
          ? DateTime.tryParse(json['acceptedAt'].toString())
          : null,
      acceptedByName: json['acceptedByName']?.toString(),
      createdBy: json['createdBy']?.toString(),
      dueDate: json['dueDate']?.toString(),
      notes: (json['description'] ?? json['notes'])?.toString(),
      progressCompleted: (json['progressCompleted'] as num?)?.toInt() ?? 0,
      progressTotal: (json['progressTotal'] as num?)?.toInt() ?? 4,
      iirReport: json['iirReport'] is Map<String, dynamic>
          ? IirReport.fromJson(json['iirReport'] as Map<String, dynamic>)
          : null,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'taskCode': taskCode,
      'title': title,
      'category': category,
      'subCategory': subCategory,
      'priority': priority,
      'status': status,
      'reference': reference,
      if (partName != null) 'partName': partName,
      if (vendorName != null) 'vendorName': vendorName,
      if (receivedQty != null) 'receivedQty': receivedQty,
      if (deviceModel != null) 'deviceModel': deviceModel,
      if (serialNumber != null) 'serialNumber': serialNumber,
      if (firmwareVersion != null) 'firmwareVersion': firmwareVersion,
      if (testRigId != null) 'testRigId': testRigId,
      if (deviceStage != null) 'deviceStage': deviceStage,
      if (assignedToId != null) 'assignedTo': assignedToId,
      if (assignedToName != null) 'assignedToName': assignedToName,
      if (assignedById != null) 'assignedBy': assignedById,
      if (assignedByName != null) 'assignedByName': assignedByName,
      if (acceptedAt != null) 'acceptedAt': acceptedAt!.toIso8601String(),
      if (acceptedByName != null) 'acceptedByName': acceptedByName,
      if (createdBy != null) 'createdBy': createdBy,
      if (dueDate != null) 'dueDate': dueDate,
      if (notes != null) 'notes': notes,
      'progressCompleted': progressCompleted,
      'progressTotal': progressTotal,
      if (iirReport != null) 'iirReport': iirReport!.toJson(),
      if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
      if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
    };
  }

  InspectionTask copyWith({
    String? status,
    String? serialNumber,
    String? assignedToId,
    String? assignedToName,
    DateTime? acceptedAt,
    String? acceptedByName,
    String? createdBy,
    int? progressCompleted,
    int? progressTotal,
    IirReport? iirReport,
    DateTime? updatedAt,
    SyncState? syncState,
  }) {
    return InspectionTask(
      id: id,
      taskCode: taskCode,
      title: title,
      category: category,
      subCategory: subCategory,
      priority: priority,
      status: status ?? this.status,
      reference: reference,
      partName: partName,
      vendorName: vendorName,
      receivedQty: receivedQty,
      deviceModel: deviceModel,
      serialNumber: serialNumber ?? this.serialNumber,
      firmwareVersion: firmwareVersion,
      testRigId: testRigId,
      deviceStage: deviceStage,
      assignedToId: assignedToId ?? this.assignedToId,
      assignedToName: assignedToName ?? this.assignedToName,
      assignedById: assignedById,
      assignedByName: assignedByName,
      acceptedAt: acceptedAt ?? this.acceptedAt,
      acceptedByName: acceptedByName ?? this.acceptedByName,
      createdBy: createdBy ?? this.createdBy,
      dueDate: dueDate,
      notes: notes,
      progressCompleted: progressCompleted ?? this.progressCompleted,
      progressTotal: progressTotal ?? this.progressTotal,
      iirReport: iirReport ?? this.iirReport,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncState: syncState ?? this.syncState,
    );
  }
}
