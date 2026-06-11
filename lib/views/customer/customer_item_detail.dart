import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import '../../providers/auth_provider.dart';
import '../../providers/customer_provider.dart';
import '../../providers/admin_provider.dart';
import '../../models/item_model.dart';
import '../../models/seller_profile_model.dart';
import '../../models/review_model.dart';
import '../../services/firestore_service.dart';
import '../shared/premium_widgets.dart';
import 'customer_payment_view.dart';

class CustomerItemDetail extends StatefulWidget {
  final ItemModel item;

  const CustomerItemDetail({super.key, required this.item});

  @override
  State<CustomerItemDetail> createState() => _CustomerItemDetailState();
}

class _CustomerItemDetailState extends State<CustomerItemDetail> {
  DateTime? _startDate;
  DateTime? _endDate;
  int _quantity = 1;
  SellerProfileModel? _sellerProfile;

  @override
  void initState() {
    super.initState();
    _loadSellerProfile();
  }

  void _loadSellerProfile() async {
    final profile = await FirestoreService().getSellerProfile(widget.item.sellerId);
    if (mounted) {
      setState(() => _sellerProfile = profile);
    }
  }

  // Pilih Rentang Tanggal
  void _selectDateRange() async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: _startDate != null && _endDate != null
          ? DateTimeRange(start: _startDate!, end: _endDate!)
          : null,
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: PremiumColors.primary,
              onPrimary: Colors.white,
              surface: PremiumColors.cardBg,
              onSurface: Colors.white,
            ),
            dialogBackgroundColor: PremiumColors.background,
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
      });
    }
  }

  // Lanjutkan Pembelian ke Pembayaran (Checkout)
  void _handleCheckout() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final customerProvider = Provider.of<CustomerProvider>(context, listen: false);
    final adminProvider = Provider.of<AdminProvider>(context, listen: false);

    // Validasi Keamanan - Rule 1 (Tidak boleh sewa barang sendiri)
    if (auth.currentUser?.id == widget.item.sellerId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: PremiumColors.danger,
          content: Text('Anda tidak boleh menyewa barang milik Anda sendiri.', style: TextStyle(color: PremiumColors.textDark)),
        ),
      );
      return;
    }

    if (_startDate == null || _endDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: PremiumColors.warning,
          content: Text('Silakan tentukan tanggal mulai dan selesai sewa.', style: TextStyle(color: PremiumColors.textDark)),
        ),
      );
      return;
    }

    if (widget.item.stock < _quantity) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: PremiumColors.danger,
          content: Text('Stok barang saat ini tidak mencukupi.', style: TextStyle(color: PremiumColors.textDark)),
        ),
      );
      return;
    }

    try {
      // Buat Transaksi Sewa di Firestore (Status: pending_payment)
      final rentalId = await customerProvider.orderRental(
        itemId: widget.item.id,
        sellerId: widget.item.sellerId,
        startDate: _startDate!,
        endDate: _endDate!,
        quantity: _quantity,
        pricePerDay: widget.item.pricePerDay,
        depositAmount: widget.item.depositAmount,
        handoverMethod: 'pickup', // default
        platformCommissionPercent: adminProvider.platformCommissionPercentage,
      );

      if (!mounted) return;

      // Dapatkan data rental yang baru dibuat
      final rental = await FirestoreService().getRentalById(rentalId);
      if (rental != null) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => CustomerPaymentView(rental: rental),
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: PremiumColors.danger,
          content: Text('Gagal membuat pesanan sewa: $e', style: const TextStyle(color: PremiumColors.textDark)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final customerProvider = Provider.of<CustomerProvider>(context);
    final currencyFormat = NumberFormat.currency(locale: 'id', symbol: 'Rp ', decimalDigits: 0);

    // Rincian Biaya Real-time jika tanggal terisi
    int duration = 0;
    double subtotal = 0;
    double serviceFee = 0;
    double totalAmount = 0;

    if (_startDate != null && _endDate != null) {
      final fees = customerProvider.calculateRentalFees(
        pricePerDay: widget.item.pricePerDay,
        depositAmount: widget.item.depositAmount,
        startDate: _startDate!,
        endDate: _endDate!,
        quantity: _quantity,
      );
      duration = fees['duration']!.toInt();
      subtotal = fees['subtotal']!;
      serviceFee = fees['service_fee']!;
      totalAmount = fees['total_amount']!;
    }

    return Scaffold(
      backgroundColor: PremiumColors.background,
      body: Stack(
        children: [
          // Gambar & Detil Konten Scrolling
          CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 300,
                pinned: true,
                flexibleSpace: FlexibleSpaceBar(
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      widget.item.imageUrls.first.startsWith('data:image')
                          ? Image.memory(base64Decode(widget.item.imageUrls.first.split(',').last), fit: BoxFit.cover)
                          : Image.network(widget.item.imageUrls.first, fit: BoxFit.cover),
                      // Overlay Gelap Gradasi
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Colors.transparent, PremiumColors.background.withOpacity(0.95)],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
              
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Nama Barang & Harga
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.item.name,
                                  style: const TextStyle(
                                    color: PremiumColors.textDark,
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    const Icon(Icons.location_on_rounded, color: PremiumColors.accent, size: 14),
                                    const SizedBox(width: 4),
                                    Text(
                                      widget.item.location,
                                      style: const TextStyle(color: PremiumColors.textMuted, fontSize: 13),
                                    ),
                                    const SizedBox(width: 14),
                                    const Icon(Icons.inventory_2_outlined, color: PremiumColors.primary, size: 14),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Stok: ${widget.item.stock}',
                                      style: const TextStyle(color: PremiumColors.textMuted, fontSize: 13),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  currencyFormat.format(widget.item.pricePerDay),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: PremiumColors.primary,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const Text(
                                  '/ hari',
                                  style: TextStyle(color: PremiumColors.textMuted, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Jaminan Deposit Box
                      PremiumCard(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        child: Row(
                          children: [
                            const Icon(Icons.shield_outlined, color: PremiumColors.warning, size: 24),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Jaminan Uang Deposit',
                                  style: TextStyle(color: PremiumColors.textMuted, fontSize: 12),
                                ),
                                Text(
                                  currencyFormat.format(widget.item.depositAmount),
                                  style: const TextStyle(
                                    color: PremiumColors.textDark,
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const Spacer(),
                            const Icon(Icons.info_outline_rounded, color: PremiumColors.textMuted, size: 16),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Deskripsi
                      const Text(
                        'Deskripsi Barang',
                        style: TextStyle(color: PremiumColors.textDark, fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.item.description,
                        style: const TextStyle(color: PremiumColors.textMuted, fontSize: 14, height: 1.5),
                      ),
                      const SizedBox(height: 20),

                      // Aturan Sewa
                      const Text(
                        'Aturan Penyewaan',
                        style: TextStyle(color: PremiumColors.textDark, fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.item.rentalRules.isEmpty ? 'Gunakan barang dengan hati-hati. Dilarang merusak.' : widget.item.rentalRules,
                        style: const TextStyle(color: PremiumColors.textMuted, fontSize: 14, height: 1.5),
                      ),
                      const SizedBox(height: 24),

                      // Info Penjual / Toko
                      if (_sellerProfile != null) ...[
                        const Text(
                          'Pemilik Barang',
                          style: TextStyle(color: PremiumColors.textDark, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 10),
                        PremiumCard(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: const BoxDecoration(
                                  gradient: PremiumColors.accentGradient,
                                  shape: BoxShape.circle,
                                ),
                                child: const Center(
                                  child: Icon(Icons.storefront_rounded, color: Colors.white, size: 22),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          _sellerProfile!.storeName,
                                          style: const TextStyle(
                                            color: PremiumColors.textDark,
                                            fontSize: 15,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        const Icon(Icons.verified_user_rounded, color: PremiumColors.accent, size: 14),
                                      ],
                                    ),
                                    Text(
                                      _sellerProfile!.storeDescription,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(color: PremiumColors.textMuted, fontSize: 11),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 28),

                      // Pilihan Sewa (Jumlah & Tanggal)
                      const Text(
                        'Pilih Periode Sewa',
                        style: TextStyle(color: PremiumColors.textDark, fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      
                      PremiumCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            // Button Pilih Tanggal
                            GestureDetector(
                              onTap: _selectDateRange,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                decoration: BoxDecoration(
                                  color: PremiumColors.background,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: Colors.black12),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(Icons.calendar_today_rounded, color: PremiumColors.primary, size: 20),
                                        const SizedBox(width: 12),
                                        Text(
                                          _startDate == null || _endDate == null
                                              ? 'Pilih Tanggal Mulai - Selesai'
                                              : '${_startDate!.day}/${_startDate!.month} - ${_endDate!.day}/${_endDate!.month}/${_endDate!.year}',
                                          style: TextStyle(
                                            color: _startDate == null ? PremiumColors.textMuted : Colors.white,
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const Icon(Icons.keyboard_arrow_down_rounded, color: PremiumColors.textMuted),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Kuantitas Jumlah Barang
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Jumlah Unit Sewa',
                                  style: TextStyle(color: PremiumColors.textDark, fontSize: 14, fontWeight: FontWeight.bold),
                                ),
                                Row(
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.remove_circle_outline, color: PremiumColors.textMuted),
                                      onPressed: () {
                                        if (_quantity > 1) setState(() => _quantity--);
                                      },
                                    ),
                                    Text(
                                      '$_quantity',
                                      style: const TextStyle(color: PremiumColors.textDark, fontSize: 16, fontWeight: FontWeight.w900),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.add_circle_outline, color: PremiumColors.accent),
                                      onPressed: () {
                                        if (_quantity < widget.item.stock) setState(() => _quantity++);
                                      },
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            
                            // Tampilan Rincian Biaya Otomatis
                            if (_startDate != null && _endDate != null) ...[
                              const Divider(color: Colors.black12, height: 28),
                              _buildCostRow('Durasi Sewa', '$duration Hari'),
                              _buildCostRow('Biaya Sewa ($duration hari x $_quantity unit)', currencyFormat.format(subtotal)),
                              _buildCostRow('Deposit Jaminan (Dikembalikan)', currencyFormat.format(widget.item.depositAmount)),
                              _buildCostRow('Biaya Layanan Platform (5%)', currencyFormat.format(serviceFee)),
                              const Divider(color: Colors.black12, height: 24),
                              _buildCostRow('Total Pembayaran', currencyFormat.format(totalAmount), isTotal: true),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 100), // Spacing extra agar tidak tertutup tombol bawah
                    ],
                  ),
                ),
              ),
            ],
          ),

          // Sticky Bottom Checkout Panel
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: PremiumColors.cardBg.withOpacity(0.95),
                border: Border(top: BorderSide(color: Colors.black.withOpacity(0.08), width: 1.5)),
              ),
              child: PremiumButton(
                text: _startDate == null ? 'PILIH PERIODE SEWA' : 'SEWA SEKARANG',
                onPressed: _startDate == null ? _selectDateRange : _handleCheckout,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCostRow(String label, String value, {bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            flex: 1,
            child: Text(
              label,
              style: TextStyle(
                color: isTotal ? PremiumColors.textDark : PremiumColors.textMuted,
                fontSize: isTotal ? 14 : 13,
                fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 1,
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: isTotal ? PremiumColors.accent : PremiumColors.textDark,
                fontSize: isTotal ? 16 : 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
