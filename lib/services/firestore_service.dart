import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import '../models/seller_profile_model.dart';
import '../models/category_model.dart';
import '../models/item_model.dart';
import '../models/rental_model.dart';
import '../models/payment_model.dart';
import '../models/review_model.dart';
import '../models/dispute_model.dart';
import '../models/notification_model.dart';
import '../models/withdrawal_model.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ==========================================
  // 1. MANAJEMEN USER (ADMIN)
  // ==========================================

  // Aliran daftar user
  Stream<List<UserModel>> streamUsers() {
    return _db.collection('users').snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => UserModel.fromMap(doc.data(), doc.id)).toList());
  }

  // Mengambil satu user dari ID
  Future<UserModel?> getUserById(String userId) async {
    final doc = await _db.collection('users').doc(userId).get();
    if (!doc.exists) return null;
    return UserModel.fromMap(doc.data()!, doc.id);
  }

  // Update status keaktifan user
  Future<void> updateUserStatus(String userId, String status) async {
    final now = DateTime.now();
    await _db.collection('users').doc(userId).update({
      'status': status,
      'updated_at': Timestamp.fromDate(now),
    });
    
    // Jika status dirubah, buat notifikasi
    await addNotification(
      userId: userId,
      title: 'Status Akun Diperbarui',
      message: 'Status akun Anda saat ini diubah menjadi: $status.',
    );
  }

  // Hapus user
  Future<void> deleteUser(String userId) async {
    await _db.collection('users').doc(userId).delete();
  }

  // ==========================================
  // 2. MANAJEMEN PROFIL PENJUAL
  // ==========================================

  // Mengambil satu profil penjual
  Future<SellerProfileModel?> getSellerProfile(String userId) async {
    final doc = await _db.collection('seller_profiles').doc(userId).get();
    if (!doc.exists) return null;
    return SellerProfileModel.fromMap(doc.data()!, doc.id);
  }

  // Mengalirkan seluruh profil penjual
  Stream<List<SellerProfileModel>> streamSellerProfiles() {
    return _db.collection('seller_profiles').snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => SellerProfileModel.fromMap(doc.data(), doc.id)).toList());
  }

  // Memperbarui profil penjual (oleh penjual sendiri)
  Future<void> updateSellerProfile(SellerProfileModel profile) async {
    await _db.collection('seller_profiles').doc(profile.id).set(profile.toMap());
  }

  // Verifikasi akun penjual (oleh admin)
  Future<void> verifySeller(String sellerId, String status) async {
    final now = DateTime.now();
    
    final batch = _db.batch();
    batch.update(_db.collection('users').doc(sellerId), {
      'status': status == 'approved' ? 'active' : 'rejected',
      'updated_at': Timestamp.fromDate(now),
    });
    batch.update(_db.collection('seller_profiles').doc(sellerId), {
      'verification_status': status,
      'updated_at': Timestamp.fromDate(now),
    });
    await batch.commit();

    // Notifikasi
    await addNotification(
      userId: sellerId,
      title: status == 'approved' ? 'Akun Penjual Disetujui' : 'Akun Penjual Ditolak',
      message: status == 'approved' 
          ? 'Selamat! Akun Penjual Anda telah diverifikasi oleh Admin. Sekarang Anda dapat menambahkan barang.' 
          : 'Pendaftaran Akun Penjual Anda ditolak oleh Admin.',
    );
  }

  // ==========================================
  // 3. KATEGORI BARANG
  // ==========================================

  // Mendapatkan semua kategori
  Stream<List<CategoryModel>> streamCategories() {
    return _db.collection('categories').orderBy('name').snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => CategoryModel.fromMap(doc.data(), doc.id)).toList());
  }

  // Menambah kategori baru
  Future<void> addCategory(String name, String description) async {
    final docRef = _db.collection('categories').doc();
    final now = DateTime.now();
    final newCategory = CategoryModel(
      id: docRef.id,
      name: name,
      description: description,
      createdAt: now,
      updatedAt: now,
    );
    await docRef.set(newCategory.toMap());
  }

  // Edit kategori
  Future<void> updateCategory(String id, String name, String description) async {
    final now = DateTime.now();
    await _db.collection('categories').doc(id).update({
      'name': name,
      'description': description,
      'updated_at': Timestamp.fromDate(now),
    });
  }

  // Hapus kategori
  Future<void> deleteCategory(String id) async {
    await _db.collection('categories').doc(id).delete();
  }

  // ==========================================
  // 4. MANAJEMEN BARANG (ITEMS)
  // ==========================================

  // Ambil semua barang
  Stream<List<ItemModel>> streamAllItems() {
    return _db.collection('items').snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => ItemModel.fromMap(doc.data(), doc.id)).toList());
  }

  // Ambil semua barang yang aktif (untuk customer)
  Stream<List<ItemModel>> streamActiveItems() {
    return _db.collection('items')
        .where('status', isEqualTo: 'active')
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => ItemModel.fromMap(doc.data(), doc.id)).toList());
  }

  // Ambil barang milik penjual tertentu
  Stream<List<ItemModel>> streamSellerItems(String sellerId) {
    return _db.collection('items')
        .where('seller_id', isEqualTo: sellerId)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => ItemModel.fromMap(doc.data(), doc.id)).toList());
  }

  // Ambil detail barang dari ID
  Future<ItemModel?> getItemById(String itemId) async {
    final doc = await _db.collection('items').doc(itemId).get();
    if (!doc.exists) return null;
    return ItemModel.fromMap(doc.data()!, doc.id);
  }

  // Tambah barang baru
  Future<void> addItem(ItemModel item) async {
    await _db.collection('items').doc(item.id).set(item.toMap());
    
    // Notifikasi jika status pending_review
    if (item.status == 'pending_review') {
      // Buat notifikasi untuk penjual
      await addNotification(
        userId: item.sellerId,
        title: 'Barang Menunggu Persetujuan',
        message: 'Barang "${item.name}" Anda telah diajukan dan sedang menunggu verifikasi admin.',
      );
    }
  }

  // Edit barang
  Future<void> updateItem(ItemModel item) async {
    await _db.collection('items').doc(item.id).update(item.toMap());
  }

  // Hapus barang
  Future<void> deleteItem(String itemId) async {
    await _db.collection('items').doc(itemId).delete();
  }

  // Verifikasi barang baru (oleh admin)
  Future<void> verifyItem(String itemId, String status, {String? rejectionReason}) async {
    final now = DateTime.now();
    await _db.collection('items').doc(itemId).update({
      'status': status,
      'rejection_reason': rejectionReason,
      'updated_at': Timestamp.fromDate(now),
    });

    final item = await getItemById(itemId);
    if (item != null) {
      await addNotification(
        userId: item.sellerId,
        title: status == 'active' ? 'Barang Disetujui Admin' : 'Barang Ditolak Admin',
        message: status == 'active' 
            ? 'Selamat! Barang "${item.name}" telah disetujui dan kini terpublikasi di halaman Customer.'
            : 'Barang "${item.name}" ditolak oleh Admin dengan alasan: ${rejectionReason ?? "Tidak ditentukan"}.',
      );
    }
  }

  // ==========================================
  // 5. TRANSAKSI SEWA (RENTALS)
  // ==========================================

  // Mendapatkan semua transaksi (untuk admin)
  Stream<List<RentalModel>> streamAllRentals() {
    return _db.collection('rentals').orderBy('created_at', descending: true).snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => RentalModel.fromMap(doc.data(), doc.id)).toList());
  }

  // Mendapatkan transaksi customer
  Stream<List<RentalModel>> streamCustomerRentals(String customerId) {
    return _db.collection('rentals')
        .where('customer_id', isEqualTo: customerId)
        .snapshots()
        .map((snapshot) {
            final list = snapshot.docs.map((doc) => RentalModel.fromMap(doc.data(), doc.id)).toList();
            list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
            return list;
        });
  }

  // Mendapatkan transaksi penjual
  Stream<List<RentalModel>> streamSellerRentals(String sellerId) {
    return _db.collection('rentals')
        .where('seller_id', isEqualTo: sellerId)
        .snapshots()
        .map((snapshot) {
            final list = snapshot.docs.map((doc) => RentalModel.fromMap(doc.data(), doc.id)).toList();
            list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
            return list;
        });
  }

  // Mengambil satu rental berdasarkan ID
  Future<RentalModel?> getRentalById(String rentalId) async {
    final doc = await _db.collection('rentals').doc(rentalId).get();
    if (!doc.exists) return null;
    return RentalModel.fromMap(doc.data()!, doc.id);
  }

  // Membuat transaksi sewa baru (Customer)
  Future<void> createRental(RentalModel rental) async {
    final batch = _db.batch();
    
    // Tulis dokumen rental
    batch.set(_db.collection('rentals').doc(rental.id), rental.toMap());
    
    // Kurangi stok barang secara aman (jika status langsung terbayar atau pending)
    final docRef = _db.collection('items').doc(rental.itemId);
    batch.update(docRef, {
      'stock': FieldValue.increment(-rental.quantity),
      'updated_at': Timestamp.fromDate(DateTime.now()),
    });
    
    await batch.commit();

    // Notifikasi
    await addNotification(
      userId: rental.customerId,
      title: 'Pesanan Sewa Dibuat',
      message: 'Pesanan untuk sewa barang dibuat dengan status Menunggu Pembayaran. Silakan selesaikan pembayaran.',
    );
  }

  // Update status transaksi sewa lengkap
  Future<void> updateRentalStatus(String rentalId, String newStatus, {
    double lateFee = 0.0,
    double damageFee = 0.0,
  }) async {
    final now = DateTime.now();
    final Map<String, dynamic> updates = {
      'status': newStatus,
      'updated_at': Timestamp.fromDate(now),
    };

    if (lateFee > 0) updates['late_fee'] = lateFee;
    if (damageFee > 0) updates['damage_fee'] = damageFee;

    final rental = await getRentalById(rentalId);
    if (rental == null) return;

    final batch = _db.batch();

    // Jika status dirubah menjadi cancelled atau rejected, kembalikan stok barang
    if (newStatus == 'cancelled' || newStatus == 'rejected') {
      batch.update(_db.collection('items').doc(rental.itemId), {
        'stock': FieldValue.increment(rental.quantity),
        'updated_at': Timestamp.fromDate(now),
      });
    }

    // Jika status dirubah menjadi completed (Selesai), tambahkan saldo penjual
    if (newStatus == 'completed') {
      final docRef = _db.collection('users').doc(rental.sellerId);
      // Asumsi saldo ditaruh di field 'balance' di document user penjual
      batch.update(docRef, {
        'balance': FieldValue.increment(rental.sellerIncome),
        'updated_at': Timestamp.fromDate(now),
      });

      // Saldo bertambah notifikasi untuk penjual
      await addNotification(
        userId: rental.sellerId,
        title: 'Saldo Pendapatan Bertambah',
        message: 'Pendapatan Rp ${rental.sellerIncome.toStringAsFixed(0)} dari transaksi sewa #${rental.id.substring(0,5)} telah masuk ke saldo Anda.',
      );
    }

    batch.update(_db.collection('rentals').doc(rentalId), updates);
    await batch.commit();

    // Kirim notifikasi yang relevan berdasarkan status baru
    String notifTitle = 'Update Status Sewa';
    String notifCustomerMsg = 'Pesanan sewa Anda kini berstatus: $newStatus.';
    String notifSellerMsg = 'Pesanan sewa #${rental.id.substring(0,5)} kini berstatus: $newStatus.';

    switch (newStatus) {
      case 'paid':
        notifTitle = 'Pembayaran Diterima';
        notifCustomerMsg = 'Pembayaran Anda berhasil diverifikasi. Menunggu konfirmasi dari Penjual.';
        notifSellerMsg = 'Customer telah melakukan pembayaran. Silakan periksa dan konfirmasi pesanan masuk.';
        break;
      case 'accepted':
        notifTitle = 'Pesanan Diterima Penjual';
        notifCustomerMsg = 'Penjual telah menerima pesanan Anda. Barang sedang dipersiapkan.';
        notifSellerMsg = 'Anda menerima pesanan. Silakan persiapkan barang untuk serah terima.';
        break;
      case 'rejected':
        notifTitle = 'Pesanan Ditolak Penjual';
        notifCustomerMsg = 'Mohon maaf, penjual menolak pesanan sewa Anda. Dana deposit & sewa akan dikembalikan.';
        notifSellerMsg = 'Anda telah menolak pesanan sewa ini.';
        break;
      case 'ready_to_handover':
        notifTitle = 'Barang Siap Diserahkan';
        notifCustomerMsg = 'Barang sewaan Anda telah siap! Silakan ambil ke lokasi penjual atau tunggu pengiriman.';
        notifSellerMsg = 'Barang telah ditandai siap diserahkan.';
        break;
      case 'active':
        notifTitle = 'Masa Sewa Berjalan';
        notifCustomerMsg = 'Barang telah serah terima! Anda resmi menyewa barang ini sampai tanggal ${rental.endDate.day}/${rental.endDate.month}/${rental.endDate.year}.';
        notifSellerMsg = 'Barang resmi disewa oleh customer.';
        break;
      case 'return_requested':
        notifTitle = 'Pengajuan Pengembalian';
        notifCustomerMsg = 'Anda telah mengajukan pengembalian barang. Silakan kembalikan ke penjual.';
        notifSellerMsg = 'Penyewa mengajukan pengembalian barang. Silakan periksa kondisi barang saat dikembalikan.';
        break;
      case 'returned_checking':
        notifTitle = 'Pemeriksaan Barang';
        notifCustomerMsg = 'Barang Anda telah diterima penjual dan sedang dalam proses pemeriksaan kondisi fisik.';
        notifSellerMsg = 'Barang telah diterima. Silakan cek kerusakan atau keterlambatan.';
        break;
      case 'completed':
        notifTitle = 'Transaksi Selesai';
        notifCustomerMsg = 'Penyewaan selesai! Terima kasih telah menggunakan SewaBarang. Uang jaminan deposit Anda telah dikembalikan.';
        notifSellerMsg = 'Transaksi selesai dengan sukses! Pendapatan sewa masuk ke dompet digital Anda.';
        break;
      case 'late':
        notifTitle = 'Keterlambatan Pengembalian';
        notifCustomerMsg = 'Perhatian! Anda terlambat mengembalikan barang dari batas waktu sewa. Denda keterlambatan berlaku.';
        notifSellerMsg = 'Penyewa terlambat mengembalikan barang.';
        break;
      case 'disputed':
        notifTitle = 'Komplain / Sengketa Diajukan';
        notifCustomerMsg = 'Penyewaan masuk ke status Sengketa. Admin sedang meninjau keluhan Anda.';
        notifSellerMsg = 'Sengketa diajukan. Silakan persiapkan bukti untuk pemeriksaan admin.';
        break;
    }

    await addNotification(userId: rental.customerId, title: notifTitle, message: notifCustomerMsg);
    await addNotification(userId: rental.sellerId, title: notifTitle, message: notifSellerMsg);
  }

  // ==========================================
  // 6. PEMBAYARAN (PAYMENTS)
  // ==========================================

  // Membuat data pembayaran baru
  Future<void> createPayment(PaymentModel payment) async {
    final batch = _db.batch();
    
    batch.set(_db.collection('payments').doc(payment.id), payment.toMap());
    
    // Ubah status rental ke paid
    batch.update(_db.collection('rentals').doc(payment.rentalId), {
      'status': 'paid',
      'payment_status': 'paid',
      'updated_at': Timestamp.fromDate(DateTime.now()),
    });
    
    await batch.commit();
    
    final rental = await getRentalById(payment.rentalId);
    if (rental != null) {
      await addNotification(
        userId: rental.customerId,
        title: 'Pembayaran Berhasil',
        message: 'Pembayaran sebesar Rp ${payment.amount.toStringAsFixed(0)} telah sukses kami terima.',
      );
      await addNotification(
        userId: rental.sellerId,
        title: 'Pesanan Telah Dibayar',
        message: 'Ada pesanan masuk berbayar untuk barang "${rental.itemId}". Segera konfirmasi pesanan.',
      );
    }
  }

  // ==========================================
  // 7. ULASAN & RATING (REVIEWS)
  // ==========================================

  // Menambahkan Ulasan Baru
  Future<void> addReview(ReviewModel review) async {
    await _db.collection('reviews').doc(review.id).set(review.toMap());
    
    // Perbarui rating barang (optional, simulasi)
    await addNotification(
      userId: review.sellerId,
      title: 'Ulasan Baru Diterima',
      message: 'Seorang customer memberikan ulasan rating bintang ${review.rating} untuk barang Anda.',
    );
  }

  // Mengambil ulasan dari suatu barang
  Stream<List<ReviewModel>> streamItemReviews(String itemId) {
    return _db.collection('reviews')
        .where('item_id', isEqualTo: itemId)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => ReviewModel.fromMap(doc.data(), doc.id)).toList());
  }

  // ==========================================
  // 8. MANAJEMEN KOMPLAIN (DISPUTES)
  // ==========================================

  // Membuat dispute baru
  Future<void> createDispute(DisputeModel dispute) async {
    final batch = _db.batch();
    
    batch.set(_db.collection('disputes').doc(dispute.id), dispute.toMap());
    batch.update(_db.collection('rentals').doc(dispute.rentalId), {
      'status': 'disputed',
      'updated_at': Timestamp.fromDate(DateTime.now()),
    });
    
    await batch.commit();

    final rental = await getRentalById(dispute.rentalId);
    if (rental != null) {
      // Kirim notifikasi ada dispute ke customer, seller, dan (secara konseptual) admin
      await addNotification(
        userId: rental.customerId,
        title: 'Komplain Diajukan',
        message: 'Pengaduan komplain Anda telah dibuat. Tim admin akan memproses.',
      );
      await addNotification(
        userId: rental.sellerId,
        title: 'Komplain/Dispute Masuk',
        message: 'Sewa #${rental.id.substring(0,5)} masuk ke status sengketa. Admin akan membantu menengahi.',
      );
    }
  }

  // Aliran daftar dispute (untuk admin)
  Stream<List<DisputeModel>> streamDisputes() {
    return _db.collection('disputes').orderBy('created_at', descending: true).snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => DisputeModel.fromMap(doc.data(), doc.id)).toList());
  }

  // Selesaikan dispute (oleh admin)
  Future<void> resolveDispute(String disputeId, String adminDecision, String rentalStatus) async {
    final now = DateTime.now();
    
    final disputeDoc = await _db.collection('disputes').doc(disputeId).get();
    if (!disputeDoc.exists) return;
    
    final dispute = DisputeModel.fromMap(disputeDoc.data()!, disputeDoc.id);
    final rental = await getRentalById(dispute.rentalId);
    if (rental == null) return;

    final batch = _db.batch();
    
    // Update status dispute
    batch.update(_db.collection('disputes').doc(disputeId), {
      'status': 'resolved',
      'admin_decision': adminDecision,
      'updated_at': Timestamp.fromDate(now),
    });

    // Update status rental & lakukan penyesuaian dana
    batch.update(_db.collection('rentals').doc(dispute.rentalId), {
      'status': rentalStatus, // refunded, completed, dll.
      'updated_at': Timestamp.fromDate(now),
    });

    // Jika refund, saldo tidak dikirim ke seller
    if (rentalStatus == 'refunded') {
      batch.update(_db.collection('rentals').doc(dispute.rentalId), {
        'payment_status': 'refunded',
      });
      // Di sini jika deposit dikembalikan seutuhnya ke customer
    } else if (rentalStatus == 'completed') {
      // Berikan pendapatan ke penjual
      batch.update(_db.collection('users').doc(rental.sellerId), {
        'balance': FieldValue.increment(rental.sellerIncome),
      });
    }

    await batch.commit();

    // Notifikasi resolusi
    await addNotification(
      userId: rental.customerId,
      title: 'Sengketa Selesai',
      message: 'Admin telah menyelesaikan sengketa sewa Anda dengan keputusan: $adminDecision.',
    );
    await addNotification(
      userId: rental.sellerId,
      title: 'Sengketa Selesai',
      message: 'Admin telah menyelesaikan sengketa sewa #${rental.id.substring(0,5)} dengan keputusan: $adminDecision.',
    );
  }

  // ==========================================
  // 9. MANAJEMEN NOTIFIKASI
  // ==========================================

  // Mendapatkan aliran notifikasi pengguna tertentu
  Stream<List<NotificationModel>> streamNotifications(String userId) {
    return _db.collection('notifications')
        .where('user_id', isEqualTo: userId)
        .snapshots()
        .map((snapshot) {
            final list = snapshot.docs.map((doc) => NotificationModel.fromMap(doc.data(), doc.id)).toList();
            list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
            return list;
        });
  }

  // Membuat notifikasi
  Future<void> addNotification({
    required String userId,
    required String title,
    required String message,
  }) async {
    final docRef = _db.collection('notifications').doc();
    final now = DateTime.now();
    final notification = NotificationModel(
      id: docRef.id,
      userId: userId,
      title: title,
      message: message,
      isRead: false,
      createdAt: now,
      updatedAt: now,
    );
    await docRef.set(notification.toMap());
  }

  // Menandai notifikasi sebagai sudah dibaca
  Future<void> markNotificationAsRead(String notificationId) async {
    await _db.collection('notifications').doc(notificationId).update({
      'is_read': true,
      'updated_at': Timestamp.fromDate(DateTime.now()),
    });
  }

  // ==========================================
  // 10. PENARIKAN SALDO (WITHDRAWALS)
  // ==========================================

  // Membuat pengajuan withdrawal baru
  Future<void> createWithdrawal(WithdrawalModel withdrawal) async {
    final batch = _db.batch();
    
    // Buat data withdraw
    batch.set(_db.collection('withdrawals').doc(withdrawal.id), withdrawal.toMap());
    
    // Potong saldo tersedia di wallet user agar tidak double-withdraw
    batch.update(_db.collection('users').doc(withdrawal.sellerId), {
      'balance': FieldValue.increment(-withdrawal.amount),
      'updated_at': Timestamp.fromDate(DateTime.now()),
    });
    
    await batch.commit();

    await addNotification(
      userId: withdrawal.sellerId,
      title: 'Pengajuan Penarikan Saldo',
      message: 'Pengajuan withdraw sebesar Rp ${withdrawal.amount.toStringAsFixed(0)} telah diajukan dan sedang diproses admin.',
    );
  }

  // Mendapatkan penarikan dari penjual tertentu
  Stream<List<WithdrawalModel>> streamSellerWithdrawals(String sellerId) {
    return _db.collection('withdrawals')
        .where('seller_id', isEqualTo: sellerId)
        .snapshots()
        .map((snapshot) {
            final list = snapshot.docs.map((doc) => WithdrawalModel.fromMap(doc.data(), doc.id)).toList();
            list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
            return list;
        });
  }

  // Mendapatkan semua penarikan dana (untuk admin)
  Stream<List<WithdrawalModel>> streamAllWithdrawals() {
    return _db.collection('withdrawals').orderBy('created_at', descending: true).snapshots().map((snapshot) =>
        snapshot.docs.map((doc) => WithdrawalModel.fromMap(doc.data(), doc.id)).toList());
  }

  // Memperbarui status penarikan (oleh admin)
  Future<void> updateWithdrawalStatus(String withdrawalId, String newStatus) async {
    final now = DateTime.now();
    
    final wdDoc = await _db.collection('withdrawals').doc(withdrawalId).get();
    if (!wdDoc.exists) return;
    final withdrawal = WithdrawalModel.fromMap(wdDoc.data()!, wdDoc.id);

    final batch = _db.batch();
    
    batch.update(_db.collection('withdrawals').doc(withdrawalId), {
      'status': newStatus,
      'updated_at': Timestamp.fromDate(now),
    });

    // Jika ditolak, kembalikan saldo ke balance penjual
    if (newStatus == 'rejected') {
      batch.update(_db.collection('users').doc(withdrawal.sellerId), {
        'balance': FieldValue.increment(withdrawal.amount),
        'updated_at': Timestamp.fromDate(now),
      });
    }

    await batch.commit();

    // Notifikasi
    await addNotification(
      userId: withdrawal.sellerId,
      title: newStatus == 'approved' || newStatus == 'paid' ? 'Penarikan Dana Berhasil' : 'Penarikan Dana Ditolak',
      message: newStatus == 'approved' || newStatus == 'paid' 
          ? 'Selamat! Penarikan dana Anda sebesar Rp ${withdrawal.amount.toStringAsFixed(0)} telah disetujui admin dan ditransfer.'
          : 'Maaf, penarikan dana Anda sebesar Rp ${withdrawal.amount.toStringAsFixed(0)} ditolak oleh admin dan dana dikembalikan ke saldo.',
    );
  }
}
