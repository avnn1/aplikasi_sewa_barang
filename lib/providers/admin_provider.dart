import 'dart:async';
import 'package:flutter/material.dart';
import '../services/firestore_service.dart';
import '../models/user_model.dart';
import '../models/seller_profile_model.dart';
import '../models/category_model.dart';
import '../models/item_model.dart';
import '../models/rental_model.dart';
import '../models/dispute_model.dart';
import '../models/withdrawal_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminProvider with ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();

  List<UserModel> _users = [];
  List<SellerProfileModel> _sellerProfiles = [];
  List<CategoryModel> _categories = [];
  List<ItemModel> _allItems = [];
  List<RentalModel> _allRentals = [];
  List<DisputeModel> _disputes = [];
  List<WithdrawalModel> _allWithdrawals = [];
  
  double _platformCommissionPercentage = 10.0; // 10% default
  bool _isLoading = false;

  List<UserModel> get users => _users;
  List<SellerProfileModel> get sellerProfiles => _sellerProfiles;
  List<CategoryModel> get categories => _categories;
  List<ItemModel> get allItems => _allItems;
  List<RentalModel> get allRentals => _allRentals;
  List<DisputeModel> get disputes => _disputes;
  List<WithdrawalModel> get allWithdrawals => _allWithdrawals;
  double get platformCommissionPercentage => _platformCommissionPercentage;
  bool get isLoading => _isLoading;

  // Stream Subscriptions
  StreamSubscription? _usersSub;
  StreamSubscription? _sellersSub;
  StreamSubscription? _categoriesSub;
  StreamSubscription? _itemsSub;
  StreamSubscription? _rentalsSub;
  StreamSubscription? _disputesSub;
  StreamSubscription? _withdrawalsSub;

  AdminProvider() {
    _initCommission();
    startListening();
  }

  // Ambil komisi dari firestore settings jika ada
  Future<void> _initCommission() async {
    try {
      final doc = await FirebaseFirestore.instance.collection('settings').doc('platform').get();
      if (doc.exists && doc.data()?['commission_percentage'] != null) {
        _platformCommissionPercentage = (doc.data()?['commission_percentage'] as num).toDouble();
        notifyListeners();
      }
    } catch (_) {
      // Abaikan jika koleksi belum ada
    }
  }

  // Perbarui persentase komisi
  Future<void> updatePlatformCommission(double percentage) async {
    _platformCommissionPercentage = percentage;
    notifyListeners();
    try {
      await FirebaseFirestore.instance.collection('settings').doc('platform').set({
        'commission_percentage': percentage,
        'updated_at': Timestamp.fromDate(DateTime.now()),
      });
    } catch (_) {}
  }

  void startListening() {
    _usersSub = _firestoreService.streamUsers().listen((data) {
      _users = data;
      notifyListeners();
    });

    _sellersSub = _firestoreService.streamSellerProfiles().listen((data) {
      _sellerProfiles = data;
      notifyListeners();
    });

    _categoriesSub = _firestoreService.streamCategories().listen((data) {
      _categories = data;
      notifyListeners();
    });

    _itemsSub = _firestoreService.streamAllItems().listen((data) {
      _allItems = data;
      notifyListeners();
    });

    _rentalsSub = _firestoreService.streamAllRentals().listen((data) {
      _allRentals = data;
      notifyListeners();
    });

    _disputesSub = _firestoreService.streamDisputes().listen((data) {
      _disputes = data;
      notifyListeners();
    });

    _withdrawalsSub = _firestoreService.streamAllWithdrawals().listen((data) {
      _allWithdrawals = data;
      notifyListeners();
    });
  }

  // Ringkasan Dashboard Analitik Admin
  int get totalUsersCount => _users.length;
  int get sellersCount => _users.where((u) => u.role == 'seller').length;
  int get customersCount => _users.where((u) => u.role == 'customer').length;
  int get itemsCount => _allItems.length;
  int get rentalsCount => _allRentals.length;

  double get totalPlatformEarnings {
    return _allRentals
        .where((r) => r.status == 'completed')
        .fold(0.0, (sum, r) => sum + r.platformCommission);
  }

  int get troubledRentalsCount {
    return _allRentals
        .where((r) => r.status == 'disputed' || r.status == 'late')
        .length;
  }

  // Aksi Admin
  Future<void> updateUserStatus(String userId, String status) async {
    await _firestoreService.updateUserStatus(userId, status);
  }

  Future<void> deleteUser(String userId) async {
    await _firestoreService.deleteUser(userId);
  }

  Future<void> verifySeller(String sellerId, String status) async {
    await _firestoreService.verifySeller(sellerId, status);
  }

  Future<void> verifyItem(String itemId, String status, {String? rejectionReason}) async {
    await _firestoreService.verifyItem(itemId, status, rejectionReason: rejectionReason);
  }

  Future<void> addCategory(String name, String description) async {
    await _firestoreService.addCategory(name, description);
  }

  Future<void> updateCategory(String id, String name, String description) async {
    await _firestoreService.updateCategory(id, name, description);
  }

  Future<void> deleteCategory(String id) async {
    await _firestoreService.deleteCategory(id);
  }

  Future<void> resolveDispute(String disputeId, String adminDecision, String rentalStatus) async {
    await _firestoreService.resolveDispute(disputeId, adminDecision, rentalStatus);
  }

  Future<void> updateWithdrawalStatus(String withdrawalId, String newStatus) async {
    await _firestoreService.updateWithdrawalStatus(withdrawalId, newStatus);
  }

  @override
  void dispose() {
    _usersSub?.cancel();
    _sellersSub?.cancel();
    _categoriesSub?.cancel();
    _itemsSub?.cancel();
    _rentalsSub?.cancel();
    _disputesSub?.cancel();
    _withdrawalsSub?.cancel();
    super.dispose();
  }
}
