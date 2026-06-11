import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/firestore_service.dart';
import '../models/item_model.dart';
import '../models/rental_model.dart';
import '../models/withdrawal_model.dart';
import '../models/seller_profile_model.dart';

class SellerProvider with ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();

  String? _sellerId;
  List<ItemModel> _myItems = [];
  List<RentalModel> _myOrders = [];
  List<WithdrawalModel> _myWithdrawals = [];
  bool _isLoading = false;

  List<ItemModel> get myItems => _myItems;
  List<RentalModel> get myOrders => _myOrders;
  List<WithdrawalModel> get myWithdrawals => _myWithdrawals;
  bool get isLoading => _isLoading;

  StreamSubscription? _itemsSub;
  StreamSubscription? _ordersSub;
  StreamSubscription? _withdrawalsSub;

  // Dipanggil saat login penjual terdeteksi
  void setSellerId(String? id) {
    if (_sellerId != id) {
      _sellerId = id;
      _stopListening();
      if (id != null) {
        _startListening(id);
      }
    }
  }

  void _startListening(String sellerId) {
    _itemsSub = _firestoreService.streamSellerItems(sellerId).listen((data) {
      _myItems = data;
      notifyListeners();
    });

    _ordersSub = _firestoreService.streamSellerRentals(sellerId).listen((data) {
      _myOrders = data;
      notifyListeners();
    });

    _withdrawalsSub = _firestoreService.streamSellerWithdrawals(sellerId).listen((data) {
      _myWithdrawals = data;
      notifyListeners();
    });
  }

  void _stopListening() {
    _itemsSub?.cancel();
    _ordersSub?.cancel();
    _withdrawalsSub?.cancel();
    _myItems = [];
    _myOrders = [];
    _myWithdrawals = [];
  }

  // Dashboard Toko Analitik
  double get totalRevenue {
    return _myOrders
        .where((r) => r.status == 'completed')
        .fold(0.0, (sum, r) => sum + r.sellerIncome);
  }

  int get pendingOrdersCount => _myOrders.where((r) => r.status == 'paid').length;
  int get activeRentalsCount => _myOrders.where((r) => r.status == 'active' || r.status == 'late').length;

  // CRUD Barang
  Future<void> addSellerItem({
    required String categoryId,
    required String name,
    required String description,
    required double pricePerDay,
    required double depositAmount,
    required int stock,
    required String location,
    required String rentalRules,
    required List<String> imageUrls,
    required SellerProfileModel profile,
  }) async {
    if (profile.verificationStatus != 'approved') {
      throw Exception('Toko Anda belum diverifikasi oleh Admin. Anda tidak diizinkan mempublikasikan barang.');
    }

    final docRef = FirebaseFirestore.instance.collection('items').doc();
    final now = DateTime.now();
    final newItem = ItemModel(
      id: docRef.id,
      sellerId: _sellerId!,
      categoryId: categoryId,
      name: name,
      description: description,
      pricePerDay: pricePerDay,
      depositAmount: depositAmount,
      stock: stock,
      location: location,
      rentalRules: rentalRules,
      status: 'pending_review', // Masuk status persetujuan admin terlebih dahulu
      imageUrls: imageUrls.isEmpty ? ['https://images.unsplash.com/photo-1540555700478-4be289fbecef?w=500'] : imageUrls,
      createdAt: now,
      updatedAt: now,
    );

    await _firestoreService.addItem(newItem);
  }

  Future<void> updateSellerItem(ItemModel item) async {
    await _firestoreService.updateItem(item);
  }

  Future<void> deleteSellerItem(String itemId) async {
    await _firestoreService.deleteItem(itemId);
  }

  // Aksi Pesanan Sewa
  Future<void> acceptOrder(String rentalId) async {
    await _firestoreService.updateRentalStatus(rentalId, 'accepted');
  }

  Future<void> rejectOrder(String rentalId) async {
    await _firestoreService.updateRentalStatus(rentalId, 'rejected');
  }

  Future<void> readyHandoverOrder(String rentalId) async {
    await _firestoreService.updateRentalStatus(rentalId, 'ready_to_handover');
  }

  Future<void> startRentalPeriod(String rentalId) async {
    await _firestoreService.updateRentalStatus(rentalId, 'active');
  }

  Future<void> startReturnedChecking(String rentalId) async {
    await _firestoreService.updateRentalStatus(rentalId, 'returned_checking');
  }

  // Pengembalian Barang & Kalkulasi Denda
  Future<void> completeOrder(String rentalId, {double lateDays = 0, double dendaPerHari = 0, double damageFee = 0}) async {
    final rental = await _firestoreService.getRentalById(rentalId);
    if (rental == null) return;

    double lateFee = lateDays * dendaPerHari;
    String finalStatus = 'completed';

    if (lateFee > 0 || damageFee > 0) {
      // Jika ada kerusakan atau keterlambatan, biaya denda dipotong dari deposit atau diakumulasikan
      // Kita tetap selesaikan transaksi tetapi mencatat biaya dendanya
      finalStatus = 'completed';
    }

    await _firestoreService.updateRentalStatus(
      rentalId,
      finalStatus,
      lateFee: lateFee,
      damageFee: damageFee,
    );
  }

  // Pengajuan Penarikan Saldo
  Future<void> withdrawBalance({
    required double amount,
    required double currentBalance,
    required String bankName,
    required String bankAccountNumber,
  }) async {
    if (amount <= 0) throw Exception('Jumlah penarikan harus lebih besar dari 0.');
    if (amount > currentBalance) throw Exception('Saldo tersedia tidak mencukupi.');

    final docRef = FirebaseFirestore.instance.collection('withdrawals').doc();
    final now = DateTime.now();

    final newWd = WithdrawalModel(
      id: docRef.id,
      sellerId: _sellerId!,
      amount: amount,
      bankName: bankName,
      bankAccountNumber: bankAccountNumber,
      status: 'pending',
      createdAt: now,
      updatedAt: now,
    );

    await _firestoreService.createWithdrawal(newWd);
  }

  @override
  void dispose() {
    _stopListening();
    super.dispose();
  }
}

// Untuk mempermudah akses Firestore

