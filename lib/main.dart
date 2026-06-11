import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';

// Import Providers
import 'providers/auth_provider.dart';
import 'providers/admin_provider.dart';
import 'providers/seller_provider.dart';
import 'providers/customer_provider.dart';

// Import Views & Helpers
import 'views/shared/navigation_helper.dart';
import 'views/shared/premium_widgets.dart';

/// Fungsi untuk membuat akun Admin default jika belum ada
Future<void> seedAdmin() async {
  const email = 'admin@gmail.com';
  const password = '12345678';

  try {
    // Coba login dulu, kalau berhasil berarti akun sudah ada
    final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    
    // Pastikan dokumen user di Firestore juga ada
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(credential.user!.uid)
        .get();
    
    if (!doc.exists) {
      final now = DateTime.now();
      await FirebaseFirestore.instance
          .collection('users')
          .doc(credential.user!.uid)
          .set({
        'name': 'Administrator',
        'email': email,
        'phone': '000000000',
        'role': 'admin',
        'status': 'active',
        'balance': 0,
        'created_at': Timestamp.fromDate(now),
        'updated_at': Timestamp.fromDate(now),
      });
    }

    // Logout setelah seed agar user bisa login manual
    await FirebaseAuth.instance.signOut();
    debugPrint('✅ Akun Admin sudah ada.');
  } on FirebaseAuthException catch (e) {
    if (e.code == 'user-not-found' || e.code == 'invalid-credential') {
      // Akun belum ada, buat baru
      try {
        final credential = await FirebaseAuth.instance
            .createUserWithEmailAndPassword(email: email, password: password);
        
        final now = DateTime.now();
        await FirebaseFirestore.instance
            .collection('users')
            .doc(credential.user!.uid)
            .set({
          'name': 'Administrator',
          'email': email,
          'phone': '000000000',
          'role': 'admin',
          'status': 'active',
          'balance': 0,
          'created_at': Timestamp.fromDate(now),
          'updated_at': Timestamp.fromDate(now),
        });

        await FirebaseAuth.instance.signOut();
        debugPrint('✅ Akun Admin berhasil dibuat: $email / $password');
      } catch (createError) {
        debugPrint('❌ Gagal membuat akun admin: $createError');
      }
    } else {
      debugPrint('❌ Error seed admin: ${e.message}');
    }
  } catch (e) {
    debugPrint('❌ Error seed admin: $e');
  }
}

/// Fungsi untuk membuat kategori default jika belum ada
Future<void> seedCategories() async {
  try {
    final snapshot = await FirebaseFirestore.instance.collection('categories').limit(1).get();
    if (snapshot.docs.isEmpty) {
      final now = DateTime.now();
      final defaultCategories = [
        {'name': 'Kamera & Lensa', 'description': 'Peralatan fotografi dan videografi'},
        {'name': 'Alat Kemah & Outdoor', 'description': 'Peralatan camping, mendaki, dan aktivitas luar ruangan'},
        {'name': 'Pakaian & Kostum', 'description': 'Pakaian formal, kostum, dan pakaian adat'},
        {'name': 'Elektronik & Gadget', 'description': 'Laptop, tablet, proyektor, dan gadget lainnya'},
        {'name': 'Alat Musik', 'description': 'Gitar, keyboard, dan alat musik lainnya'},
        {'name': 'Otomotif', 'description': 'Mobil, motor, dan sepeda'},
      ];

      for (var cat in defaultCategories) {
        await FirebaseFirestore.instance.collection('categories').add({
          'name': cat['name'],
          'description': cat['description'],
          'created_at': Timestamp.fromDate(now),
          'updated_at': Timestamp.fromDate(now),
        });
      }
      debugPrint('✅ Kategori default berhasil dibuat.');
    } else {
      debugPrint('✅ Kategori sudah ada.');
    }
  } catch (e) {
    debugPrint('❌ Error seed categories: $e');
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Inisialisasi Firebase Core
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Buat akun admin default jika belum ada
  await seedAdmin();
  
  // Buat kategori default jika belum ada
  await seedCategories();

  
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => AdminProvider()),
        ChangeNotifierProvider(create: (_) => SellerProvider()),
        ChangeNotifierProvider(create: (_) => CustomerProvider()),
      ],
      child: const MainApp(),
    ),
  );
}


class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SewaBarang',
      debugShowCheckedModeBanner: false,
      
      // Tema Industrial Light Compact
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: PremiumColors.background,
        primaryColor: PremiumColors.primary,
        colorScheme: ColorScheme.light(
          primary: PremiumColors.primary,
          secondary: PremiumColors.accent,
          surface: PremiumColors.background,
          error: PremiumColors.danger,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: PremiumColors.primary, // Latar gelap untuk AppBar ala industrial
          elevation: 0,
          centerTitle: true,
          titleTextStyle: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
          iconTheme: IconThemeData(color: Colors.white),
        ),
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        ),
      ),
      home: const AppNavigationHelper(),
    );
  }
}
