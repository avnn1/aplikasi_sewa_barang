import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import '../../providers/seller_provider.dart';
import '../../models/rental_model.dart';
import '../../models/item_model.dart';
import '../../models/user_model.dart';
import '../../services/firestore_service.dart';
import '../shared/premium_widgets.dart';

class SellerOrderDetail extends StatefulWidget {
  final RentalModel rental;

  const SellerOrderDetail({super.key, required this.rental});

  @override
  State<SellerOrderDetail> createState() => _SellerOrderDetailState();
}

class _SellerOrderDetailState extends State<SellerOrderDetail> {
  bool _isProcessing = false;
  final _lateDaysController = TextEditingController(text: '0');
  final _damageFeeController = TextEditingController(text: '0');

  @override
  void dispose() {
    _lateDaysController.dispose();
    _damageFeeController.dispose();
    super.dispose();
  }

  void _runAction(Future<void> Function() action, String successMsg) async {
    setState(() => _isProcessing = true);
    try {
      await action();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: PremiumColors.success, content: Text(successMsg)),
      );
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: PremiumColors.danger, content: Text('Gagal: $e')),
      );
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _showCompleteDialog(ItemModel item) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: PremiumColors.cardBg,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: Colors.black.withOpacity(0.08))),
              title: const Text('Selesaikan Penyewaan', style: TextStyle(color: PremiumColors.textDark, fontWeight: FontWeight.bold)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Periksa kondisi barang sewa terlebih dahulu. Jika terlambat dikembalikan atau terdapat kerusakan fisik, masukkan detail denda di bawah ini:',
                      style: TextStyle(color: PremiumColors.textMuted, fontSize: 13, height: 1.4),
                    ),
                    const SizedBox(height: 16),
                    PremiumTextField(
                      controller: _lateDaysController,
                      label: 'Jumlah Hari Terlambat',
                      placeholder: '0',
                      icon: Icons.access_time_rounded,
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '* Tarif denda keterlambatan default: Rp ${item.pricePerDay.toStringAsFixed(0)} / hari (sama dengan tarif harian)',
                      style: const TextStyle(color: PremiumColors.warning, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    PremiumTextField(
                      controller: _damageFeeController,
                      label: 'Denda Kerusakan / Kehilangan (Rp)',
                      placeholder: '0',
                      icon: Icons.handyman_rounded,
                      keyboardType: TextInputType.number,
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: const Text('Batal', style: TextStyle(color: PremiumColors.textMuted)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PremiumColors.accent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () {
                    final lateDays = double.tryParse(_lateDaysController.text.trim()) ?? 0.0;
                    final damageFee = double.tryParse(_damageFeeController.text.trim()) ?? 0.0;
                    
                    Navigator.pop(context); // Tutup dialog
                    
                    _runAction(
                      () => Provider.of<SellerProvider>(context, listen: false).completeOrder(
                        widget.rental.id,
                        lateDays: lateDays,
                        dendaPerHari: item.pricePerDay,
                        damageFee: damageFee,
                      ),
                      'Penyewaan telah diselesaikan! Saldo berhasil didistribusikan.',
                    );
                  },
                  child: const Text('Konfirmasi Selesai', style: TextStyle(color: PremiumColors.textDark, fontWeight: FontWeight.bold)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final sellerProvider = Provider.of<SellerProvider>(context);
    final currencyFormat = NumberFormat.currency(locale: 'id', symbol: 'Rp ', decimalDigits: 0);
    final dateFormat = DateFormat('dd MMM yyyy, HH:mm');
    final dateOnlyFormat = DateFormat('dd MMM yyyy');

    // Mengambil data rental aktual dari provider untuk mendapatkan status real-time
    final currentRental = sellerProvider.myOrders.firstWhere(
      (r) => r.id == widget.rental.id,
      orElse: () => widget.rental,
    );

    return Scaffold(
      backgroundColor: PremiumColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: PremiumColors.textDark),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Detail Transaksi Masuk',
          style: TextStyle(color: PremiumColors.textDark, fontWeight: FontWeight.bold, fontSize: 18),
        ),
      ),
      body: FutureBuilder<ItemModel?>(
        future: FirestoreService().getItemById(currentRental.itemId),
        builder: (context, itemSnapshot) {
          if (itemSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: PremiumColors.accent));
          }
          final item = itemSnapshot.data;
          if (item == null) {
            return const Center(child: Text('Barang sewa tidak ditemukan.', style: TextStyle(color: PremiumColors.textDark)));
          }

          return FutureBuilder<UserModel?>(
            future: FirestoreService().getUserById(currentRental.customerId),
            builder: (context, userSnapshot) {
              final customer = userSnapshot.data;

              return Stack(
                children: [
                  // Glow Background
                  Positioned(
                    bottom: -100,
                    left: -100,
                    child: Container(
                      width: 300,
                      height: 300,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: PremiumColors.primary.withOpacity(0.06),
                            blurRadius: 100,
                            spreadRadius: 50,
                          ),
                        ],
                      ),
                    ),
                  ),

                  SingleChildScrollView(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Card Status Transaksi & Info Utama
                        PremiumCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'ID Transaksi: #${currentRental.id.substring(0, 8).toUpperCase()}',
                                    style: const TextStyle(color: PremiumColors.textDark, fontSize: 14, fontWeight: FontWeight.bold),
                                  ),
                                  StatusBadge(status: currentRental.status),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Dibuat pada: ${dateFormat.format(currentRental.createdAt)}',
                                style: const TextStyle(color: PremiumColors.textMuted, fontSize: 12),
                              ),
                              const Divider(color: Colors.black12, height: 24),
                              
                              // Detail Singkat Barang
                              Row(
                                children: [
                                  Container(
                                    width: 50,
                                    height: 50,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(10),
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
                                        const SizedBox(height: 4),
                                        Text(
                                          '${currentRental.quantity} unit x ${currentRental.durationDays} hari',
                                          style: const TextStyle(color: PremiumColors.textMuted, fontSize: 12),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Card Penyewa (Customer)
                        if (customer != null) ...[
                          const Text('Informasi Penyewa', style: TextStyle(color: PremiumColors.textDark, fontSize: 16, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 12),
                          PremiumCard(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(0.08),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.person_rounded, color: PremiumColors.primary),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(customer.name, style: const TextStyle(color: PremiumColors.textDark, fontSize: 14, fontWeight: FontWeight.bold)),
                                      const SizedBox(height: 4),
                                      Text('HP: ${customer.phone}', style: const TextStyle(color: PremiumColors.textMuted, fontSize: 12)),
                                      Text('Email: ${customer.email}', style: const TextStyle(color: PremiumColors.textMuted, fontSize: 12)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],

                        // Rincian Rental (Masa Sewa & Lokasi)
                        const Text('Detail Rental', style: TextStyle(color: PremiumColors.textDark, fontSize: 16, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 12),
                        PremiumCard(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            children: [
                              _buildDetailRow(
                                title: 'Metode Serah Terima',
                                value: currentRental.handoverMethod == 'pickup' ? 'Ambil Sendiri (Pickup)' : 'Kirim Paket (Delivery)',
                                isBold: true,
                              ),
                              const Divider(color: Colors.black12, height: 16),
                              _buildDetailRow(
                                title: 'Masa Persewaan',
                                value: '${dateOnlyFormat.format(currentRental.startDate)} s/d ${dateOnlyFormat.format(currentRental.endDate)}',
                              ),
                              const Divider(color: Colors.black12, height: 16),
                              _buildDetailRow(
                                title: 'Lokasi Pengambilan',
                                value: item.location,
                              ),
                              const Divider(color: Colors.black12, height: 16),
                              _buildDetailRow(
                                title: 'Aturan Sewa Barang',
                                value: item.rentalRules,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Rincian Biaya Keuangan (Rule 10 & Transparan)
                        const Text('Rincian Pembayaran', style: TextStyle(color: PremiumColors.textDark, fontSize: 16, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 12),
                        PremiumCard(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildPriceRow('Biaya Sewa Terhitung', currencyFormat.format(currentRental.subtotal)),
                              const SizedBox(height: 10),
                              _buildPriceRow('Jaminan Deposit Jaminan (Dikembalikan)', currencyFormat.format(currentRental.depositAmount)),
                              const SizedBox(height: 10),
                              _buildPriceRow('Potongan Komisi Platform (10%)', '- ${currencyFormat.format(currentRental.platformCommission)}', color: PremiumColors.danger),
                              const Divider(color: Colors.black12, height: 24),
                              
                              if (currentRental.lateFee > 0) ...[
                                _buildPriceRow('Denda Keterlambatan', '+ ${currencyFormat.format(currentRental.lateFee)}', color: PremiumColors.warning),
                                const SizedBox(height: 10),
                              ],
                              if (currentRental.damageFee > 0) ...[
                                _buildPriceRow('Denda Kerusakan', '+ ${currencyFormat.format(currentRental.damageFee)}', color: PremiumColors.warning),
                                const SizedBox(height: 10),
                              ],

                              _buildPriceRow(
                                'Estimasi Bersih Masuk Saldo',
                                currencyFormat.format(currentRental.sellerIncome + currentRental.lateFee + currentRental.damageFee),
                                isAccent: true,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 36),

                        // Aksi Kontekstual Sesuai Alur Status Sewa (Security & Flow Integration)
                        if (_isProcessing)
                          const Center(child: CircularProgressIndicator(color: PremiumColors.accent))
                        else
                          _buildContextualActions(currentRental, item),

                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildDetailRow({required String title, required String value, bool isBold = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Text(title, style: const TextStyle(color: PremiumColors.textMuted, fontSize: 13)),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 3,
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPriceRow(String label, String value, {bool isAccent = false, Color? color}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          flex: 1,
          child: Text(
            label,
            style: TextStyle(
              color: isAccent ? Colors.white : PremiumColors.textMuted,
              fontSize: isAccent ? 14 : 13,
              fontWeight: isAccent ? FontWeight.bold : FontWeight.normal,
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
              color: color ?? (isAccent ? PremiumColors.accent : Colors.white),
              fontSize: isAccent ? 16 : 13,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildContextualActions(RentalModel rental, ItemModel item) {
    switch (rental.status) {
      case 'paid':
        return Row(
          children: [
            Expanded(
              child: PremiumButton(
                text: 'TOLAK',
                gradient: const LinearGradient(colors: [PremiumColors.danger, Color(0xFF7F1D1D)]),
                onPressed: () {
                  _runAction(
                    () => Provider.of<SellerProvider>(context, listen: false).rejectOrder(rental.id),
                    'Pesanan sewa berhasil ditolak. Dana dikembalikan ke Customer.',
                  );
                },
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: PremiumButton(
                text: 'TERIMA PESANAN',
                gradient: const LinearGradient(colors: [PremiumColors.accent, PremiumColors.primary]),
                onPressed: () {
                  _runAction(
                    () => Provider.of<SellerProvider>(context, listen: false).acceptOrder(rental.id),
                    'Pesanan sewa berhasil diterima!',
                  );
                },
              ),
            ),
          ],
        );

      case 'accepted':
        return PremiumButton(
          text: 'TANDAI BARANG SIAP DIAMBIL / DIKIRIM',
          onPressed: () {
            _runAction(
              () => Provider.of<SellerProvider>(context, listen: false).readyHandoverOrder(rental.id),
              'Status pesanan diubah menjadi: Siap Diserahkan.',
            );
          },
        );

      case 'ready_to_handover':
        return PremiumButton(
          text: 'KONFIRMASI BARANG SUDAH DI TANGAN CUSTOMER',
          gradient: const LinearGradient(colors: [PremiumColors.accent, Color(0xFF0F766E)]),
          onPressed: () {
            _runAction(
              () => Provider.of<SellerProvider>(context, listen: false).startRentalPeriod(rental.id),
              'Masa sewa resmi dimulai!',
            );
          },
        );

      case 'active':
      case 'late':
        return PremiumButton(
          text: 'BARANG SUDAH DIKEMBALIKAN (MULAI CEK FISIK)',
          onPressed: () {
            _runAction(
              () => Provider.of<SellerProvider>(context, listen: false).startReturnedChecking(rental.id),
              'Masa sewa diubah ke pemeriksaan kondisi pengembalian.',
            );
          },
        );

      case 'returned_checking':
        return PremiumButton(
          text: 'SELESAIKAN PESANAN SEWA',
          gradient: const LinearGradient(colors: [PremiumColors.accent, PremiumColors.primary]),
          onPressed: () => _showCompleteDialog(item),
        );

      case 'disputed':
        return PremiumCard(
          border: Border.all(color: PremiumColors.warning.withOpacity(0.4)),
          child: const Row(
            children: [
              Icon(Icons.gavel_rounded, color: PremiumColors.warning),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Transaksi ini dalam sengketa (Dispute). Mohon menunggu keputusan final dari Admin.',
                  style: TextStyle(color: PremiumColors.textMuted, fontSize: 13, height: 1.4),
                ),
              ),
            ],
          ),
        );

      default:
        return const SizedBox.shrink();
    }
  }
}
