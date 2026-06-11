import 'package:cloud_firestore/cloud_firestore.dart';

class PaymentModel {
  final String id;
  final String rentalId;
  final String customerId;
  final double amount;
  final String paymentMethod;
  final String paymentStatus; // 'pending', 'paid', 'failed', 'refunded'
  final DateTime? paidAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  PaymentModel({
    required this.id,
    required this.rentalId,
    required this.customerId,
    required this.amount,
    required this.paymentMethod,
    required this.paymentStatus,
    this.paidAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory PaymentModel.fromMap(Map<String, dynamic> map, String docId) {
    return PaymentModel(
      id: docId,
      rentalId: map['rental_id'] ?? '',
      customerId: map['customer_id'] ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      paymentMethod: map['payment_method'] ?? 'E-Wallet',
      paymentStatus: map['payment_status'] ?? 'pending',
      paidAt: map['paid_at'] != null ? _parseDateTime(map['paid_at']) : null,
      createdAt: _parseDateTime(map['created_at']),
      updatedAt: _parseDateTime(map['updated_at']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'rental_id': rentalId,
      'customer_id': customerId,
      'amount': amount,
      'payment_method': paymentMethod,
      'payment_status': paymentStatus,
      'paid_at': paidAt != null ? Timestamp.fromDate(paidAt!) : null,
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
