import 'package:cloud_firestore/cloud_firestore.dart';

class ItemModel {
  final String id;
  final String sellerId;
  final String categoryId;
  final String name;
  final String description;
  final double pricePerDay;
  final double depositAmount;
  final int stock;
  final String location;
  final String rentalRules;
  final String status; // 'draft', 'pending_review', 'active', 'inactive', 'rejected', 'rented'
  final String? rejectionReason;
  final List<String> imageUrls;
  final DateTime createdAt;
  final DateTime updatedAt;

  ItemModel({
    required this.id,
    required this.sellerId,
    required this.categoryId,
    required this.name,
    required this.description,
    required this.pricePerDay,
    required this.depositAmount,
    required this.stock,
    required this.location,
    required this.rentalRules,
    required this.status,
    this.rejectionReason,
    required this.imageUrls,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ItemModel.fromMap(Map<String, dynamic> map, String docId) {
    return ItemModel(
      id: docId,
      sellerId: map['seller_id'] ?? '',
      categoryId: map['category_id'] ?? '',
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      pricePerDay: (map['price_per_day'] as num?)?.toDouble() ?? 0.0,
      depositAmount: (map['deposit_amount'] as num?)?.toDouble() ?? 0.0,
      stock: (map['stock'] as num?)?.toInt() ?? 0,
      location: map['location'] ?? '',
      rentalRules: map['rental_rules'] ?? '',
      status: map['status'] ?? 'draft',
      rejectionReason: map['rejection_reason'],
      imageUrls: List<String>.from(map['image_urls'] ?? []),
      createdAt: _parseDateTime(map['created_at']),
      updatedAt: _parseDateTime(map['updated_at']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'seller_id': sellerId,
      'category_id': categoryId,
      'name': name,
      'description': description,
      'price_per_day': pricePerDay,
      'deposit_amount': depositAmount,
      'stock': stock,
      'location': location,
      'rental_rules': rentalRules,
      'status': status,
      'rejection_reason': rejectionReason,
      'image_urls': imageUrls,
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
