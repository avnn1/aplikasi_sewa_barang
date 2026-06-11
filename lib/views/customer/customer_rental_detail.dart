import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/customer_provider.dart';
import '../../models/rental_model.dart';
import '../../models/item_model.dart';
import '../../services/firestore_service.dart';
import '../shared/premium_widgets.dart';
import 'customer_payment_view.dart';

class CustomerRentalDetail extends StatefulWidget {
  final RentalModel rental;

  const CustomerRentalDetail({super.key, required this.rental});

  @override
  State<CustomerRentalDetail> createState() => _CustomerRentalDetailState();
}

class _CustomerRentalDetailState extends State<CustomerRentalDetail> {
  ItemModel? _item;
  final _commentController = TextEditingController();
  final _disputeReasonController = TextEditingController();
  final _disputeDescController = TextEditingController();
  double _userRating = 5.0;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _loadItem();
  }

  @override
  void dispose() {
    _commentController.dispose();
    _disputeReasonController.dispose();
    _disputeDescController.dispose();
    super.dispose();
  }

  void _loadItem() async {
    final item = await FirestoreService().getItemById(widget.rental.itemId);
    if (mounted) {
      setState(() => _item = item);
    }
  }

  // Aksi Pengembalian Barang
  void _handleReturnRequest() async {
    final customerProvider = Provider.of<CustomerProvider>(context, listen: false);
    setState(() => _isSubmitting = true);
    try {
      await customerProvider.requestReturn(widget.rental.id);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(backgroundColor: PremiumColors.success, content: Text('Pengembalian barang berhasil diajukan!')),
      );
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: PremiumColors.danger, content: Text('Error: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  // Kirim Review Ulasan
  void _submitReview() async {
    if (_commentController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(backgroundColor: PremiumColors.warning, content: Text('Silakan masukkan ulasan tertulis Anda.')),
      );
      return;
    }

    final customerProvider = Provider.of<CustomerProvider>(context, listen: false);
    setState(() => _isSubmitting = true);
    
    try {
      await customerProvider.submitReview(
        rentalId: widget.rental.id,
        sellerId: widget.rental.sellerId,
        itemId: widget.rental.itemId,
        rating: _userRating,
        comment: _commentController.text.trim(),
      );

      // Ubah status ke completed secara lokal (opsional/notif)
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(backgroundColor: PremiumColors.success, content: Text('Ulasan Anda berhasil dikirim! Terima kasih.')),
      );
      _commentController.clear();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: PremiumColors.danger, content: Text('Gagal mengirim ulasan: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  // Kirim Dispute Komplain
  void _submitDispute() async {
    if (_disputeReasonController.text.trim().isEmpty || _disputeDescController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(backgroundColor: PremiumColors.warning, content: Text('Silakan isi alasan dan deskripsi komplain.')),
      );
      return;
    }

    final customerProvider = Provider.of<CustomerProvider>(context, listen: false);
    setState(() => _isSubmitting = true);

    try {
      await customerProvider.raiseDispute(
        rentalId: widget.rental.id,
        reason: _disputeReasonController.text.trim(),
        description: _disputeDescController.text.trim(),
      );

      Navigator.pop(context); // Tutup modal komplain
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(backgroundColor: PremiumColors.success, content: Text('Komplain berhasil diajukan ke Admin.')),
      );
      Navigator.pop(context); // Tutup detail view
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: PremiumColors.danger, content: Text('Gagal mengajukan komplain: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  // Perpanjang Masa Sewa Dialog
  void _showExtendRentalDialog() {
    DateTime newEndDate = widget.rental.endDate.add(const Duration(days: 1));
    final customerProvider = Provider.of<CustomerProvider>(context, listen: false);

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            int extraDays = newEndDate.difference(widget.rental.endDate).inDays;
            double extraCost = extraDays * widget.rental.subtotal / widget.rental.durationDays;
            
            return AlertDialog(
              backgroundColor: PremiumColors.background,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              title: const Text('Perpanjang Masa Sewa', style: TextStyle(color: PremiumColors.textDark, fontWeight: FontWeight.bold)),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Pilih tanggal selesai sewa baru:', style: TextStyle(color: PremiumColors.textMuted, fontSize: 13)),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: newEndDate,
                        firstDate: widget.rental.endDate.add(const Duration(days: 1)),
                        lastDate: widget.rental.endDate.add(const Duration(days: 90)),
                      );
                      if (picked != null) {
                        setDialogState(() => newEndDate = picked);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: PremiumColors.cardBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.black12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${newEndDate.day}/${newEndDate.month}/${newEndDate.year}',
                            style: const TextStyle(color: PremiumColors.textDark, fontWeight: FontWeight.bold),
                          ),
                          const Icon(Icons.calendar_today_rounded, color: PremiumColors.primary, size: 18),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Divider(color: Colors.black12),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Tambahan Hari', style: TextStyle(color: PremiumColors.textMuted, fontSize: 13)),
                      Text('$extraDays Hari', style: const TextStyle(color: PremiumColors.textDark, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Biaya Tambahan', style: TextStyle(color: PremiumColors.textMuted, fontSize: 13)),
                      Text(
                        'Rp ${extraCost.toStringAsFixed(0)}',
                        style: const TextStyle(color: PremiumColors.accent, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ],
              ),
              actions: [
                TextButton(
                  child: const Text('Batal', style: TextStyle(color: PremiumColors.textMuted)),
                  onPressed: () => Navigator.pop(context),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: PremiumColors.primary),
                  child: const Text('Konfirmasi & Perpanjang', style: TextStyle(color: PremiumColors.textDark)),
                  onPressed: () async {
                    try {
                      await customerProvider.extendRental(
                        rentalId: widget.rental.id,
                        newEndDate: newEndDate,
                        pricePerDay: _item!.pricePerDay,
                      );
                      Navigator.pop(context); // Tutup dialog
                      Navigator.pop(context); // Tutup detail view
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(backgroundColor: PremiumColors.success, content: Text('Sewa sukses diperpanjang!')),
                      );
                    } catch (e) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(backgroundColor: PremiumColors.danger, content: Text('Gagal perpanjang: $e')),
                      );
                    }
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  // Dialog Komplain (Dispute)
  void _showDisputeModal() {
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
              const Text(
                'Ajukan Komplain Platform',
                style: TextStyle(color: PremiumColors.textDark, fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              const Text(
                'Laporkan kendala sewa Anda. Admin akan membantu menengahi sengketa.',
                style: TextStyle(color: PremiumColors.textMuted, fontSize: 12),
              ),
              const SizedBox(height: 20),
              
              PremiumTextField(
                controller: _disputeReasonController,
                label: 'Alasan Utama Komplain',
                placeholder: 'Contoh: Barang rusak, tidak sesuai deskripsi',
                icon: Icons.title_rounded,
              ),
              const SizedBox(height: 16),
              
              PremiumTextField(
                controller: _disputeDescController,
                label: 'Deskripsi Masalah Lengkap',
                placeholder: 'Jelaskan secara rinci kronologi masalah...',
                icon: Icons.description_rounded,
                maxLines: 4,
              ),
              const SizedBox(height: 24),
              
              PremiumButton(
                text: 'KIRIM LAPORAN KE ADMIN',
                onPressed: _submitDispute,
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
    final currencyFormat = NumberFormat.currency(locale: 'id', symbol: 'Rp ', decimalDigits: 0);

    return Scaffold(
      backgroundColor: PremiumColors.background,
      appBar: AppBar(
        title: Text('Sewa #${widget.rental.id.substring(0, 5).toUpperCase()}'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Card Stepper
            PremiumCard(
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Status Transaksi',
                        style: TextStyle(color: PremiumColors.textMuted, fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                      StatusBadge(status: widget.rental.status),
                    ],
                  ),
                  const Divider(color: Colors.black12, height: 28),
                  
                  // Render Custom visual explanation helper
                  _buildStepperVisual(widget.rental.status),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Item Detail Card
            if (_item != null) ...[
              const Text(
                'Barang yang Disewa',
                style: TextStyle(color: PremiumColors.textDark, fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              PremiumCard(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        image: DecorationImage(
                          image: _item!.imageUrls.first.startsWith('data:image') ? MemoryImage(base64Decode(_item!.imageUrls.first.split(',').last)) as ImageProvider : NetworkImage(_item!.imageUrls.first),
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
                            _item!.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: PremiumColors.textDark, fontSize: 15, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${widget.rental.quantity} unit x ${currencyFormat.format(_item!.pricePerDay)}/hari',
                            style: const TextStyle(color: PremiumColors.textMuted, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],

            // Rincian Biaya & Periode
            const Text(
              'Rincian Transaksi',
              style: TextStyle(color: PremiumColors.textDark, fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            PremiumCard(
              child: Column(
                children: [
                  _buildCostItem('Tanggal Mulai', '${widget.rental.startDate.day}/${widget.rental.startDate.month}/${widget.rental.startDate.year}'),
                  _buildCostItem('Tanggal Selesai', '${widget.rental.endDate.day}/${widget.rental.endDate.month}/${widget.rental.endDate.year}'),
                  _buildCostItem('Durasi Sewa', '${widget.rental.durationDays} Hari'),
                  const Divider(color: Colors.black12),
                  _buildCostItem('Subtotal Sewa', currencyFormat.format(widget.rental.subtotal)),
                  _buildCostItem('Deposit Jaminan', currencyFormat.format(widget.rental.depositAmount)),
                  _buildCostItem('Biaya Layanan Platform', currencyFormat.format(widget.rental.serviceFee)),
                  if (widget.rental.lateFee > 0)
                    _buildCostItem('Denda Keterlambatan', currencyFormat.format(widget.rental.lateFee), isWarning: true),
                  if (widget.rental.damageFee > 0)
                    _buildCostItem('Denda Kerusakan', currencyFormat.format(widget.rental.damageFee), isWarning: true),
                  const Divider(color: Colors.black12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total Pembayaran', style: TextStyle(color: PremiumColors.textDark, fontWeight: FontWeight.bold)),
                      Text(
                        currencyFormat.format(widget.rental.totalAmount + widget.rental.lateFee + widget.rental.damageFee),
                        style: const TextStyle(color: PremiumColors.accent, fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Active Actions Panel
            if (widget.rental.status == 'pending_payment') ...[
              PremiumButton(
                text: 'BAYAR SEKARANG',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => CustomerPaymentView(rental: widget.rental),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
            ],

            if (widget.rental.status == 'active') ...[
              Row(
                children: [
                  Expanded(
                    child: PremiumButton(
                      text: 'PERPANJANG SEWA',
                      gradient: PremiumColors.accentGradient,
                      onPressed: _showExtendRentalDialog,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: PremiumButton(
                      text: 'KEMBALIKAN BARANG',
                      isLoading: _isSubmitting,
                      onPressed: _handleReturnRequest,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],

            // Tombol Ajukan Komplain Dispute
            if (widget.rental.status != 'completed' && widget.rental.status != 'cancelled' && widget.rental.status != 'rejected' && widget.rental.status != 'disputed') ...[
              PremiumButton(
                text: 'AJUKAN KOMPLAIN (DISPUTE)',
                gradient: const LinearGradient(colors: [PremiumColors.danger, Color(0xFF990000)]),
                onPressed: _showDisputeModal,
              ),
              const SizedBox(height: 28),
            ],

            // FORM RATING ULASAN (Jika completed)
            if (widget.rental.status == 'completed') ...[
              const Divider(color: Colors.black12, height: 40),
              const Text(
                'Berikan Ulasan & Rating',
                style: TextStyle(color: PremiumColors.textDark, fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              const Text(
                'Bagikan pengalaman Anda menyewa barang ini kepada pengguna lainnya.',
                style: TextStyle(color: PremiumColors.textMuted, fontSize: 12),
              ),
              const SizedBox(height: 16),
              
              PremiumCard(
                child: Column(
                  children: [
                    // Rating Bintang Bar
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(5, (index) {
                        final starVal = index + 1.0;
                        return IconButton(
                          icon: Icon(
                            _userRating >= starVal ? Icons.star_rounded : Icons.star_outline_rounded,
                            color: PremiumColors.warning,
                            size: 36,
                          ),
                          onPressed: () => setState(() => _userRating = starVal),
                        );
                      }),
                    ),
                    const SizedBox(height: 16),
                    
                    PremiumTextField(
                      controller: _commentController,
                      label: 'Ulasan Tertulis',
                      placeholder: 'Bagaimana kondisi barang? Apakah pelayanan penjual memuaskan?',
                      icon: Icons.chat_bubble_outline_rounded,
                      maxLines: 3,
                    ),
                    const SizedBox(height: 20),
                    
                    PremiumButton(
                      text: 'KIRIM ULASAN',
                      isLoading: _isSubmitting,
                      onPressed: _submitReview,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCostItem(String label, String value, {bool isWarning = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: PremiumColors.textMuted, fontSize: 13)),
          Text(
            value,
            style: TextStyle(
              color: isWarning ? PremiumColors.danger : Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepperVisual(String status) {
    int activeStep = 0;
    List<String> stepLabels = ['Dipesan', 'Dibayar', 'Diterima', 'Disewa', 'Kembali', 'Selesai'];

    if (status == 'pending_payment') activeStep = 0;
    if (status == 'paid') activeStep = 1;
    if (status == 'accepted' || status == 'ready_to_handover') activeStep = 2;
    if (status == 'active' || status == 'late') activeStep = 3;
    if (status == 'return_requested' || status == 'returned_checking') activeStep = 4;
    if (status == 'completed') activeStep = 5;

    if (status == 'cancelled' || status == 'rejected') {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.cancel_rounded, color: PremiumColors.danger, size: 20),
          const SizedBox(width: 8),
          Text(
            status == 'cancelled' ? 'Transaksi Dibatalkan' : 'Pesanan Ditolak Penjual',
            style: const TextStyle(color: PremiumColors.danger, fontWeight: FontWeight.bold, fontSize: 14),
          ),
        ],
      );
    }

    if (status == 'disputed') {
      return const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.gavel_rounded, color: PremiumColors.danger, size: 20),
          const SizedBox(width: 8),
          Text(
            'Dalam Peninjauan Sengketa (Admin)',
            style: TextStyle(color: PremiumColors.danger, fontWeight: FontWeight.bold, fontSize: 14),
          ),
        ],
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(stepLabels.length, (index) {
        final isActive = index <= activeStep;
        return Column(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: isActive ? PremiumColors.primaryGradient : null,
                color: isActive ? null : Colors.black12,
              ),
              child: Center(
                child: Text(
                  '${index + 1}',
                  style: TextStyle(color: isActive ? Colors.white : PremiumColors.textMuted, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              stepLabels[index],
              style: TextStyle(
                color: isActive ? PremiumColors.textDark : PremiumColors.textMuted,
                fontSize: 10,
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        );
      }),
    );
  }
}
