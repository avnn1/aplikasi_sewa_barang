import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/customer_provider.dart';
import '../../models/rental_model.dart';
import '../../models/item_model.dart';
import '../../services/firestore_service.dart';
import '../shared/premium_widgets.dart';

class CustomerPaymentView extends StatefulWidget {
  final RentalModel rental;

  const CustomerPaymentView({super.key, required this.rental});

  @override
  State<CustomerPaymentView> createState() => _CustomerPaymentViewState();
}

class _CustomerPaymentViewState extends State<CustomerPaymentView> {
  String _selectedMethod = 'BCA Transfer';
  bool _isProcessing = false;
  ItemModel? _item;

  @override
  void initState() {
    super.initState();
    _loadItem();
  }

  void _loadItem() async {
    final item = await FirestoreService().getItemById(widget.rental.itemId);
    if (mounted) {
      setState(() => _item = item);
    }
  }

  void _processPayment() async {
    setState(() => _isProcessing = true);
    
    // Simulasi loading memproses otorisasi perbankan/e-wallet selama 2 detik
    await Future.delayed(const Duration(seconds: 2));

    if (!mounted) return;
    
    final customerProvider = Provider.of<CustomerProvider>(context, listen: false);

    try {
      // 1. Simpan data pembayaran & update status transaksi sewa ke 'paid'
      await customerProvider.payRentalOrder(
        rentalId: widget.rental.id,
        amount: widget.rental.totalAmount,
        paymentMethod: _selectedMethod,
      );

      if (!mounted) return;

      setState(() => _isProcessing = false);

      // Tampilkan Modal Dialog Sukses Premium
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) {
          return Dialog(
            backgroundColor: PremiumColors.background,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            child: Padding(
              padding: const EdgeInsets.all(28.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: const BoxDecoration(
                      color: PremiumColors.success,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.check_rounded, color: Colors.white, size: 36),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Pembayaran Sukses',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Pembayaran Anda telah sukses diverifikasi otomatis. Status pesanan dikirim ke Penjual untuk dikonfirmasi.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: PremiumColors.textMuted, fontSize: 13, height: 1.5),
                  ),
                  const SizedBox(height: 24),
                  PremiumButton(
                    text: 'KEMBALI KE RIWAYAT',
                    onPressed: () {
                      Navigator.pop(context); // Tutup dialog
                      Navigator.pop(context); // Tutup payment view
                      Navigator.pop(context); // Tutup detail view
                    },
                  ),
                ],
              ),
            ),
          );
        },
      );
    } catch (e) {
      setState(() => _isProcessing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: PremiumColors.danger,
          content: Text('Pembayaran gagal diproses: $e', style: const TextStyle(color: PremiumColors.textDark)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(locale: 'id', symbol: 'Rp ', decimalDigits: 0);

    return Scaffold(
      backgroundColor: PremiumColors.background,
      appBar: AppBar(
        title: const Text('Pembayaran'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Info Transaksi Ringkasan
                const Text(
                  'Rincian Tagihan',
                  style: TextStyle(color: PremiumColors.textDark, fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                
                PremiumCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_item != null) ...[
                        Text(
                          _item!.name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${widget.rental.quantity} unit x ${widget.rental.durationDays} hari sewa',
                          style: const TextStyle(color: PremiumColors.textMuted, fontSize: 12),
                        ),
                        const Divider(color: Colors.black12, height: 24),
                      ],
                      _buildSummaryRow('Subtotal Sewa', currencyFormat.format(widget.rental.subtotal)),
                      _buildSummaryRow('Deposit Jaminan', currencyFormat.format(widget.rental.depositAmount)),
                      _buildSummaryRow('Biaya Layanan Platform', currencyFormat.format(widget.rental.serviceFee)),
                      const Divider(color: Colors.black12, height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Total Pembayaran',
                            style: TextStyle(color: PremiumColors.textDark, fontSize: 15, fontWeight: FontWeight.bold),
                          ),
                          Flexible(
                            child: Text(
                              currencyFormat.format(widget.rental.totalAmount),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: PremiumColors.accent,
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),

                // Pilih Metode Pembayaran
                const Text(
                  'Metode Pembayaran',
                  style: TextStyle(color: PremiumColors.textDark, fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),

                _buildPaymentMethodTile('BCA Transfer', Icons.account_balance_rounded),
                const SizedBox(height: 10),
                _buildPaymentMethodTile('Mandiri Virtual Account', Icons.account_balance_rounded),
                const SizedBox(height: 10),
                _buildPaymentMethodTile('GoPay E-Wallet', Icons.wallet_rounded),
                const SizedBox(height: 10),
                _buildPaymentMethodTile('OVO E-Wallet', Icons.wallet_rounded),
                const SizedBox(height: 100), // Spacing extra
              ],
            ),
          ),

          // Sticky Bottom Bayar Panel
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
                text: 'KONFIRMASI & BAYAR',
                isLoading: _isProcessing,
                onPressed: _processPayment,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            flex: 1,
            child: Text(label, style: const TextStyle(color: PremiumColors.textMuted, fontSize: 13)),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 1,
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: PremiumColors.textDark, fontSize: 13, fontWeight: FontWeight.bold)
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentMethodTile(String name, IconData icon) {
    final isSelected = _selectedMethod == name;

    return GestureDetector(
      onTap: () => setState(() => _selectedMethod = name),
      child: PremiumCard(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        border: Border.all(
          color: isSelected ? PremiumColors.primary : Colors.black.withOpacity(0.08),
          width: isSelected ? 1.5 : 1.0,
        ),
        child: Row(
          children: [
            Icon(icon, color: isSelected ? PremiumColors.primary : PremiumColors.textMuted, size: 24),
            const SizedBox(width: 14),
            Text(
              name,
              style: TextStyle(
                color: isSelected ? Colors.white : PremiumColors.textMuted,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                fontSize: 14,
              ),
            ),
            const Spacer(),
            if (isSelected)
              const Icon(Icons.radio_button_checked_rounded, color: PremiumColors.primary)
            else
              const Icon(Icons.radio_button_off_rounded, color: PremiumColors.textMuted),
          ],
        ),
      ),
    );
  }
}
