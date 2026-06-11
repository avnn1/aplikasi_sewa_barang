import 'package:cloud_firestore/cloud_firestore.dart';

class WithdrawalModel {
  final String id;
  final String sellerId;
  final double amount;
  final String bankName;
  final String bankAccountNumber;
  final String status; // 'pending', 'approved', 'rejected', 'paid'
  final DateTime createdAt;
  final DateTime updatedAt;

  WithdrawalModel({
    required this.id,
    required this.sellerId,
    required this.amount,
    required this.bankName,
    required this.bankAccountNumber,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  factory WithdrawalModel.fromMap(Map<String, dynamic> map, String docId) {
    return WithdrawalModel(
      id: docId,
      sellerId: map['seller_id'] ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      bankName: map['bank_name'] ?? '',
      bankAccountNumber: map['bank_account_number'] ?? '',
      status: map['status'] ?? 'pending',
      createdAt: _parseDateTime(map['created_at']),
      updatedAt: _parseDateTime(map['updated_at']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'seller_id': sellerId,
      'amount': amount,
      'bank_name': bankName,
      'bank_account_number': bankAccountNumber,
      'status': status,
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
