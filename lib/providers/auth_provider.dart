import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/firebase_auth_service.dart';
import '../models/user_model.dart';
import '../models/seller_profile_model.dart';
import '../services/firestore_service.dart';

class AuthProvider with ChangeNotifier {
  final FirebaseAuthService _authService = FirebaseAuthService();
  final FirestoreService _firestoreService = FirestoreService();

  UserModel? _currentUser;
  SellerProfileModel? _sellerProfile;
  bool _isLoading = false;
  String? _errorMessage;

  UserModel? get currentUser => _currentUser;
  SellerProfileModel? get sellerProfile => _sellerProfile;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isLoggedIn => _currentUser != null;

  AuthProvider() {
    _init();
  }

  // Cek sesi login saat inisialisasi
  void _init() {
    _authService.authStateChanges.listen((User? user) async {
      if (user != null) {
        await loadCurrentUser();
      } else {
        _currentUser = null;
        _sellerProfile = null;
        notifyListeners();
      }
    });
  }

  // Muat data user dan profile (jika seller)
  Future<void> loadCurrentUser() async {
    _setLoading(true);
    _clearError();
    try {
      _currentUser = await _authService.getCurrentUserData();
      if (_currentUser != null && _currentUser!.role == 'seller') {
        _sellerProfile = await _firestoreService.getSellerProfile(_currentUser!.id);
      } else {
        _sellerProfile = null;
      }
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  // Login
  Future<bool> login(String email, String password) async {
    _setLoading(true);
    _clearError();
    try {
      _currentUser = await _authService.signIn(email: email, password: password);
      if (_currentUser!.role == 'seller') {
        _sellerProfile = await _firestoreService.getSellerProfile(_currentUser!.id);
      }
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception:', '').trim();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Register Customer
  Future<bool> registerCustomer({
    required String name,
    required String email,
    required String password,
    required String phone,
  }) async {
    _setLoading(true);
    _clearError();
    try {
      _currentUser = await _authService.registerCustomer(
        name: name,
        email: email,
        password: password,
        phone: phone,
      );
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception:', '').trim();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Register Seller
  Future<bool> registerSeller({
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
    _setLoading(true);
    _clearError();
    try {
      _currentUser = await _authService.registerSeller(
        name: name,
        email: email,
        password: password,
        phone: phone,
        storeName: storeName,
        storeDescription: storeDescription,
        address: address,
        bankName: bankName,
        bankAccountNumber: bankAccountNumber,
        bankAccountHolder: bankAccountHolder,
      );
      _sellerProfile = await _firestoreService.getSellerProfile(_currentUser!.id);
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception:', '').trim();
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // Logout
  Future<void> logout() async {
    _setLoading(true);
    try {
      await _authService.signOut();
      _currentUser = null;
      _sellerProfile = null;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  // Helper State
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
