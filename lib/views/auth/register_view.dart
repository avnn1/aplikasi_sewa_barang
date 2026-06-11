import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../shared/premium_widgets.dart';

class RegisterView extends StatefulWidget {
  const RegisterView({super.key});

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
  final _formKey = GlobalKey<FormState>();
  
  // Controller Umum
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();

  // Controller Khusus Penjual (Seller)
  final _storeNameController = TextEditingController();
  final _storeDescController = TextEditingController();
  final _addressController = TextEditingController();
  final _bankNameController = TextEditingController();
  final _bankNoController = TextEditingController();
  final _bankHolderController = TextEditingController();

  String _selectedRole = 'customer'; // 'customer' atau 'seller'

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    _storeNameController.dispose();
    _storeDescController.dispose();
    _addressController.dispose();
    _bankNameController.dispose();
    _bankNoController.dispose();
    _bankHolderController.dispose();
    super.dispose();
  }

  void _handleRegister() async {
    if (_formKey.currentState!.validate()) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      bool success = false;

      if (_selectedRole == 'customer') {
        success = await authProvider.registerCustomer(
          name: _nameController.text.trim(),
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
          phone: _phoneController.text.trim(),
        );
      } else {
        success = await authProvider.registerSeller(
          name: _nameController.text.trim(),
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
          phone: _phoneController.text.trim(),
          storeName: _storeNameController.text.trim(),
          storeDescription: _storeDescController.text.trim(),
          address: _addressController.text.trim(),
          bankName: _bankNameController.text.trim(),
          bankAccountNumber: _bankNoController.text.trim(),
          bankAccountHolder: _bankHolderController.text.trim(),
        );
      }

      if (!mounted) return;

      if (success) {
        // Tampilkan notifikasi keberhasilan pendaftaran
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: PremiumColors.success,
            content: Text(
              _selectedRole == 'customer' 
                  ? 'Registrasi Berhasil! Selamat datang.'
                  : 'Registrasi Berhasil! Akun Penjual menunggu verifikasi Admin.',
              style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.white),
            ),
          ),
        );
        Navigator.pop(context); // Kembali ke login
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: PremiumColors.danger,
            content: Text(
              authProvider.errorMessage ?? 'Registrasi gagal. Silakan coba kembali.',
              style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.white),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    return Scaffold(
      backgroundColor: PremiumColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: PremiumColors.textDark), // Gelap
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                const Text(
                  'Buat Akun Baru',
                  style: TextStyle(
                    color: PremiumColors.textDark, // Teks Gelap
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Daftarkan diri Anda untuk menyewa atau menawarkan barang',
                  style: TextStyle(
                    color: PremiumColors.textMuted,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 24),

                // Pemilihan Role Premium
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedRole = 'customer'),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            color: _selectedRole == 'customer' 
                                ? PremiumColors.primary 
                                : Colors.white,
                            borderRadius: BorderRadius.circular(8), // Kotak industrial
                            border: Border.all(
                              color: _selectedRole == 'customer' 
                                  ? Colors.transparent 
                                  : Colors.grey.shade300,
                            ),
                          ),
                          child: Center(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.person_outline_rounded,
                                  color: _selectedRole == 'customer' ? Colors.white : PremiumColors.textMuted,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Customer',
                                  style: TextStyle(
                                    color: _selectedRole == 'customer' ? Colors.white : PremiumColors.textMuted,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedRole = 'seller'),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            color: _selectedRole == 'seller' 
                                ? PremiumColors.primary 
                                : Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: _selectedRole == 'seller' 
                                  ? Colors.transparent 
                                  : Colors.grey.shade300,
                            ),
                          ),
                          child: Center(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.storefront_outlined,
                                  color: _selectedRole == 'seller' ? Colors.white : PremiumColors.textMuted,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Penjual',
                                  style: TextStyle(
                                    color: _selectedRole == 'seller' ? Colors.white : PremiumColors.textMuted,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Form Utama
                PremiumCard(
                  child: Column(
                    children: [
                      // Input Nama
                      PremiumTextField(
                        controller: _nameController,
                        label: 'Nama Lengkap',
                        placeholder: 'Masukkan nama lengkap',
                        icon: Icons.person_outline,
                        validator: (value) => value == null || value.isEmpty ? 'Nama tidak boleh kosong.' : null,
                      ),
                      const SizedBox(height: 16),

                      // Input Email
                      PremiumTextField(
                        controller: _emailController,
                        label: 'Email',
                        placeholder: 'Masukkan email aktif',
                        icon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                        validator: (value) {
                          if (value == null || value.isEmpty) return 'Email tidak boleh kosong.';
                          if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
                            return 'Format email tidak valid.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Input Phone
                      PremiumTextField(
                        controller: _phoneController,
                        label: 'Nomor HP',
                        placeholder: 'Contoh: 08123456789',
                        icon: Icons.phone_outlined,
                        keyboardType: TextInputType.phone,
                        validator: (value) => value == null || value.isEmpty ? 'Nomor HP tidak boleh kosong.' : null,
                      ),
                      const SizedBox(height: 16),

                      // Input Sandi
                      PremiumTextField(
                        controller: _passwordController,
                        label: 'Kata Sandi',
                        placeholder: 'Masukkan kata sandi',
                        icon: Icons.lock_outline_rounded,
                        isPassword: true,
                        validator: (value) {
                          if (value == null || value.isEmpty) return 'Sandi tidak boleh kosong.';
                          if (value.length < 6) return 'Sandi minimal 6 karakter.';
                          return null;
                        },
                      ),

                      // Form Dinamis Khusus Penjual (Perluasan Animatif)
                      AnimatedCrossFade(
                        duration: const Duration(milliseconds: 300),
                        crossFadeState: _selectedRole == 'seller' 
                            ? CrossFadeState.showSecond 
                            : CrossFadeState.showFirst,
                        firstChild: const SizedBox.shrink(),
                        secondChild: Padding(
                          padding: const EdgeInsets.only(top: 20.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Divider(color: Colors.grey.shade300, thickness: 1.5), // Terang
                              const SizedBox(height: 12),
                              const Text(
                                'Profil Toko Penjual',
                                style: TextStyle(
                                  color: PremiumColors.accent,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 16),
                              
                              // Nama Toko
                              PremiumTextField(
                                controller: _storeNameController,
                                label: 'Nama Toko',
                                placeholder: 'Contoh: Toko Berkah Sewa',
                                icon: Icons.store_mall_directory_outlined,
                                validator: (value) {
                                  if (_selectedRole == 'seller' && (value == null || value.isEmpty)) {
                                    return 'Nama toko wajib diisi.';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),

                              // Alamat Toko
                              PremiumTextField(
                                controller: _addressController,
                                label: 'Alamat Toko',
                                placeholder: 'Masukkan alamat lengkap toko',
                                icon: Icons.location_on_outlined,
                                maxLines: 2,
                                validator: (value) {
                                  if (_selectedRole == 'seller' && (value == null || value.isEmpty)) {
                                    return 'Alamat wajib diisi.';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),

                              // Deskripsi Toko
                              PremiumTextField(
                                controller: _storeDescController,
                                label: 'Deskripsi Toko',
                                placeholder: 'Jelaskan jenis barang yang Anda sewakan',
                                icon: Icons.description_outlined,
                                maxLines: 2,
                                validator: (value) {
                                  if (_selectedRole == 'seller' && (value == null || value.isEmpty)) {
                                    return 'Deskripsi wajib diisi.';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),

                              // Info Rekening Bank
                              PremiumTextField(
                                controller: _bankNameController,
                                label: 'Nama Bank / E-Wallet',
                                placeholder: 'Contoh: BCA, Mandiri, Gopey',
                                icon: Icons.account_balance_outlined,
                                validator: (value) {
                                  if (_selectedRole == 'seller' && (value == null || value.isEmpty)) {
                                    return 'Nama bank wajib diisi.';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),

                              PremiumTextField(
                                controller: _bankNoController,
                                label: 'Nomor Rekening / Akun',
                                placeholder: 'Masukkan nomor rekening bank',
                                icon: Icons.numbers_outlined,
                                keyboardType: TextInputType.number,
                                validator: (value) {
                                  if (_selectedRole == 'seller' && (value == null || value.isEmpty)) {
                                    return 'Nomor rekening wajib diisi.';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),

                              PremiumTextField(
                                controller: _bankHolderController,
                                label: 'Nama Pemilik Rekening',
                                placeholder: 'Sesuai buku tabungan',
                                icon: Icons.person_pin_outlined,
                                validator: (value) {
                                  if (_selectedRole == 'seller' && (value == null || value.isEmpty)) {
                                    return 'Nama pemilik rekening wajib diisi.';
                                  }
                                  return null;
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),

                      // Tombol Register
                      PremiumButton(
                        text: 'DAFTAR',
                        isLoading: authProvider.isLoading,
                        onPressed: _handleRegister,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
