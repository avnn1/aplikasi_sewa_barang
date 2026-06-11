import 'dart:async';
import 'package:flutter/material.dart';
import '../services/firestore_service.dart';
import '../models/item_model.dart';
import '../models/rental_model.dart';
import '../models/payment_model.dart';
import '../models/dispute_model.dart';
import '../models/review_model.dart';
import '../models/notification_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class CustomerProvider with ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();

  String? _customerId;
  List<ItemModel> _activeItems = [];
  List<RentalModel> _myRentals = [];
  List<NotificationModel> _myNotifications = [];
  bool _isLoading = false;

  List<ItemModel> get activeItems => _activeItems;
  List<RentalModel> get myRentals => _myRentals;
  List<NotificationModel> get myNotifications => _myNotifications;
  bool get isLoading => _isLoading;

  StreamSubscription? _itemsSub;
  StreamSubscription? _rentalsSub;
  StreamSubscription? _notificationsSub;

  // Dipanggil saat login customer terdeteksi
  void setCustomerId(String? id) {
    if (_customerId != id) {
      _customerId = id;
      _stopListening();
      if (id != null) {
        _startListening(id);
      }
    }
  }

  void _startListening(String customerId) {
    _itemsSub = _firestoreService.streamActiveItems().listen((data) {
      _activeItems = data;
      notifyListeners();
    });

    _rentalsSub = _firestoreService.streamCustomerRentals(customerId).listen((data) {
      _myRentals = data;
      notifyListeners();
    });

    _notificationsSub = _firestoreService.streamNotifications(customerId).listen((data) {
      _myNotifications = data;
      notifyListeners();
    });
  }

  void _stopListening() {
    _itemsSub?.cancel();
    _rentalsSub?.cancel();
    _notificationsSub?.cancel();
    _activeItems = [];
    _myRentals = [];
    _myNotifications = [];
  }

  // Kalkulator Rincian Biaya Sewa
  Map<String, double> calculateRentalFees({
    required double pricePerDay,
    required double depositAmount,
    required DateTime startDate,
    required DateTime endDate,
    required int quantity,
    double platformCommissionPercent = 10.0,
  }) {
    // durasi_sewa = tanggal_selesai - tanggal_mulai + 1
    int duration = endDate.difference(startDate).inDays + 1;
    if (duration <= 0) duration = 1;

    // subtotal = harga_sewa_per_hari * durasi_sewa * jumlah_barang
    double subtotal = pricePerDay * duration * quantity;

    // biaya_layanan = subtotal * 5% (service fee untuk platform)
    double serviceFee = subtotal * 0.05;

    // total_bayar = subtotal + deposit + biaya_layanan
    double totalAmount = subtotal + depositAmount + serviceFee;

    // komisi_platform = subtotal * persentase_komisi_platform
    double platformCommission = subtotal * (platformCommissionPercent / 100.0);

    // pendapatan_penjual = subtotal - komisi_platform
    double sellerIncome = subtotal - platformCommission;

    return {
      'duration': duration.toDouble(),
      'subtotal': subtotal,
      'service_fee': serviceFee,
      'total_amount': totalAmount,
      'platform_commission': platformCommission,
      'seller_income': sellerIncome,
    };
  }

  // Aksi Pemesanan Sewa
  Future<String> orderRental({
    required String itemId,
    required String sellerId,
    required DateTime startDate,
    required DateTime endDate,
    required int quantity,
    required double pricePerDay,
    required double depositAmount,
    required String handoverMethod,
    double platformCommissionPercent = 10.0,
  }) async {
    if (_customerId == null) throw Exception('Silakan login terlebih dahulu.');
    if (_customerId == sellerId) throw Exception('Customer tidak boleh menyewa barang miliknya sendiri.');
    if (endDate.isBefore(startDate)) throw Exception('Tanggal selesai sewa tidak boleh sebelum tanggal mulai.');

    // Ambil detail barang untuk pastikan stok mencukupi
    final item = await _firestoreService.getItemById(itemId);
    if (item == null) throw Exception('Barang tidak ditemukan.');
    if (item.stock < quantity) throw Exception('Stok barang tidak mencukupi untuk disewa pada tanggal tersebut.');

    final docRef = FirebaseFirestore.instance.collection('rentals').doc();
    final now = DateTime.now();

    final fees = calculateRentalFees(
      pricePerDay: pricePerDay,
      depositAmount: depositAmount,
      startDate: startDate,
      endDate: endDate,
      quantity: quantity,
      platformCommissionPercent: platformCommissionPercent,
    );

    final newRental = RentalModel(
      id: docRef.id,
      customerId: _customerId!,
      sellerId: sellerId,
      itemId: itemId,
      startDate: startDate,
      endDate: endDate,
      durationDays: fees['duration']!.toInt(),
      quantity: quantity,
      subtotal: fees['subtotal']!,
      depositAmount: depositAmount,
      serviceFee: fees['service_fee']!,
      totalAmount: fees['total_amount']!,
      platformCommission: fees['platform_commission']!,
      sellerIncome: fees['seller_income']!,
      lateFee: 0.0,
      damageFee: 0.0,
      status: 'pending_payment', // Mulai dari menunggu pembayaran
      paymentStatus: 'pending',
      handoverMethod: handoverMethod,
      createdAt: now,
      updatedAt: now,
    );

    await _firestoreService.createRental(newRental);
    return docRef.id;
  }

  // Proses Simulasi Pembayaran
  Future<void> payRentalOrder({
    required String rentalId,
    required double amount,
    required String paymentMethod,
  }) async {
    final docRef = FirebaseFirestore.instance.collection('payments').doc();
    final now = DateTime.now();

    final newPayment = PaymentModel(
      id: docRef.id,
      rentalId: rentalId,
      customerId: _customerId!,
      amount: amount,
      paymentMethod: paymentMethod,
      paymentStatus: 'paid',
      paidAt: now,
      createdAt: now,
      updatedAt: now,
    );

    await _firestoreService.createPayment(newPayment);
  }

  // Ajukan Pengembalian Barang
  Future<void> requestReturn(String rentalId) async {
    await _firestoreService.updateRentalStatus(rentalId, 'return_requested');
  }

  // Ajukan Komplain / Dispute
  Future<void> raiseDispute({
    required String rentalId,
    required String reason,
    required String description,
    String? evidenceUrl,
  }) async {
    final docRef = FirebaseFirestore.instance.collection('disputes').doc();
    final now = DateTime.now();

    final newDispute = DisputeModel(
      id: docRef.id,
      rentalId: rentalId,
      reportedBy: _customerId!,
      reason: reason,
      description: description,
      evidenceUrl: evidenceUrl,
      status: 'open',
      createdAt: now,
      updatedAt: now,
    );

    await _firestoreService.createDispute(newDispute);
  }

  // Kirim Review & Rating Bintang
  Future<void> submitReview({
    required String rentalId,
    required String sellerId,
    required String itemId,
    required double rating,
    required String comment,
  }) async {
    final docRef = FirebaseFirestore.instance.collection('reviews').doc();
    final now = DateTime.now();

    final newReview = ReviewModel(
      id: docRef.id,
      rentalId: rentalId,
      customerId: _customerId!,
      sellerId: sellerId,
      itemId: itemId,
      rating: rating,
      comment: comment,
      createdAt: now,
      updatedAt: now,
    );

    await _firestoreService.addReview(newReview);
  }

  // Ajukan Perpanjangan Sewa
  Future<void> extendRental({
    required String rentalId,
    required DateTime newEndDate,
    required double pricePerDay,
    double platformCommissionPercent = 10.0,
  }) async {
    final rental = await _firestoreService.getRentalById(rentalId);
    if (rental == null) throw Exception('Transaksi tidak ditemukan.');
    if (newEndDate.isBefore(rental.endDate)) throw Exception('Tanggal perpanjangan harus setelah tanggal selesai saat ini.');

    // Hitung sisa hari tambahan
    int extraDays = newEndDate.difference(rental.endDate).inDays;
    if (extraDays <= 0) return;

    double extraSubtotal = pricePerDay * extraDays * rental.quantity;
    double extraServiceFee = extraSubtotal * 0.05;
    double extraTotal = extraSubtotal + extraServiceFee;
    double extraCommission = extraSubtotal * (platformCommissionPercent / 100.0);
    double extraSellerIncome = extraSubtotal - extraCommission;

    final now = DateTime.now();

    // Lakukan update rental langsung (simulasi bayar perpanjangan langsung berhasil)
    await FirebaseFirestore.instance.collection('rentals').doc(rentalId).update({
      'end_date': Timestamp.fromDate(newEndDate),
      'duration_days': rental.durationDays + extraDays,
      'subtotal': rental.subtotal + extraSubtotal,
      'service_fee': rental.serviceFee + extraServiceFee,
      'total_amount': rental.totalAmount + extraTotal,
      'platform_commission': rental.platformCommission + extraCommission,
      'seller_income': rental.sellerIncome + extraSellerIncome,
      'updated_at': Timestamp.fromDate(now),
    });

    // Buat notifikasi
    await _firestoreService.addNotification(
      userId: rental.customerId,
      title: 'Sewa Berhasil Diperpanjang',
      message: 'Perpanjangan sewa Anda selama $extraDays hari berhasil diproses.',
    );

    await _firestoreService.addNotification(
      userId: rental.sellerId,
      title: 'Sewa Diperpanjang oleh Customer',
      message: 'Sewa #${rental.id.substring(0,5)} telah diperpanjang oleh penyewa selama $extraDays hari.',
    );
  }

  // Baca notifikasi
  Future<void> readNotification(String notificationId) async {
    await _firestoreService.markNotificationAsRead(notificationId);
  }

  @override
  void dispose() {
    _stopListening();
    super.dispose();
  }
}
