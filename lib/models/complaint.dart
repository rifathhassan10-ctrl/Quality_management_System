/// Field Complaint model matching `/api/complaints`.
class ComplaintRecord {
  const ComplaintRecord({
    required this.id,
    required this.complaintNumber,
    required this.title,
    required this.status,
    this.customerName,
    this.deviceModel,
    this.serialNumber,
    this.severity = 'Medium',
    this.description,
    this.assignedToName,
    this.createdAt,
  });

  final String id;
  final String complaintNumber;
  final String title;
  final String status;
  final String? customerName;
  final String? deviceModel;
  final String? serialNumber;
  final String severity;
  final String? description;
  final String? assignedToName;
  final DateTime? createdAt;

  factory ComplaintRecord.fromJson(Map<String, dynamic> json) {
    return ComplaintRecord(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      complaintNumber:
          (json['complaintNumber'] ?? json['code'] ?? 'CMP').toString(),
      title: (json['title'] ?? json['subject'] ?? '').toString(),
      status: (json['status'] ?? 'Open').toString(),
      customerName: json['customerName']?.toString(),
      deviceModel: json['deviceModel']?.toString(),
      serialNumber: json['serialNumber']?.toString(),
      severity: (json['severity'] ?? json['priority'] ?? 'Medium').toString(),
      description: json['description']?.toString(),
      assignedToName: json['assignedToName']?.toString(),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
    );
  }
}
