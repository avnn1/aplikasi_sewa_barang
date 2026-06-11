import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import '../models/seller_profile_model.dart';

class FirebaseAuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Stream Auth State
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Ambil UID user saat ini
  String? get currentUid => _auth.currentUser?.uid;

  // Ambil data user saat ini dari Firestore
  Future<UserModel?> getCurrentUserData() async {
    final uid = currentUid;
    if (uid == null) return null;
    
    final doc = await _db.collection('users').doc(uid).get();
    if (!doc.exists) return null;
    
    return UserModel.fromMap(doc.data()!, doc.id);
  }

  // Register Customer
  Future<UserModel> registerCustomer({
    required String name,
    required String email,
    required String password,
    required String phone,
  }) async {
    // 1. Buat Auth User
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    
    final uid = credential.user!.uid;
    final now = DateTime.now();

    // 2. Buat User Model
    final newUser = UserModel(
      id: uid,
      name: name,
      email: email,
      phone: phone,
      role: 'customer',
      status: 'active', // Akun customer langsung aktif
      createdAt: now,
      updatedAt: now,
    );

    // 3. Simpan ke Firestore
    await _db.collection('users').doc(uid).set(newUser.toMap());

    // 4. Tambah notifikasi pendaftaran berhasil
    await _db.collection('notifications').add({
      'user_id': uid,
      'title': 'Registrasi Berhasil',
      'message': 'Selamat datang di SewaBarang! Akun Anda telah aktif sebagai Customer.',
      'is_read': false,
      'created_at': Timestamp.fromDate(now),
      'updated_at': Timestamp.fromDate(now),
    });

    return newUser;
  }

  // Register Seller
  Future<UserModel> registerSeller({
    required String name,
    required String email,
    required String password,
    required String phone,
    required String storeName,
    required String storeDescription,
    required String address,
    required String bankName,
    required String bankAccountNumber,
    required String bankAccountHolder,
  }) async {
    // 1. Buat Auth User
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    
    final uid = credential.user!.uid;
    final now = DateTime.now();

    // 2. Buat User Model (Status pending menunggu verifikasi admin)
    final newUser = UserModel(
      id: uid,
      name: name,
      email: email,
      phone: phone,
      role: 'seller',
      status: 'pending', // Menunggu verifikasi admin
      createdAt: now,
      updatedAt: now,
    );

    // 3. Buat Seller Profile Model
    final newProfile = SellerProfileModel(
      id: uid,
      userId: uid,
      storeName: storeName,
      storeDescription: storeDescription,
      address: address,
      bankName: bankName,
      bankAccountNumber: bankAccountNumber,
      bankAccountHolder: bankAccountHolder,
      verificationStatus: 'pending',
      createdAt: now,
      updatedAt: now,
    );

    // 4. Tulis ke Firestore (gunakan Batch)
    final batch = _db.batch();
    batch.set(_db.collection('users').doc(uid), newUser.toMap());
    batch.set(_db.collection('seller_profiles').doc(uid), newProfile.toMap());
    await batch.commit();

    // 5. Tambah notifikasi pendaftaran berhasil
    await _db.collection('notifications').add({
      'user_id': uid,
      'title': 'Registrasi Menunggu Verifikasi',
      'message': 'Akun Penjual Anda berhasil dibuat. Silakan tunggu verifikasi admin sebelum menyewakan barang.',
      'is_read': false,
      'created_at': Timestamp.fromDate(now),
      'updated_at': Timestamp.fromDate(now),
    });

    return newUser;
  }

  // Login
  Future<UserModel> signIn({
    required String email,
    required String password,
  }) async {
    // Sign in ke Firebase Auth
    final credential = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    
    final uid = credential.user!.uid;
    
    // Ambil data user dari Firestore
    final doc = await _db.collection('users').doc(uid).get();
    if (!doc.exists) {
      throw Exception('Data user tidak ditemukan di database.');
    }
    
    final user = UserModel.fromMap(doc.data()!, doc.id);
    
    // Cek status keaktifan user
    if (user.status == 'inactive') {
      await _auth.signOut();
      throw Exception('Akun Anda dinonaktifkan oleh Admin.');
    } else if (user.status == 'rejected') {
      await _auth.signOut();
      throw Exception('Pendaftaran akun Anda ditolak oleh Admin.');
    }
    
    return user;
  }

  // Logout
  Future<void> signOut() async {
    await _auth.signOut();
  }
}
