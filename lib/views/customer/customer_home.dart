import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/firestore_service.dart';
import '../../providers/auth_provider.dart';
import '../../providers/customer_provider.dart';
import '../../providers/admin_provider.dart';
import '../../models/item_model.dart';
import '../../models/category_model.dart';
import '../shared/premium_widgets.dart';
import 'customer_item_detail.dart';
import 'customer_items_search.dart';
import 'customer_rental_detail.dart';

class CustomerHome extends StatefulWidget {
  const CustomerHome({super.key});

  @override
  State<CustomerHome> createState() => _CustomerHomeState();
}

class _CustomerHomeState extends State<CustomerHome> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final List<Widget> tabs = [
      const CustomerExploreTab(),
      const CustomerRentalsTab(),
      const CustomerNotificationsTab(),
      const CustomerProfileTab(),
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
          selectedItemColor: PremiumColors.primary,
          unselectedItemColor: PremiumColors.textMuted,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          unselectedLabelStyle: const TextStyle(fontSize: 12),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.explore_outlined),
              activeIcon: Icon(Icons.explore),
              label: 'Jelajah',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.receipt_long_outlined),
              activeIcon: Icon(Icons.receipt_long),
              label: 'Sewa Saya',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.notifications_none_rounded),
              activeIcon: Icon(Icons.notifications_rounded),
              label: 'Notifikasi',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline_rounded),
              activeIcon: Icon(Icons.person_rounded),
              label: 'Profil',
            ),
          ],
        ),
      ),
    );
  }
}

// =======================================================
// TAB 1: JELAJAH BARANG (EXPLORE)
// =======================================================
class CustomerExploreTab extends StatefulWidget {
  const CustomerExploreTab({super.key});

  @override
  State<CustomerExploreTab> createState() => _CustomerExploreTabState();
}

class _CustomerExploreTabState extends State<CustomerExploreTab> {
  final _searchController = TextEditingController();
  String? _selectedCategoryId;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final customerProvider = Provider.of<CustomerProvider>(context);
    final adminProvider = Provider.of<AdminProvider>(context);

    List<ItemModel> filteredItems = customerProvider.activeItems;
    if (_selectedCategoryId != null) {
      filteredItems = filteredItems.where((i) => i.categoryId == _selectedCategoryId).toList();
    }

    final currencyFormat = NumberFormat.currency(locale: 'id', symbol: 'Rp ', decimalDigits: 0);

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async {
          await authProvider.loadCurrentUser();
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // ── HEADER GRADIENT BIRU ──
            SliverToBoxAdapter(
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                decoration: const BoxDecoration(
                  gradient: PremiumColors.primaryGradient,
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Greeting + Avatar
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Halo, ${authProvider.currentUser?.name ?? "Penyewa"} 👋',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Mau sewa barang apa hari ini?',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.7),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                        PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'profile') {
                              final homeState = context.findAncestorStateOfType<_CustomerHomeState>();
                              if (homeState != null) {
                                homeState.setState(() => homeState._currentIndex = 3);
                              }
                            } else if (value == 'rentals') {
                              final homeState = context.findAncestorStateOfType<_CustomerHomeState>();
                              if (homeState != null) {
                                homeState.setState(() => homeState._currentIndex = 1);
                              }
                            } else if (value == 'logout') {
                              authProvider.logout();
                            }
                          },
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          color: Colors.white,
                          elevation: 8,
                          offset: const Offset(0, 50),
                          itemBuilder: (context) => [
                            PopupMenuItem<String>(
                              value: 'profile',
                              child: Row(
                                children: [
                                  Icon(Icons.person_outline_rounded, color: PremiumColors.primary, size: 20),
                                  const SizedBox(width: 10),
                                  const Text('Profil Saya', style: TextStyle(fontSize: 14)),
                                ],
                              ),
                            ),
                            PopupMenuItem<String>(
                              value: 'rentals',
                              child: Row(
                                children: [
                                  Icon(Icons.receipt_long_outlined, color: PremiumColors.accent, size: 20),
                                  const SizedBox(width: 10),
                                  const Text('Sewa Saya', style: TextStyle(fontSize: 14)),
                                ],
                              ),
                            ),
                            const PopupMenuDivider(),
                            PopupMenuItem<String>(
                              value: 'logout',
                              child: Row(
                                children: [
                                  Icon(Icons.logout_rounded, color: PremiumColors.danger, size: 20),
                                  const SizedBox(width: 10),
                                  const Text('Keluar', style: TextStyle(fontSize: 14, color: Colors.red)),
                                ],
                              ),
                            ),
                          ],
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white.withOpacity(0.4), width: 2),
                            ),
                            child: const Center(
                              child: Icon(Icons.person_rounded, color: Colors.white, size: 22),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Search Bar di dalam Header
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const CustomerItemsSearchView(),
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.08),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.search_rounded, color: PremiumColors.textMuted, size: 20),
                            const SizedBox(width: 10),
                            Text(
                              'Cari barang, kategori, atau lokasi...',
                              style: TextStyle(color: PremiumColors.textMuted, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── KONTEN DI BAWAH HEADER ──
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Kategori
                    const Text(
                      'Kategori',
                      style: TextStyle(
                        color: PremiumColors.textDark,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),

                    SizedBox(
                      height: 36,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: adminProvider.categories.length + 1,
                        itemBuilder: (context, index) {
                          final isAll = index == 0;
                          final cat = isAll ? null : adminProvider.categories[index - 1];
                          final isSelected = isAll
                              ? _selectedCategoryId == null
                              : _selectedCategoryId == cat!.id;

                          return Padding(
                            padding: const EdgeInsets.only(right: 8.0),
                            child: GestureDetector(
                              onTap: () {
                                setState(() {
                                  _selectedCategoryId = isAll ? null : cat!.id;
                                });
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                                decoration: BoxDecoration(
                                  color: isSelected ? PremiumColors.primary : Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: isSelected ? PremiumColors.primary : PremiumColors.border,
                                  ),
                                  boxShadow: isSelected
                                      ? [
                                          BoxShadow(
                                            color: PremiumColors.primary.withOpacity(0.25),
                                            blurRadius: 6,
                                            offset: const Offset(0, 2),
                                          ),
                                        ]
                                      : [],
                                ),
                                child: Center(
                                  child: Text(
                                    isAll ? 'Semua' : cat!.name,
                                    style: TextStyle(
                                      color: isSelected ? Colors.white : PremiumColors.textDark,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Section Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Rekomendasi Barang',
                          style: TextStyle(
                            color: PremiumColors.textDark,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: PremiumColors.primaryLight,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${filteredItems.length} Barang',
                            style: const TextStyle(
                              color: PremiumColors.primary,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                  ],
                ),
              ),
            ),

            // ── PRODUCT GRID ──
            filteredItems.isEmpty
                ? SliverToBoxAdapter(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 60.0),
                        child: Column(
                          children: [
                            Icon(Icons.inventory_2_outlined, color: PremiumColors.border, size: 64),
                            const SizedBox(height: 12),
                            const Text(
                              'Belum ada barang aktif disewakan.',
                              style: TextStyle(color: PremiumColors.textMuted, fontSize: 14),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    sliver: SliverGrid(
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        childAspectRatio: 0.68,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final item = filteredItems[index];
                          return GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => CustomerItemDetail(item: item),
                                ),
                              );
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: PremiumColors.border, width: 1),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.05),
                                    blurRadius: 10,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Gambar
                                  Expanded(
                                    flex: 11,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
                                        image: DecorationImage(
                                          image: item.imageUrls.first.startsWith('data:image')
                                              ? MemoryImage(base64Decode(item.imageUrls.first.split(',').last)) as ImageProvider
                                              : NetworkImage(item.imageUrls.first),
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    ),
                                  ),
                                  // Info
                                  Expanded(
                                    flex: 10,
                                    child: Padding(
                                      padding: const EdgeInsets.all(10.0),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                item.name,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: PremiumColors.textDark,
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 13,
                                                ),
                                              ),
                                              const SizedBox(height: 3),
                                              Row(
                                                children: [
                                                  const Icon(Icons.location_on_rounded, color: PremiumColors.accent, size: 12),
                                                  const SizedBox(width: 3),
                                                  Expanded(
                                                    child: Text(
                                                      item.location,
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                        color: PremiumColors.textMuted,
                                                        fontSize: 11,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                          Row(
                                            crossAxisAlignment: CrossAxisAlignment.end,
                                            children: [
                                              Flexible(
                                                child: Text(
                                                  currencyFormat.format(item.pricePerDay),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    color: PremiumColors.primary,
                                                    fontWeight: FontWeight.w800,
                                                    fontSize: 13,
                                                  ),
                                                ),
                                              ),
                                              const Text(
                                                ' /hari',
                                                style: TextStyle(
                                                  color: PremiumColors.textMuted,
                                                  fontSize: 10,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                        childCount: filteredItems.length,
                      ),
                    ),
                  ),

            // Spacing bottom
            const SliverToBoxAdapter(child: SizedBox(height: 20)),
          ],
        ),
      ),
    );
  }
}


// =======================================================
// TAB 2: SEWA SAYA (RENTALS LIST)
// =======================================================
class CustomerRentalsTab extends StatelessWidget {
  const CustomerRentalsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final customerProvider = Provider.of<CustomerProvider>(context);
    final rentals = customerProvider.myRentals;
    final currencyFormat = NumberFormat.currency(locale: 'id', symbol: 'Rp ', decimalDigits: 0);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Riwayat Sewa Saya',
              style: TextStyle(
                color: PremiumColors.textDark, // Teks Gelap
                fontSize: 22,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Pantau status dan detail barang yang Anda sewa',
              style: TextStyle(color: PremiumColors.textMuted, fontSize: 13),
            ),
            const SizedBox(height: 20),

            Expanded(
              child: rentals.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.history_edu_outlined, color: Colors.grey.shade400, size: 64),
                          const SizedBox(height: 12),
                          const Text(
                            'Belum ada riwayat transaksi sewa.',
                            style: TextStyle(color: PremiumColors.textMuted, fontSize: 14),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: rentals.length,
                      itemBuilder: (context, index) {
                        final rental = rentals[index];
                        // Muat barang info
                        return FutureBuilder<ItemModel?>(
                          future: FirestoreService().getItemById(rental.itemId),
                          builder: (context, snapshot) {
                            final itemName = snapshot.data?.name ?? 'Memuat nama barang...';
                            final itemImage = snapshot.data?.imageUrls.first ?? 'https://images.unsplash.com/photo-1540555700478-4be289fbecef?w=500';

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 16.0),
                              child: PremiumCard(
                                padding: const EdgeInsets.all(16),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => CustomerRentalDetail(rental: rental),
                                    ),
                                  );
                                },
                                child: Row(
                                  children: [
                                    // Gambar Barang
                                    Container(
                                      width: 72,
                                      height: 72,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(16),
                                        image: DecorationImage(
                                          image: itemImage.startsWith('data:image')
                                              ? MemoryImage(base64Decode(itemImage.split(',').last)) as ImageProvider
                                              : NetworkImage(itemImage),
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    // Info Transaksi
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              StatusBadge(status: rental.status),
                                              Text(
                                                '${rental.durationDays} hari',
                                                style: const TextStyle(
                                                  color: PremiumColors.textMuted,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            itemName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: PremiumColors.textDark, // Teks Gelap
                                              fontSize: 15,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'Total: ${currencyFormat.format(rental.totalAmount)}',
                                            style: const TextStyle(
                                              color: PremiumColors.accent,
                                              fontSize: 13,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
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
}

// =======================================================
// TAB 3: NOTIFIKASI
// =======================================================
class CustomerNotificationsTab extends StatelessWidget {
  const CustomerNotificationsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final customerProvider = Provider.of<CustomerProvider>(context);
    final notifications = customerProvider.myNotifications;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Notifikasi Saya',
              style: TextStyle(
                color: PremiumColors.textDark, // Gelap
                fontSize: 22,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Update aktivitas transaksi persewaan Anda',
              style: TextStyle(color: PremiumColors.textMuted, fontSize: 13),
            ),
            const SizedBox(height: 20),

            Expanded(
              child: notifications.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.notifications_none_rounded, color: Colors.grey.shade400, size: 64),
                          const SizedBox(height: 12),
                          const Text(
                            'Tidak ada notifikasi.',
                            style: TextStyle(color: PremiumColors.textMuted, fontSize: 14),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: notifications.length,
                      itemBuilder: (context, index) {
                        final notif = notifications[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12.0),
                          child: GestureDetector(
                            onTap: () {
                              if (!notif.isRead) {
                                customerProvider.readNotification(notif.id);
                              }
                            },
                            child: PremiumCard(
                              padding: const EdgeInsets.all(16),
                              border: Border.all(
                                color: notif.isRead 
                                    ? Colors.grey.shade300 
                                    : PremiumColors.primary.withOpacity(0.3),
                                width: 1.5,
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Bullet Aktif
                                  if (!notif.isRead)
                                    Container(
                                      margin: const EdgeInsets.only(top: 5, right: 12),
                                      width: 8,
                                      height: 8,
                                      decoration: const BoxDecoration(
                                        color: PremiumColors.primary,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          notif.title,
                                          style: TextStyle(
                                            color: notif.isRead ? PremiumColors.textDark : Colors.black, // Gelap
                                            fontWeight: notif.isRead ? FontWeight.bold : FontWeight.w900,
                                            fontSize: 14,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          notif.message,
                                          style: const TextStyle(
                                            color: PremiumColors.textMuted,
                                            fontSize: 13,
                                            height: 1.4,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          '${notif.createdAt.day}/${notif.createdAt.month} ${notif.createdAt.hour.toString().padLeft(2, '0')}:${notif.createdAt.minute.toString().padLeft(2, '0')}',
                                          style: const TextStyle(
                                            color: PremiumColors.textMuted,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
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
// TAB 4: PROFIL
// =======================================================
class CustomerProfileTab extends StatefulWidget {
  const CustomerProfileTab({super.key});

  @override
  State<CustomerProfileTab> createState() => _CustomerProfileTabState();
}

class _CustomerProfileTabState extends State<CustomerProfileTab> {
  final _phoneController = TextEditingController();
  final _nameController = TextEditingController();
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    final auth = Provider.of<AuthProvider>(context, listen: false);
    _nameController.text = auth.currentUser?.name ?? '';
    _phoneController.text = auth.currentUser?.phone ?? '';
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  void _saveProfile() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    try {
      await FirebaseFirestore.instance.collection('users').doc(auth.currentUser!.id).update({
        'name': _nameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'updated_at': Timestamp.fromDate(DateTime.now()),
      });
      await auth.loadCurrentUser();
      setState(() => _isEditing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: PremiumColors.success,
          content: Text('Profil berhasil diperbarui!', style: TextStyle(color: PremiumColors.textDark)),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: PremiumColors.danger, content: Text('Error: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.currentUser;

    if (user == null) return const SizedBox.shrink();

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Profil Saya',
                  style: TextStyle(
                    color: PremiumColors.textDark, // Teks Gelap
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                IconButton(
                  icon: Icon(_isEditing ? Icons.close : Icons.edit, color: PremiumColors.accent),
                  onPressed: () => setState(() => _isEditing = !_isEditing),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Profile Avatar Card
            PremiumCard(
              child: Column(
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: const BoxDecoration(
                      color: PremiumColors.primary, // Latar gelap industrial
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Icon(Icons.person, color: Colors.white, size: 40),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    user.name,
                    style: const TextStyle(
                      color: PremiumColors.textDark, // Gelap
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    user.email,
                    style: const TextStyle(
                      color: PremiumColors.textMuted,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 8),
                  StatusBadge(status: user.role.toUpperCase()),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Profile Details / Form
            PremiumCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Detail Akun',
                    style: TextStyle(
                      color: PremiumColors.textDark, // Gelap
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 18),
                  
                  if (!_isEditing) ...[
                    // View Mode
                    _buildProfileInfoRow(Icons.phone_iphone_rounded, 'Nomor Telepon', user.phone),
                    Divider(color: Colors.grey.shade300, height: 24),
                    _buildProfileInfoRow(Icons.security_rounded, 'Status Akun', user.status.toUpperCase()),
                    Divider(color: Colors.grey.shade300, height: 24),
                    _buildProfileInfoRow(Icons.date_range_rounded, 'Terdaftar', '${user.createdAt.day}/${user.createdAt.month}/${user.createdAt.year}'),
                  ] else ...[
                    // Edit Mode
                    PremiumTextField(
                      controller: _nameController,
                      label: 'Nama Lengkap',
                      placeholder: 'Ubah nama lengkap',
                      icon: Icons.person_outline,
                    ),
                    const SizedBox(height: 16),
                    PremiumTextField(
                      controller: _phoneController,
                      label: 'Nomor Telepon',
                      placeholder: 'Ubah nomor telepon',
                      icon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 24),
                    PremiumButton(
                      text: 'SIMPAN PERUBAHAN',
                      onPressed: _saveProfile,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Logout Button
            PremiumButton(
              text: 'KELUAR AKUN',
              onPressed: () async {
                await authProvider.logout();
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: PremiumColors.textMuted, size: 20),
        const SizedBox(width: 14),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(color: PremiumColors.textMuted, fontSize: 12),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(color: PremiumColors.textDark, fontSize: 14, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ],
    );
  }
}
