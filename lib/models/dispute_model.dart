import 'package:cloud_firestore/cloud_firestore.dart';

class DisputeModel {
  final String id;
  final String rentalId;
  final String reportedBy; // user_id
  final String reason;
  final String description;
  final String? evidenceUrl;
  final String status; // 'open', 'reviewing', 'resolved', 'rejected'
  final String? adminDecision;
  final DateTime createdAt;
  final DateTime updatedAt;

  DisputeModel({
    required this.id,
    required this.rentalId,
    required this.reportedBy,
    required this.reason,
    required this.description,
    this.evidenceUrl,
    required this.status,
    this.adminDecision,
    required this.createdAt,
    required this.updatedAt,
  });

  factory DisputeModel.fromMap(Map<String, dynamic> map, String docId) {
    return DisputeModel(
      id: docId,
      rentalId: map['rental_id'] ?? '',
      reportedBy: map['reported_by'] ?? '',
      reason: map['reason'] ?? '',
      description: map['description'] ?? '',
      evidenceUrl: map['evidence_url'],
      status: map['status'] ?? 'open',
      adminDecision: map['admin_decision'],
      createdAt: _parseDateTime(map['created_at']),
      updatedAt: _parseDateTime(map['updated_at']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'rental_id': rentalId,
      'reported_by': reportedBy,
      'reason': reason,
      'description': description,
      'evidence_url': evidenceUrl,
      'status': status,
      'admin_decision': adminDecision,
      'created_at': Timestamp.fromDate(createdAt),
      'updated_at': Timestamp.fromDate(updatedAt),
    };
  }

  static DateTime _parseDateTime(dynamic value) {
    if (value == null) return DateTime.now();
    if (value is Timestamp) {
      return value.toDate();
    }
    if (value is String) {
      return DateTime.tryParse(value) ?? DateTime.now();
    }
    return DateTime.now();
  }
}
