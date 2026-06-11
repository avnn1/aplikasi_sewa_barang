import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import '../../providers/auth_provider.dart';
import '../../providers/admin_provider.dart';
import '../../models/user_model.dart';
import '../../models/seller_profile_model.dart';
import '../../models/item_model.dart';
import '../../models/category_model.dart';
import '../../models/dispute_model.dart';
import '../../models/withdrawal_model.dart';
import '../shared/premium_widgets.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.currentUser;

    if (user == null) return const SizedBox.shrink();

    final List<Widget> tabs = [
      const AdminOverviewTab(),
      const AdminUsersSellersTab(),
      const AdminItemsCategoriesTab(),
      const AdminDisputesWithdrawalsTab(),
    ];

    return Scaffold(
      backgroundColor: PremiumColors.background,
      body: IndexedStack(
        index: _currentIndex,
        children: tabs,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: PremiumColors.cardBg, // Putih solid
          border: Border(top: BorderSide(color: Colors.grey.shade300, width: 1.0)),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          backgroundColor: Colors.transparent,
          elevation: 0,
          type: BottomNavigationBarType.fixed,
          selectedItemColor: PremiumColors.accent,
          unselectedItemColor: PremiumColors.textMuted,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          unselectedLabelStyle: const TextStyle(fontSize: 12),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.analytics_outlined),
              activeIcon: Icon(Icons.analytics),
              label: 'Overview',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.people_outline_rounded),
              activeIcon: Icon(Icons.people_rounded),
              label: 'Pengguna',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.fact_check_outlined),
              activeIcon: Icon(Icons.fact_check_rounded),
              label: 'Verifikasi',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.gavel_outlined),
              activeIcon: Icon(Icons.gavel_rounded),
              label: 'Resolusi',
            ),
          ],
        ),
      ),
    );
  }
}

// =======================================================
// TAB 1: DASBOR ANALITIK (OVERVIEW)
// =======================================================
class AdminOverviewTab extends StatelessWidget {
  const AdminOverviewTab({super.key});

  @override
  Widget build(BuildContext context) {
    final admin = Provider.of<AdminProvider>(context);
    final auth = Provider.of<AuthProvider>(context);
    final currencyFormat = NumberFormat.currency(locale: 'id', symbol: 'Rp ', decimalDigits: 0);

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async {
          admin.startListening();
          await auth.loadCurrentUser();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Admin - Gradient Biru
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  gradient: PremiumColors.primaryGradient,
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Dasbor Administrator',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Selamat bekerja, ${auth.currentUser?.name} (Admin)',
                          style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 13),
                        ),
                      ],
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.logout_rounded, color: Colors.white),
                        onPressed: () async {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              backgroundColor: PremiumColors.cardBg,
                              title: const Text('Keluar Aplikasi', style: TextStyle(color: PremiumColors.textDark)),
                              content: const Text('Apakah Anda yakin ingin keluar dari sesi Admin?', style: TextStyle(color: PremiumColors.textMuted)),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context, false),
                                  child: const Text('Batal', style: TextStyle(color: PremiumColors.textMuted)),
                                ),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(backgroundColor: PremiumColors.danger),
                                  onPressed: () => Navigator.pop(context, true),
                                  child: const Text('Keluar', style: TextStyle(color: Colors.white)),
                                ),
                              ],
                            ),
                          );
                          if (confirm == true) {
                            await auth.logout();
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),


              // Total Earnings Platform
              PremiumCard(
                padding: const EdgeInsets.all(20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.monetization_on_rounded, color: PremiumColors.primary, size: 20),
                              SizedBox(width: 8),
                              Text(
                                'TOTAL KEUNTUNGAN PLATFORM',
                                style: TextStyle(
                                  color: PremiumColors.textMuted,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            currencyFormat.format(admin.totalPlatformEarnings),
                            style: const TextStyle(
                              color: PremiumColors.primary,
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Akumulasi 10% komisi dari seluruh sewa barang selesai',
                            style: TextStyle(color: PremiumColors.textMuted, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Grid Ringkasan Data Platform
              Row(
                children: [
                  Expanded(
                    child: _buildOverviewGridCard(
                      icon: Icons.group_rounded,
                      title: 'Total Users',
                      value: '${admin.totalUsersCount} User',
                      subtitle: '${admin.sellersCount} Seller | ${admin.customersCount} Cust',
                      iconColor: PremiumColors.accent,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: _buildOverviewGridCard(
                      icon: Icons.warning_amber_rounded,
                      title: 'Masalah/Dispute',
                      value: '${admin.troubledRentalsCount} Kasus',
                      subtitle: 'Sengketa & Keterlambatan',
                      iconColor: PremiumColors.warning,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _buildOverviewGridCard(
                      icon: Icons.inventory_2_outlined,
                      title: 'Total Barang',
                      value: '${admin.itemsCount} Produk',
                      subtitle: 'Barang aktif platform',
                      iconColor: PremiumColors.primary,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: _buildOverviewGridCard(
                      icon: Icons.receipt_long_outlined,
                      title: 'Total Persewaan',
                      value: '${admin.rentalsCount} Transaksi',
                      subtitle: 'Seluruh riwayat sewa',
                      iconColor: Colors.purpleAccent,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Atur Persentase Komisi Platform
              const Text(
                'Pengaturan Komisi Platform',
                style: TextStyle(color: PremiumColors.textDark, fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              PremiumCard(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Persentase Komisi Sewa',
                            style: TextStyle(color: PremiumColors.textDark, fontSize: 14, fontWeight: FontWeight.bold),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Potongan dari subtotal transaksi sewa yang selesai',
                            style: TextStyle(color: PremiumColors.textMuted, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      children: [
                        Text(
                          '${admin.platformCommissionPercentage.toStringAsFixed(0)}%',
                          style: const TextStyle(color: PremiumColors.accent, fontSize: 20, fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.edit_road_rounded, color: PremiumColors.accent),
                          onPressed: () {
                            final controller = TextEditingController(text: admin.platformCommissionPercentage.toStringAsFixed(0));
                            showDialog(
                              context: context,
                              builder: (context) => AlertDialog(
                                backgroundColor: PremiumColors.cardBg,
                                title: const Text('Ubah Komisi Platform', style: TextStyle(color: PremiumColors.textDark)),
                                content: PremiumTextField(
                                  controller: controller,
                                  label: 'Persentase Komisi (%)',
                                  placeholder: '10',
                                  icon: Icons.percent_rounded,
                                  keyboardType: TextInputType.number,
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: const Text('Batal', style: TextStyle(color: PremiumColors.textMuted)),
                                  ),
                                  ElevatedButton(
                                    onPressed: () async {
                                      final percentage = double.tryParse(controller.text.trim());
                                      if (percentage != null && percentage >= 0 && percentage <= 100) {
                                        await admin.updatePlatformCommission(percentage);
                                        Navigator.pop(context);
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(backgroundColor: PremiumColors.success, content: Text('Komisi platform berhasil diperbarui!')),
                                        );
                                      } else {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(backgroundColor: PremiumColors.danger, content: Text('Nilai persentase tidak valid (0-100)')),
                                        );
                                      }
                                    },
                                    child: const Text('Simpan'),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOverviewGridCard({
    required IconData icon,
    required String title,
    required String value,
    required String subtitle,
    required Color iconColor,
  }) {
    return PremiumCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(child: Icon(icon, color: iconColor, size: 22)),
          ),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(color: PremiumColors.textMuted, fontSize: 11, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(color: PremiumColors.textDark, fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(color: PremiumColors.textMuted, fontSize: 10),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

// =======================================================
// TAB 2: KELOLA USER & SELLER (USERS & SELLERS)
// =======================================================
class AdminUsersSellersTab extends StatefulWidget {
  const AdminUsersSellersTab({super.key});

  @override
  State<AdminUsersSellersTab> createState() => _AdminUsersSellersTabState();
}

class _AdminUsersSellersTabState extends State<AdminUsersSellersTab> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final admin = Provider.of<AdminProvider>(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Kelola Pengguna',
              style: TextStyle(color: PremiumColors.textDark, fontSize: 22, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            const Text(
              'Aktifkan/nonaktifkan user, serta verifikasi profil toko penjual.',
              style: TextStyle(color: PremiumColors.textMuted, fontSize: 13),
            ),
            const SizedBox(height: 20),

            // Tab Bar Custom
            TabBar(
              controller: _tabController,
              indicatorColor: PremiumColors.accent,
              labelColor: PremiumColors.textDark, // Teks Gelap
              unselectedLabelColor: PremiumColors.textMuted,
              labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              tabs: [
                Tab(text: 'Semua User (${admin.users.length})'),
                Tab(text: 'Toko Penjual (${admin.sellerProfiles.length})'),
              ],
            ),
            const SizedBox(height: 16),

            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  // Subtab 1: Semua User
                  _buildAllUsersList(admin),
                  
                  // Subtab 2: Toko Penjual
                  _buildSellersList(admin),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAllUsersList(AdminProvider admin) {
    if (admin.users.isEmpty) {
      return const Center(child: Text('Belum ada pengguna terdaftar.', style: TextStyle(color: PremiumColors.textMuted)));
    }

    return ListView.builder(
      itemCount: admin.users.length,
      itemBuilder: (context, index) {
        final user = admin.users[index];
        final isActive = user.status == 'active';

        return Padding(
          padding: const EdgeInsets.only(bottom: 12.0),
          child: PremiumCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100, // Abu terang
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    user.role == 'admin'
                        ? Icons.admin_panel_settings_rounded
                        : user.role == 'seller'
                            ? Icons.storefront_rounded
                            : Icons.person_rounded,
                    color: user.role == 'admin'
                        ? PremiumColors.accent
                        : user.role == 'seller'
                            ? PremiumColors.primary
                            : Colors.grey, // Icon Abu
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name,
                        style: const TextStyle(color: PremiumColors.textDark, fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'Role: ${user.role.toUpperCase()} | HP: ${user.phone}',
                        style: const TextStyle(color: PremiumColors.textMuted, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                
                // Switch Status Aktif / Blokir (Security Rule 11)
                if (user.role != 'admin') ...[
                  Row(
                    children: [
                      Text(
                        isActive ? 'Aktif' : 'Nonaktif',
                        style: TextStyle(
                          color: isActive ? PremiumColors.success : PremiumColors.danger,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Switch(
                        activeColor: PremiumColors.success,
                        inactiveThumbColor: PremiumColors.danger,
                        inactiveTrackColor: PremiumColors.danger.withOpacity(0.2),
                        value: isActive,
                        onChanged: (val) async {
                          final newStatus = val ? 'active' : 'inactive';
                          await admin.updateUserStatus(user.id, newStatus);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: val ? PremiumColors.success : PremiumColors.danger,
                              content: Text('Status pengguna "${user.name}" diubah menjadi: $newStatus.'),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSellersList(AdminProvider admin) {
    if (admin.sellerProfiles.isEmpty) {
      return const Center(child: Text('Belum ada pendaftaran penjual.', style: TextStyle(color: PremiumColors.textMuted)));
    }

    return ListView.builder(
      itemCount: admin.sellerProfiles.length,
      itemBuilder: (context, index) {
        final profile = admin.sellerProfiles[index];
        
        return Padding(
          padding: const EdgeInsets.only(bottom: 12.0),
          child: PremiumCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      profile.storeName,
                      style: const TextStyle(color: PremiumColors.textDark, fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                    StatusBadge(status: profile.verificationStatus),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Deskripsi: ${profile.storeDescription}',
                  style: const TextStyle(color: PremiumColors.textMuted, fontSize: 12),
                ),
                Text(
                  'Alamat Toko: ${profile.address}',
                  style: const TextStyle(color: PremiumColors.textMuted, fontSize: 12),
                ),
                Divider(color: Colors.grey.shade300, height: 16),
                Text(
                  'Bank: ${profile.bankName} - ${profile.bankAccountNumber} (a.n. ${profile.bankAccountHolder})',
                  style: const TextStyle(color: PremiumColors.accent, fontSize: 12, fontWeight: FontWeight.w600),
                ),
                
                // Tombol Verifikasi Akun Penjual (Security & Admin Approval Flow)
                if (profile.verificationStatus == 'pending') ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: PremiumButton(
                          text: 'Tolak',
                          onPressed: () async {
                            await admin.verifySeller(profile.id, 'rejected');
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(backgroundColor: PremiumColors.danger, content: Text('Akun Penjual ditolak.')),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: PremiumButton(
                          text: 'Setujui Toko',
                          onPressed: () async {
                            await admin.verifySeller(profile.id, 'approved');
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(backgroundColor: PremiumColors.success, content: Text('Toko Penjual disetujui!')),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

// =======================================================
// TAB 3: VERIFIKASI BARANG & KELOLA KATEGORI (ITEMS & CATEGORIES)
// =======================================================
class AdminItemsCategoriesTab extends StatefulWidget {
  const AdminItemsCategoriesTab({super.key});

  @override
  State<AdminItemsCategoriesTab> createState() => _AdminItemsCategoriesTabState();
}

class _AdminItemsCategoriesTabState extends State<AdminItemsCategoriesTab> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _catNameController = TextEditingController();
  final _catDescController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _catNameController.dispose();
    _catDescController.dispose();
    super.dispose();
  }

  void _showAddCategoryDialog(AdminProvider admin, {CategoryModel? category}) {
    if (category != null) {
      _catNameController.text = category.name;
      _catDescController.text = category.description;
    } else {
      _catNameController.clear();
      _catDescController.clear();
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: PremiumColors.cardBg,
        title: Text(category != null ? 'Ubah Kategori' : 'Tambah Kategori', style: const TextStyle(color: PremiumColors.textDark)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PremiumTextField(
              controller: _catNameController,
              label: 'Nama Kategori',
              placeholder: 'Contoh: Elektronik',
              icon: Icons.category_rounded,
            ),
            const SizedBox(height: 12),
            PremiumTextField(
              controller: _catDescController,
              label: 'Deskripsi Kategori',
              placeholder: 'Deskripsi singkat...',
              icon: Icons.description_rounded,
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal', style: TextStyle(color: PremiumColors.textMuted)),
          ),
          ElevatedButton(
            onPressed: () async {
              if (_catNameController.text.isEmpty) return;
              if (category == null) {
                await admin.addCategory(_catNameController.text.trim(), _catDescController.text.trim());
              } else {
                await admin.updateCategory(category.id, _catNameController.text.trim(), _catDescController.text.trim());
              }
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(backgroundColor: PremiumColors.success, content: Text('Kategori berhasil disimpan!')),
              );
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _showRejectItemDialog(AdminProvider admin, ItemModel item) {
    final reasonController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: PremiumColors.cardBg,
        title: const Text('Tolak Barang Baru', style: TextStyle(color: PremiumColors.textDark)),
        content: PremiumTextField(
          controller: reasonController,
          label: 'Alasan Penolakan',
          placeholder: 'Tulis alasan penolakan secara detail...',
          icon: Icons.gavel_rounded,
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal', style: TextStyle(color: PremiumColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: PremiumColors.danger),
            onPressed: () async {
              if (reasonController.text.isEmpty) return;
              await admin.verifyItem(item.id, 'rejected', rejectionReason: reasonController.text.trim());
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(backgroundColor: PremiumColors.danger, content: Text('Barang berhasil ditolak.')),
              );
            },
            child: const Text('Tolak Barang', style: TextStyle(color: PremiumColors.textDark)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final admin = Provider.of<AdminProvider>(context);
    final pendingItems = admin.allItems.where((i) => i.status == 'pending_review').toList();
    final currencyFormat = NumberFormat.currency(locale: 'id', symbol: 'Rp ', decimalDigits: 0);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Verifikasi & Kategori',
                  style: TextStyle(color: PremiumColors.textDark, fontSize: 22, fontWeight: FontWeight.w900),
                ),
                IconButton(
                  icon: const Icon(Icons.add_box_rounded, color: PremiumColors.accent, size: 28),
                  onPressed: () => _showAddCategoryDialog(admin),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Setujui barang yang baru diunggah & kelola opsi kategori.',
              style: TextStyle(color: PremiumColors.textMuted, fontSize: 13),
            ),
            const SizedBox(height: 20),

            TabBar(
              controller: _tabController,
              indicatorColor: PremiumColors.accent,
              labelColor: Colors.white,
              unselectedLabelColor: PremiumColors.textMuted,
              labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              tabs: [
                Tab(text: 'Verifikasi Barang (${pendingItems.length})'),
                Tab(text: 'Daftar Kategori (${admin.categories.length})'),
              ],
            ),
            const SizedBox(height: 16),

            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  // Subtab 1: Verifikasi Barang
                  pendingItems.isEmpty
                      ? const Center(child: Text('Tidak ada pengajuan barang baru.', style: TextStyle(color: PremiumColors.textMuted)))
                      : ListView.builder(
                          itemCount: pendingItems.length,
                          itemBuilder: (context, index) {
                            final item = pendingItems[index];
                            
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 14.0),
                              child: PremiumCard(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          width: 60,
                                          height: 60,
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(12),
                                            image: DecorationImage(
                                              image: item.imageUrls.first.startsWith('data:image')
                                                  ? MemoryImage(base64Decode(item.imageUrls.first.split(',').last)) as ImageProvider
                                                  : NetworkImage(item.imageUrls.first),
                                              fit: BoxFit.cover,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                item.name,
                                                style: const TextStyle(color: PremiumColors.textDark, fontSize: 14, fontWeight: FontWeight.bold),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              Text(
                                                'Tarif: ${currencyFormat.format(item.pricePerDay)}/hari',
                                                style: const TextStyle(color: PremiumColors.textMuted, fontSize: 12),
                                              ),
                                              Text(
                                                'Jaminan: ${currencyFormat.format(item.depositAmount)} | Stok: ${item.stock}',
                                                style: const TextStyle(color: PremiumColors.textMuted, fontSize: 11),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      'Deskripsi: ${item.description}',
                                      style: const TextStyle(color: PremiumColors.textMuted, fontSize: 12),
                                    ),
                                    Text(
                                      'Persyaratan: ${item.rentalRules}',
                                      style: const TextStyle(color: PremiumColors.warning, fontSize: 11, fontWeight: FontWeight.bold),
                                    ),
                                    const Divider(color: Colors.grey, height: 16),
                                    
                                    // Aksi Verifikasi Barang
                                    Row(
                                      children: [
                                        Expanded(
                                          child: PremiumButton(
                                            text: 'Tolak',
                                            onPressed: () => _showRejectItemDialog(admin, item),
                                          ),
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: PremiumButton(
                                            text: 'Setujui Barang',
                                            onPressed: () async {
                                              await admin.verifyItem(item.id, 'active');
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                const SnackBar(backgroundColor: PremiumColors.success, content: Text('Barang disetujui & dipublikasikan!')),
                                              );
                                            },
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                  
                  // Subtab 2: Daftar Kategori
                  admin.categories.isEmpty
                      ? const Center(child: Text('Belum ada kategori.', style: TextStyle(color: PremiumColors.textMuted)))
                      : ListView.builder(
                          itemCount: admin.categories.length,
                          itemBuilder: (context, index) {
                            final cat = admin.categories[index];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12.0),
                              child: PremiumCard(
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  children: [
                                    const Icon(Icons.category_rounded, color: PremiumColors.accent, size: 24),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            cat.name,
                                            style: const TextStyle(color: PremiumColors.textDark, fontSize: 14, fontWeight: FontWeight.bold),
                                          ),
                                          Text(
                                            cat.description,
                                            style: const TextStyle(color: PremiumColors.textMuted, fontSize: 12),
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.edit_note_rounded, color: PremiumColors.primary),
                                      onPressed: () => _showAddCategoryDialog(admin, category: cat),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_sweep_rounded, color: PremiumColors.danger),
                                      onPressed: () async {
                                        final confirm = await showDialog<bool>(
                                          context: context,
                                          builder: (context) => AlertDialog(
                                            backgroundColor: PremiumColors.cardBg,
                                            title: const Text('Hapus Kategori', style: TextStyle(color: PremiumColors.textDark)),
                                            content: const Text('Apakah Anda yakin ingin menghapus kategori barang ini?', style: TextStyle(color: PremiumColors.textMuted)),
                                            actions: [
                                              TextButton(
                                                onPressed: () => Navigator.pop(context, false),
                                                child: const Text('Batal', style: TextStyle(color: PremiumColors.textMuted)),
                                              ),
                                              ElevatedButton(
                                                style: ElevatedButton.styleFrom(backgroundColor: PremiumColors.danger),
                                                onPressed: () => Navigator.pop(context, true),
                                                child: const Text('Hapus', style: TextStyle(color: PremiumColors.textDark)),
                                              ),
                                            ],
                                          ),
                                        );
                                        if (confirm == true) {
                                          await admin.deleteCategory(cat.id);
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            const SnackBar(backgroundColor: PremiumColors.success, content: Text('Kategori berhasil dihapus!')),
                                          );
                                        }
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =======================================================
// TAB 4: RESOLUSI SENGKETA & WITHDRAWALS (DISPUTES & WITHDRAWALS)
// =======================================================
class AdminDisputesWithdrawalsTab extends StatefulWidget {
  const AdminDisputesWithdrawalsTab({super.key});

  @override
  State<AdminDisputesWithdrawalsTab> createState() => _AdminDisputesWithdrawalsTabState();
}

class _AdminDisputesWithdrawalsTabState extends State<AdminDisputesWithdrawalsTab> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showDisputeResolveDialog(AdminProvider admin, DisputeModel dispute) {
    final decisionController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: PremiumColors.cardBg,
        title: const Text('Resolusi Sengketa (Dispute)', style: TextStyle(color: PremiumColors.textDark)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Tinjau pengaduan dispute. Anda dapat memilih keputusan pengembalian dana seutuhnya (Refund) ke Customer, atau menyalurkan sewa ke Penjual (Selesaikan).',
              style: TextStyle(color: PremiumColors.textMuted, fontSize: 12, height: 1.4),
            ),
            const SizedBox(height: 16),
            PremiumTextField(
              controller: decisionController,
              label: 'Catatan Keputusan Final',
              placeholder: 'Masukkan detail kompensasi / pembagian dana...',
              icon: Icons.gavel_rounded,
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal', style: TextStyle(color: PremiumColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: PremiumColors.danger),
            onPressed: () async {
              if (decisionController.text.isEmpty) return;
              await admin.resolveDispute(dispute.id, 'REFUND: ${decisionController.text.trim()}', 'refunded');
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(backgroundColor: PremiumColors.success, content: Text('Sengketa ditutup dengan pengembalian dana (Refund).')),
              );
            },
            child: const Text('Refund Customer', style: TextStyle(color: PremiumColors.textDark)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: PremiumColors.accent),
            onPressed: () async {
              if (decisionController.text.isEmpty) return;
              await admin.resolveDispute(dispute.id, 'SELESAIKAN: ${decisionController.text.trim()}', 'completed');
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(backgroundColor: PremiumColors.success, content: Text('Sengketa ditutup dengan pembayaran disalurkan ke Penjual.')),
              );
            },
            child: const Text('Bayar Penjual', style: TextStyle(color: PremiumColors.textDark)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final admin = Provider.of<AdminProvider>(context);
    final currencyFormat = NumberFormat.currency(locale: 'id', symbol: 'Rp ', decimalDigits: 0);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Resolusi Kasus & Keuangan',
              style: TextStyle(color: PremiumColors.textDark, fontSize: 22, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            const Text(
              'Selesaikan sengketa transaksi dispute & setujui penarikan saldo (Withdrawal).',
              style: TextStyle(color: PremiumColors.textMuted, fontSize: 13),
            ),
            const SizedBox(height: 20),

            TabBar(
              controller: _tabController,
              indicatorColor: PremiumColors.accent,
              labelColor: PremiumColors.textDark,
              unselectedLabelColor: PremiumColors.textMuted,
              labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              tabs: [
                Tab(text: 'Dispute Komplain (${admin.disputes.length})'),
                Tab(text: 'Withdrawals (${admin.allWithdrawals.length})'),
              ],
            ),
            const SizedBox(height: 16),

            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  // Subtab 1: Disputes
                  admin.disputes.isEmpty
                      ? const Center(child: Text('Tidak ada sengketa aktif.', style: TextStyle(color: PremiumColors.textMuted)))
                      : ListView.builder(
                          itemCount: admin.disputes.length,
                          itemBuilder: (context, index) {
                            final dispute = admin.disputes[index];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12.0),
                              child: PremiumCard(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'Sengketa Sewa #${dispute.rentalId.substring(0,5).toUpperCase()}',
                                          style: const TextStyle(color: PremiumColors.textDark, fontSize: 14, fontWeight: FontWeight.bold),
                                        ),
                                        StatusBadge(status: dispute.status),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text('Keluhan: ${dispute.reason}', style: const TextStyle(color: PremiumColors.warning, fontSize: 12, fontWeight: FontWeight.bold)),
                                    Text('Keterangan: ${dispute.description}', style: const TextStyle(color: PremiumColors.textMuted, fontSize: 12)),
                                    
                                    if (dispute.status == 'open' || dispute.status == 'reviewing') ...[
                                      Divider(color: Colors.grey.shade300, height: 20),
                                      PremiumButton(
                                        text: 'TINJAU & BERIKAN KEPUTUSAN',
                                        onPressed: () => _showDisputeResolveDialog(admin, dispute),
                                      ),
                                    ] else ...[
                                      Divider(color: Colors.grey.shade300, height: 20),
                                      Text(
                                        'Keputusan Admin: ${dispute.adminDecision ?? "Belum diputuskan"}',
                                        style: const TextStyle(color: PremiumColors.accent, fontSize: 12, fontWeight: FontWeight.bold),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          },
                        ),

                  // Subtab 2: Withdrawals
                  admin.allWithdrawals.isEmpty
                      ? const Center(child: Text('Tidak ada riwayat penarikan.', style: TextStyle(color: PremiumColors.textMuted)))
                      : ListView.builder(
                          itemCount: admin.allWithdrawals.length,
                          itemBuilder: (context, index) {
                            final wd = admin.allWithdrawals[index];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12.0),
                              child: PremiumCard(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          currencyFormat.format(wd.amount),
                                          style: const TextStyle(color: PremiumColors.textDark, fontSize: 16, fontWeight: FontWeight.bold),
                                        ),
                                        StatusBadge(status: wd.status),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text('Bank: ${wd.bankName} - No Rek: ${wd.bankAccountNumber}', style: const TextStyle(color: PremiumColors.textMuted, fontSize: 12)),
                                    
                                    if (wd.status == 'pending') ...[
                                      Divider(color: Colors.grey.shade300, height: 20),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: PremiumButton(
                                              text: 'Tolak',
                                              onPressed: () async {
                                                await admin.updateWithdrawalStatus(wd.id, 'rejected');
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  const SnackBar(backgroundColor: PremiumColors.danger, content: Text('Penarikan dana ditolak.')),
                                                );
                                              },
                                            ),
                                          ),
                                          const SizedBox(width: 14),
                                          Expanded(
                                            child: PremiumButton(
                                              text: 'Telah Ditransfer',
                                              onPressed: () async {
                                                await admin.updateWithdrawalStatus(wd.id, 'paid');
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  const SnackBar(backgroundColor: PremiumColors.success, content: Text('Penarikan dana disetujui & selesai ditransfer.')),
                                                );
                                              },
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
