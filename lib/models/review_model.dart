import 'package:cloud_firestore/cloud_firestore.dart';

class ReviewModel {
  final String id;
  final String rentalId;
  final String customerId;
  final String sellerId;
  final String itemId;
  final double rating;
  final String comment;
  final DateTime createdAt;
  final DateTime updatedAt;

  ReviewModel({
    required this.id,
    required this.rentalId,
    required this.customerId,
    required this.sellerId,
    required this.itemId,
    required this.rating,
    required this.comment,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ReviewModel.fromMap(Map<String, dynamic> map, String docId) {
    return ReviewModel(
      id: docId,
      rentalId: map['rental_id'] ?? '',
      customerId: map['customer_id'] ?? '',
      sellerId: map['seller_id'] ?? '',
      itemId: map['item_id'] ?? '',
      rating: (map['rating'] as num?)?.toDouble() ?? 5.0,
      comment: map['comment'] ?? '',
      createdAt: _parseDateTime(map['created_at']),
      updatedAt: _parseDateTime(map['updated_at']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'rental_id': rentalId,
      'customer_id': customerId,
      'seller_id': sellerId,
      'item_id': itemId,
      'rating': rating,
      'comment': comment,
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
