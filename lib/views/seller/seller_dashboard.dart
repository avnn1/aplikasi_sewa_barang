import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../providers/auth_provider.dart';
import '../../providers/seller_provider.dart';
import '../../models/item_model.dart';
import '../../models/rental_model.dart';
import '../../services/firestore_service.dart';
import '../shared/premium_widgets.dart';
import 'seller_item_form.dart';
import 'seller_order_detail.dart';

class SellerDashboard extends StatefulWidget {
  const SellerDashboard({super.key});

  @override
  State<SellerDashboard> createState() => _SellerDashboardState();
}

class _SellerDashboardState extends State<SellerDashboard> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.currentUser;

    if (user == null) return const SizedBox.shrink();

    final List<Widget> tabs = [
      const SellerOverviewTab(),
      const SellerItemsTab(),
      const SellerOrdersTab(),
      const SellerProfileTab(),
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
              icon: Icon(Icons.dashboard_customize_outlined),
              activeIcon: Icon(Icons.dashboard_customize),
              label: 'Dasbor',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.inventory_2_outlined),
              activeIcon: Icon(Icons.inventory_2),
              label: 'Barang Saya',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.receipt_long_outlined),
              activeIcon: Icon(Icons.receipt_long),
              label: 'Pesanan',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.storefront_outlined),
              activeIcon: Icon(Icons.storefront),
              label: 'Profil Toko',
            ),
          ],
        ),
      ),
    );
  }
}

// =======================================================
// TAB 1: DASBOR RINGKASAN (OVERVIEW)
// =======================================================
class SellerOverviewTab extends StatelessWidget {
  const SellerOverviewTab({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final seller = Provider.of<SellerProvider>(context);
    final currencyFormat = NumberFormat.currency(locale: 'id', symbol: 'Rp ', decimalDigits: 0);

    final statusToko = auth.sellerProfile?.verificationStatus ?? 'pending';

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async {
          await auth.loadCurrentUser();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Toko
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        auth.sellerProfile?.storeName ?? 'Toko Penjual',
                        style: const TextStyle(
                          color: PremiumColors.textDark, // Teks Gelap
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Pemilik: ${auth.currentUser?.name}',
                        style: const TextStyle(color: PremiumColors.textMuted, fontSize: 13),
                      ),
                    ],
                  ),
                  StatusBadge(status: statusToko == 'approved' ? 'approved' : 'pending_review'),
                ],
              ),
              const SizedBox(height: 24),

              // Banner Status Verifikasi Toko (Rule 5 & Keamanan)
              if (statusToko == 'pending')
                Padding(
                  padding: const EdgeInsets.only(bottom: 20.0),
                  child: PremiumCard(
                    border: Border.all(color: PremiumColors.warning.withOpacity(0.4), width: 1.5),
                    child: const Row(
                      children: [
                        Icon(Icons.hourglass_empty_rounded, color: PremiumColors.warning, size: 36),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Toko Menunggu Verifikasi',
                                style: TextStyle(color: PremiumColors.textDark, fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Toko Anda sedang diverifikasi admin. Anda belum bisa mempublikasikan barang sewa.',
                                style: TextStyle(color: PremiumColors.textMuted, fontSize: 12, height: 1.4),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else if (statusToko == 'rejected')
                Padding(
                  padding: const EdgeInsets.only(bottom: 20.0),
                  child: PremiumCard(
                    border: Border.all(color: PremiumColors.danger.withOpacity(0.4), width: 1.5),
                    child: const Row(
                      children: [
                        Icon(Icons.gavel_rounded, color: PremiumColors.danger, size: 36),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Verifikasi Toko Ditolak',
                                style: TextStyle(color: PremiumColors.textDark, fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Pengajuan toko Anda ditolak oleh admin. Silakan perbarui profil Anda.',
                                style: TextStyle(color: PremiumColors.textMuted, fontSize: 12, height: 1.4),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // Kartu Ringkasan Pendapatan & Transaksi
              Row(
                children: [
                  Expanded(
                    child: PremiumCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.wallet_rounded, color: PremiumColors.accent, size: 24),
                          const SizedBox(height: 12),
                          const Text('Total Pendapatan', style: TextStyle(color: PremiumColors.textMuted, fontSize: 11)),
                          const SizedBox(height: 4),
                          Text(
                            currencyFormat.format(seller.totalRevenue),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: PremiumColors.textDark, fontSize: 15, fontWeight: FontWeight.w900),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: PremiumCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.notifications_active_outlined, color: PremiumColors.warning, size: 24),
                          const SizedBox(height: 12),
                          const Text('Pesanan Masuk', style: TextStyle(color: PremiumColors.textMuted, fontSize: 11)),
                          const SizedBox(height: 4),
                          Text(
                            '${seller.pendingOrdersCount} Order',
                            style: const TextStyle(color: PremiumColors.textDark, fontSize: 15, fontWeight: FontWeight.w900),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Recent Orders List Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Pesanan Terbaru',
                    style: TextStyle(color: PremiumColors.textDark, fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    '${seller.myOrders.length} Total',
                    style: const TextStyle(color: PremiumColors.textMuted, fontSize: 12),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // List Pesanan Terbaru
              seller.myOrders.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 40.0),
                        child: Column(
                          children: [
                            Icon(Icons.receipt_long_outlined, color: Colors.grey.shade300, size: 52), // Abu Terang
                            const SizedBox(height: 8),
                            const Text('Belum ada pesanan masuk.', style: TextStyle(color: PremiumColors.textMuted, fontSize: 13)),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: seller.myOrders.length > 5 ? 5 : seller.myOrders.length,
                      itemBuilder: (context, index) {
                        final rental = seller.myOrders[index];
                        return FutureBuilder<ItemModel?>(
                          future: FirestoreService().getItemById(rental.itemId),
                          builder: (context, snapshot) {
                            final itemName = snapshot.data?.name ?? 'Memuat...';
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12.0),
                              child: PremiumCard(
                                padding: const EdgeInsets.all(14),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => SellerOrderDetail(rental: rental),
                                    ),
                                  );
                                },
                                child: Row(
                                  children: [
                                    const Icon(Icons.shopping_bag_outlined, color: PremiumColors.primary, size: 24),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            itemName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(color: PremiumColors.textDark, fontSize: 14, fontWeight: FontWeight.bold),
                                          ),
                                          Text(
                                            'Biaya Bersih: ${currencyFormat.format(rental.sellerIncome)}',
                                            style: const TextStyle(color: PremiumColors.accent, fontSize: 12, fontWeight: FontWeight.bold),
                                          ),
                                        ],
                                      ),
                                    ),
                                    StatusBadge(status: rental.status),
                                  ],
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
            ],
          ),
        ),
      ),
    );
  }
}

// =======================================================
// TAB 2: BARANG SAYA (ITEMS LIST)
// =======================================================
class SellerItemsTab extends StatelessWidget {
  const SellerItemsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final seller = Provider.of<SellerProvider>(context);
    final auth = Provider.of<AuthProvider>(context, listen: false);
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
                  'Barang Toko Saya',
                  style: TextStyle(color: PremiumColors.textDark, fontSize: 22, fontWeight: FontWeight.w900),
                ),
                IconButton(
                  icon: const Icon(Icons.add_circle_rounded, color: PremiumColors.accent, size: 28),
                  onPressed: () {
                    // Cek kelayakan
                    if (auth.sellerProfile?.verificationStatus != 'approved') {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          backgroundColor: PremiumColors.danger,
                          content: Text('Anda tidak diizinkan menambahkan barang sebelum diverifikasi admin.', style: TextStyle(color: PremiumColors.textDark)),
                        ),
                      );
                      return;
                    }
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const SellerItemForm()),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Kelola katalog dan stok persewaan produk Anda',
              style: TextStyle(color: PremiumColors.textMuted, fontSize: 13),
            ),
            const SizedBox(height: 20),

            Expanded(
              child: seller.myItems.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.production_quantity_limits_outlined, color: Colors.grey.shade400, size: 64), // Abu Terang
                          const SizedBox(height: 12),
                          const Text('Belum ada barang di toko Anda.', style: TextStyle(color: PremiumColors.textMuted, fontSize: 14)),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: seller.myItems.length,
                      itemBuilder: (context, index) {
                        final item = seller.myItems[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12.0),
                          child: PremiumCard(
                            padding: const EdgeInsets.all(12),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => SellerItemForm(item: item),
                                ),
                              );
                            },
                            child: Row(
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
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(color: PremiumColors.textDark, fontSize: 14, fontWeight: FontWeight.bold),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Harga: ${currencyFormat.format(item.pricePerDay)}/hari',
                                        style: const TextStyle(color: PremiumColors.textMuted, fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    StatusBadge(status: item.status),
                                    const SizedBox(height: 6),
                                    Text('Stok: ${item.stock}', style: const TextStyle(color: PremiumColors.textDark, fontSize: 11)),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// =======================================================
// TAB 3: DAFTAR PESANAN SEWA (ORDERS)
// =======================================================
class SellerOrdersTab extends StatefulWidget {
  const SellerOrdersTab({super.key});

  @override
  State<SellerOrdersTab> createState() => _SellerOrdersTabState();
}

class _SellerOrdersTabState extends State<SellerOrdersTab> {
  String _selectedFilter = 'all'; // 'all', 'paid', 'active', 'completed'

  @override
  Widget build(BuildContext context) {
    final seller = Provider.of<SellerProvider>(context);
    final currencyFormat = NumberFormat.currency(locale: 'id', symbol: 'Rp ', decimalDigits: 0);

    List<RentalModel> filteredOrders = seller.myOrders;
    if (_selectedFilter == 'paid') {
      filteredOrders = filteredOrders.where((r) => r.status == 'paid').toList();
    } else if (_selectedFilter == 'active') {
      filteredOrders = filteredOrders.where((r) => r.status == 'active' || r.status == 'late').toList();
    } else if (_selectedFilter == 'completed') {
      filteredOrders = filteredOrders.where((r) => r.status == 'completed').toList();
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Kelola Pesanan Sewa',
              style: TextStyle(color: PremiumColors.textDark, fontSize: 22, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            const Text('Terima pesanan masuk, atur serah terima, dan konfirmasi kembali', style: TextStyle(color: PremiumColors.textMuted, fontSize: 13)),
            const SizedBox(height: 20),

            // Tab Filters
            Row(
              children: [
                _buildFilterChip('Semua', 'all'),
                const SizedBox(width: 8),
                _buildFilterChip('Baru', 'paid'),
                const SizedBox(width: 8),
                _buildFilterChip('Aktif', 'active'),
                const SizedBox(width: 8),
                _buildFilterChip('Selesai', 'completed'),
              ],
            ),
            const SizedBox(height: 20),

            Expanded(
              child: filteredOrders.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.receipt_long_outlined, color: Colors.grey.shade400, size: 64),
                          const SizedBox(height: 12),
                          const Text('Tidak ada transaksi untuk filter ini.', style: TextStyle(color: PremiumColors.textMuted, fontSize: 13)),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: filteredOrders.length,
                      itemBuilder: (context, index) {
                        final rental = filteredOrders[index];
                        return FutureBuilder<ItemModel?>(
                          future: FirestoreService().getItemById(rental.itemId),
                          builder: (context, snapshot) {
                            final itemName = snapshot.data?.name ?? 'Memuat...';
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12.0),
                              child: PremiumCard(
                                padding: const EdgeInsets.all(14),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => SellerOrderDetail(rental: rental),
                                    ),
                                  );
                                },
                                child: Row(
                                  children: [
                                    const Icon(Icons.shopping_bag_outlined, color: PremiumColors.primary, size: 24),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            itemName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(color: PremiumColors.textDark, fontSize: 14, fontWeight: FontWeight.bold),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'Pendapatan: ${currencyFormat.format(rental.sellerIncome)}',
                                            style: const TextStyle(color: PremiumColors.accent, fontSize: 12, fontWeight: FontWeight.bold),
                                          ),
                                        ],
                                      ),
                                    ),
                                    StatusBadge(status: rental.status),
                                  ],
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _selectedFilter == value;
    return GestureDetector(
      onTap: () => setState(() => _selectedFilter = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? PremiumColors.accent : Colors.white, // Putih Solid
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: isSelected ? Colors.transparent : Colors.grey.shade300),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : PremiumColors.textMuted,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

// =======================================================
// TAB 4: PROFIL TOKO & KEUANGAN (PROFILE)
// =======================================================
class SellerProfileTab extends StatefulWidget {
  const SellerProfileTab({super.key});

  @override
  State<SellerProfileTab> createState() => _SellerProfileTabState();
}

class _SellerProfileTabState extends State<SellerProfileTab> {
  final _wdAmountController = TextEditingController();
  final _bankNoController = TextEditingController();
  final _bankNameController = TextEditingController();
  final _bankHolderController = TextEditingController();
  bool _isWithdrawing = false;

  @override
  void dispose() {
    _wdAmountController.dispose();
    _bankNoController.dispose();
    _bankNameController.dispose();
    _bankHolderController.dispose();
    super.dispose();
  }

  void _handleWithdrawal() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final seller = Provider.of<SellerProvider>(context, listen: false);

    // Ambil saldo dari user document di Firestore
    double currentBalance = 0;
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(auth.currentUser!.id).get();
      currentBalance = (doc.data()?['balance'] as num?)?.toDouble() ?? 0.0;
    } catch (_) {}

    double amount = double.tryParse(_wdAmountController.text.trim()) ?? 0;

    if (amount <= 0 || _bankNoController.text.isEmpty || _bankNameController.text.isEmpty || _bankHolderController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(backgroundColor: PremiumColors.warning, content: Text('Silakan lengkapi nominal dan data transfer bank.')),
      );
      return;
    }

    if (amount > currentBalance) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(backgroundColor: PremiumColors.danger, content: Text('Saldo Anda tidak mencukupi untuk melakukan penarikan.')),
      );
      return;
    }

    setState(() => _isWithdrawing = true);
    
    try {
      await seller.withdrawBalance(
        amount: amount,
        currentBalance: currentBalance,
        bankName: _bankNameController.text.trim(),
        bankAccountNumber: _bankNoController.text.trim(),
      );

      _wdAmountController.clear();
      Navigator.pop(context); // Tutup sheet
      
      // Update saldo
      await auth.loadCurrentUser();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(backgroundColor: PremiumColors.success, content: Text('Penarikan dana berhasil diajukan!')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: PremiumColors.danger, content: Text('Gagal: $e')),
      );
    } finally {
      if (mounted) setState(() => _isWithdrawing = false);
    }
  }

  void _showWithdrawSheet(double balance) {
    _bankNameController.text = Provider.of<AuthProvider>(context, listen: false).sellerProfile?.bankName ?? '';
    _bankNoController.text = Provider.of<AuthProvider>(context, listen: false).sellerProfile?.bankAccountNumber ?? '';
    _bankHolderController.text = Provider.of<AuthProvider>(context, listen: false).sellerProfile?.bankAccountHolder ?? '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: PremiumColors.background,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            top: 24,
            left: 24,
            right: 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Tarik Saldo Toko', style: TextStyle(color: PremiumColors.textDark, fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text(
                'Maksimum saldo ditarik: Rp ${balance.toStringAsFixed(0)}',
                style: const TextStyle(color: PremiumColors.textMuted, fontSize: 12),
              ),
              const SizedBox(height: 18),
              
              PremiumTextField(
                controller: _wdAmountController,
                label: 'Nominal Penarikan',
                placeholder: 'Masukkan jumlah dana ditarik',
                icon: Icons.money_rounded,
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),
              
              PremiumTextField(
                controller: _bankNameController,
                label: 'Nama Bank / E-Wallet',
                placeholder: 'Contoh: BCA',
                icon: Icons.account_balance_rounded,
              ),
              const SizedBox(height: 12),
              
              PremiumTextField(
                controller: _bankNoController,
                label: 'Nomor Rekening',
                placeholder: 'Masukkan nomor rekening transfer',
                icon: Icons.numbers_rounded,
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),

              PremiumTextField(
                controller: _bankHolderController,
                label: 'Nama Pemilik Rekening',
                placeholder: 'Masukkan nama pemilik tabungan',
                icon: Icons.person_pin_rounded,
              ),
              const SizedBox(height: 24),
              
              PremiumButton(
                text: 'AJUKAN PENARIKAN SEKARANG',
                isLoading: _isWithdrawing,
                onPressed: _handleWithdrawal,
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final user = auth.currentUser;
    final profile = auth.sellerProfile;
    final currencyFormat = NumberFormat.currency(locale: 'id', symbol: 'Rp ', decimalDigits: 0);

    if (user == null || profile == null) return const SizedBox.shrink();

    // Mengambil saldo dynamic (dihosting di field balance di document users)
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance.collection('users').doc(user.id).get(),
      builder: (context, snapshot) {
        double balance = 0.0;
        if (snapshot.hasData && snapshot.data!.exists) {
          balance = (snapshot.data!.data() as Map<String, dynamic>)['balance']?.toDouble() ?? 0.0;
        }

        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              children: [
                // Header Profil Toko
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Pengaturan Toko',
                      style: TextStyle(color: PremiumColors.textDark, fontSize: 22, fontWeight: FontWeight.w900),
                    ),
                    IconButton(
                      icon: const Icon(Icons.logout_rounded, color: PremiumColors.danger),
                      onPressed: () async => await auth.logout(),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Dompet Saldo Penjual Card (Withdrawal - Tab 4)
                PremiumCard(
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Dompet Penghasilan Toko', style: TextStyle(color: PremiumColors.textMuted, fontSize: 13, fontWeight: FontWeight.bold)),
                          const Icon(Icons.wallet_giftcard_rounded, color: PremiumColors.accent, size: 24),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            currencyFormat.format(balance),
                            style: const TextStyle(color: PremiumColors.textDark, fontSize: 22, fontWeight: FontWeight.w900),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: PremiumColors.accent,
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                            ),
                            child: const Text('Tarik Dana', style: TextStyle(color: PremiumColors.textDark, fontWeight: FontWeight.bold, fontSize: 12)),
                            onPressed: () => _showWithdrawSheet(balance),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Detail Profil Toko Card
                PremiumCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Detail Profil Toko', style: TextStyle(color: PremiumColors.textDark, fontSize: 16, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 18),
                      
                      _buildShopDetailRow(Icons.storefront_rounded, 'Nama Toko', profile.storeName),
                      Divider(color: Colors.grey.shade300, height: 24),
                      _buildShopDetailRow(Icons.description_outlined, 'Deskripsi', profile.storeDescription),
                      Divider(color: Colors.grey.shade300, height: 24),
                      _buildShopDetailRow(Icons.location_on_outlined, 'Alamat', profile.address),
                      Divider(color: Colors.grey.shade300, height: 24),
                      _buildShopDetailRow(Icons.account_balance_wallet_outlined, 'Tujuan Rekening', '${profile.bankName} - ${profile.bankAccountNumber} (${profile.bankAccountHolder})'),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                PremiumButton(
                  text: 'KELUAR AKUN',
                  onPressed: () async => await auth.logout(),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildShopDetailRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: PremiumColors.textMuted, size: 20),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(color: PremiumColors.textMuted, fontSize: 12)),
              const SizedBox(height: 2),
              Text(value, style: const TextStyle(color: PremiumColors.textDark, fontSize: 13, height: 1.4, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ],
    );
  }
}
