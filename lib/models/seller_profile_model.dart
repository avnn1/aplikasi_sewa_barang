import 'package:cloud_firestore/cloud_firestore.dart';

class SellerProfileModel {
  final String id; // usually matching user_id
  final String userId;
  final String storeName;
  final String storeDescription;
  final String address;
  final String bankName;
  final String bankAccountNumber;
  final String bankAccountHolder;
  final String verificationStatus; // 'pending', 'approved', 'rejected'
  final DateTime createdAt;
  final DateTime updatedAt;

  SellerProfileModel({
    required this.id,
    required this.userId,
    required this.storeName,
    required this.storeDescription,
    required this.address,
    required this.bankName,
    required this.bankAccountNumber,
    required this.bankAccountHolder,
    required this.verificationStatus,
    required this.createdAt,
    required this.updatedAt,
  });

  factory SellerProfileModel.fromMap(Map<String, dynamic> map, String docId) {
    return SellerProfileModel(
      id: docId,
      userId: map['user_id'] ?? '',
      storeName: map['store_name'] ?? '',
      storeDescription: map['store_description'] ?? '',
      address: map['address'] ?? '',
      bankName: map['bank_name'] ?? '',
      bankAccountNumber: map['bank_account_number'] ?? '',
      bankAccountHolder: map['bank_account_holder'] ?? '',
      verificationStatus: map['verification_status'] ?? 'pending',
      createdAt: _parseDateTime(map['created_at']),
      updatedAt: _parseDateTime(map['updated_at']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'user_id': userId,
      'store_name': storeName,
      'store_description': storeDescription,
      'address': address,
      'bank_name': bankName,
      'bank_account_number': bankAccountNumber,
      'bank_account_holder': bankAccountHolder,
      'verification_status': verificationStatus,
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
