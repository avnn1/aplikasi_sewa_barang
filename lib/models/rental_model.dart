import 'package:cloud_firestore/cloud_firestore.dart';

class RentalModel {
  final String id;
  final String customerId;
  final String sellerId;
  final String itemId;
  final DateTime startDate;
  final DateTime endDate;
  final int durationDays;
  final int quantity;
  final double subtotal;
  final double depositAmount;
  final double serviceFee;
  final double totalAmount;
  final double platformCommission;
  final double sellerIncome;
  final double lateFee;
  final double damageFee;
  final String status; // pending_payment, paid, accepted, rejected, cancelled, ready_to_handover, active, return_requested, returned_checking, completed, late, disputed, refunded
  final String paymentStatus; // pending, paid, failed, refunded
  final String handoverMethod; // pickup, delivery
  final DateTime createdAt;
  final DateTime updatedAt;

  RentalModel({
    required this.id,
    required this.customerId,
    required this.sellerId,
    required this.itemId,
    required this.startDate,
    required this.endDate,
    required this.durationDays,
    required this.quantity,
    required this.subtotal,
    required this.depositAmount,
    required this.serviceFee,
    required this.totalAmount,
    required this.platformCommission,
    required this.sellerIncome,
    required this.lateFee,
    required this.damageFee,
    required this.status,
    required this.paymentStatus,
    required this.handoverMethod,
    required this.createdAt,
    required this.updatedAt,
  });

  factory RentalModel.fromMap(Map<String, dynamic> map, String docId) {
    return RentalModel(
      id: docId,
      customerId: map['customer_id'] ?? '',
      sellerId: map['seller_id'] ?? '',
      itemId: map['item_id'] ?? '',
      startDate: _parseDateTime(map['start_date']),
      endDate: _parseDateTime(map['end_date']),
      durationDays: (map['duration_days'] as num?)?.toInt() ?? 1,
      quantity: (map['quantity'] as num?)?.toInt() ?? 1,
      subtotal: (map['subtotal'] as num?)?.toDouble() ?? 0.0,
      depositAmount: (map['deposit_amount'] as num?)?.toDouble() ?? 0.0,
      serviceFee: (map['service_fee'] as num?)?.toDouble() ?? 0.0,
      totalAmount: (map['total_amount'] as num?)?.toDouble() ?? 0.0,
      platformCommission: (map['platform_commission'] as num?)?.toDouble() ?? 0.0,
      sellerIncome: (map['seller_income'] as num?)?.toDouble() ?? 0.0,
      lateFee: (map['late_fee'] as num?)?.toDouble() ?? 0.0,
      damageFee: (map['damage_fee'] as num?)?.toDouble() ?? 0.0,
      status: map['status'] ?? 'pending_payment',
      paymentStatus: map['payment_status'] ?? 'pending',
      handoverMethod: map['handover_method'] ?? 'pickup',
      createdAt: _parseDateTime(map['created_at']),
      updatedAt: _parseDateTime(map['updated_at']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'customer_id': customerId,
      'seller_id': sellerId,
      'item_id': itemId,
      'start_date': Timestamp.fromDate(startDate),
      'end_date': Timestamp.fromDate(endDate),
      'duration_days': durationDays,
      'quantity': quantity,
      'subtotal': subtotal,
      'deposit_amount': depositAmount,
      'service_fee': serviceFee,
      'total_amount': totalAmount,
      'platform_commission': platformCommission,
      'seller_income': sellerIncome,
      'late_fee': lateFee,
      'damage_fee': damageFee,
      'status': status,
      'payment_status': paymentStatus,
      'handover_method': handoverMethod,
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
