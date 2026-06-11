import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/seller_provider.dart';
import '../../providers/customer_provider.dart';
import '../auth/login_view.dart';
import '../admin/admin_dashboard.dart';
import '../seller/seller_dashboard.dart';
import '../customer/customer_home.dart';
import 'premium_widgets.dart';

class AppNavigationHelper extends StatelessWidget {
  const AppNavigationHelper({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    // 1. Sedang memuat sesi auth
    if (authProvider.isLoading) {
      return const PremiumLoadingPage(message: 'Memulihkan sesi Anda...');
    }

    // 2. Belum login, arahkan ke Login
    if (!authProvider.isLoggedIn) {
      return const LoginView();
    }

    final user = authProvider.currentUser!;

    // 3. User dinonaktifkan (Keamanan - Rule 11)
    if (user.status == 'inactive') {
      return const AccountStatusBlockedPage(
        title: 'Akun Dinonaktifkan',
        message: 'Maaf, akun Anda telah dinonaktifkan oleh Admin. Silakan hubungi pusat bantuan.',
      );
    }
    
    if (user.status == 'rejected') {
      return const AccountStatusBlockedPage(
        title: 'Pendaftaran Ditolak',
        message: 'Pendaftaran akun Anda ditolak oleh Admin platform.',
      );
    }

    // 4. Sinkronisasi UID ke Seller / Customer provider secara aman
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (user.role == 'seller') {
        Provider.of<SellerProvider>(context, listen: false).setSellerId(user.id);
      } else if (user.role == 'customer') {
        Provider.of<CustomerProvider>(context, listen: false).setCustomerId(user.id);
      }
    });

    // 5. Routing berbasis Role (Otorisasi - Rule 2)
    switch (user.role) {
      case 'admin':
        return const AdminDashboard();
      case 'seller':
        return const SellerDashboard();
      case 'customer':
      default:
        return const CustomerHome();
    }
  }
}

// Halaman Loading Kelas Premium
class PremiumLoadingPage extends StatelessWidget {
  final String message;

  const PremiumLoadingPage({super.key, this.message = 'Memuat data...'});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PremiumColors.background,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.grey.shade300, width: 1.5),
              ),
              child: const CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(PremiumColors.primary),
                strokeWidth: 3,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              message,
              style: const TextStyle(
                color: PremiumColors.textDark, // Warna gelap untuk Light Theme
                fontSize: 16,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Halaman Khusus Jika Akun Diblokir/Ditolak
class AccountStatusBlockedPage extends StatelessWidget {
  final String title;
  final String message;

  const AccountStatusBlockedPage({
    super.key,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    return Scaffold(
      backgroundColor: PremiumColors.background,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: PremiumCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.lock_person_rounded,
                  color: PremiumColors.danger,
                  size: 64,
                ),
                const SizedBox(height: 20),
                Text(
                  title,
                  style: const TextStyle(
                    color: PremiumColors.textDark, // Hitam di tema terang
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: PremiumColors.textMuted,
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 24),
                PremiumButton(
                  text: 'Keluar Akun',
                  onPressed: () async {
                    await authProvider.logout();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
