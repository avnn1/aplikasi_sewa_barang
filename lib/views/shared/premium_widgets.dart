import 'package:flutter/material.dart';

// ═══════════════════════════════════════════════════════════
// PALET WARNA — INDUSTRIAL BIRU PREMIUM
// Biru tegas + Safety Orange + Slate Netral
// ═══════════════════════════════════════════════════════════
class PremiumColors {
  // Biru Industrial (tegas, kuat, tidak norak)
  static const Color primary = Color(0xFF1D4ED8); // Blue 700 — Biru kuat & tegas
  static const Color primaryDark = Color(0xFF1E3A8A); // Blue 900 — Header gelap
  static const Color primaryLight = Color(0xFFDBEAFE); // Blue 100 — Highlight ringan

  // Aksen Safety Orange
  static const Color accent = Color(0xFFF97316); // Orange 500 — Oren cerah kontras

  // Background & Card
  static const Color background = Color(0xFFF8FAFC); // Slate 50 — Background sangat bersih
  static const Color cardBg = Color(0xFFFFFFFF); // Putih murni

  // Teks
  static const Color textLight = Color(0xFFFFFFFF);
  static const Color textDark = Color(0xFF1E293B); // Slate 800 — Hitam baja
  static const Color textMuted = Color(0xFF94A3B8); // Slate 400 — Abu halus

  // Border
  static const Color border = Color(0xFFE2E8F0); // Slate 200

  // Status
  static const Color success = Color(0xFF22C55E); // Green 500
  static const Color warning = Color(0xFFF59E0B); // Amber 500
  static const Color danger = Color(0xFFEF4444); // Red 500
  static const Color info = Color(0xFF3B82F6); // Blue 500

  // Gradien
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF1D4ED8), Color(0xFF1E3A8A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [cardBg, cardBg],
  );

  static const LinearGradient accentGradient = LinearGradient(
    colors: [Color(0xFFF97316), Color(0xFFEA580C)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}


// ═══════════════════════════════════════════════════════════
// 1. TOMBOL PREMIUM
// ═══════════════════════════════════════════════════════════
class PremiumButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;
  final bool isLoading;
  final IconData? icon;
  final Gradient? gradient;
  final double width;
  final double height;

  const PremiumButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    this.gradient,
    this.width = double.infinity,
    this.height = 46,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        gradient: PremiumColors.primaryGradient,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: PremiumColors.primary.withOpacity(0.25),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          padding: const EdgeInsets.symmetric(horizontal: 20),
        ),
        onPressed: isLoading ? null : onPressed,
        child: isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, color: Colors.white, size: 18),
                    const SizedBox(width: 8),
                  ],
                  Text(
                    text,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// 2. KARTU PREMIUM
// ═══════════════════════════════════════════════════════════
class PremiumCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final double? width;
  final double? height;
  final Border? border;
  final Gradient? gradient;

  const PremiumCard({
    super.key,
    required this.child,
    this.padding,
    this.onTap,
    this.width,
    this.height,
    this.border,
    this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: PremiumColors.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: border ?? Border.all(color: PremiumColors.border, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: padding ?? const EdgeInsets.all(16),
            child: child,
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
// 3. TEXT FIELD PREMIUM
// ═══════════════════════════════════════════════════════════
class PremiumTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String placeholder;
  final IconData? icon;
  final bool isPassword;
  final TextInputType keyboardType;
  final String? Function(String?)? validator;
  final int maxLines;

  const PremiumTextField({
    super.key,
    required this.controller,
    required this.label,
    required this.placeholder,
    this.icon,
    this.isPassword = false,
    this.keyboardType = TextInputType.text,
    this.validator,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: PremiumColors.textDark,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          obscureText: isPassword,
          keyboardType: keyboardType,
          validator: validator,
          maxLines: maxLines,
          style: const TextStyle(color: PremiumColors.textDark, fontSize: 14),
          decoration: InputDecoration(
            hintText: placeholder,
            hintStyle: const TextStyle(color: PremiumColors.textMuted, fontSize: 14),
            prefixIcon: icon != null
                ? Icon(icon, color: PremiumColors.textMuted, size: 20)
                : null,
            filled: true,
            fillColor: PremiumColors.cardBg,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: PremiumColors.border, width: 1),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: PremiumColors.border, width: 1),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: PremiumColors.primary, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: PremiumColors.danger, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════
// 4. STATUS BADGE
// ═══════════════════════════════════════════════════════════
class StatusBadge extends StatelessWidget {
  final String status;

  const StatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    Color color;
    String labelText;

    switch (status) {
      case 'pending_payment':
        color = PremiumColors.warning;
        labelText = 'Belum Bayar';
        break;
      case 'paid':
        color = PremiumColors.info;
        labelText = 'Sudah Bayar';
        break;
      case 'accepted':
        color = PremiumColors.accent;
        labelText = 'Diterima';
        break;
      case 'rejected':
        color = PremiumColors.danger;
        labelText = 'Ditolak';
        break;
      case 'cancelled':
        color = PremiumColors.textMuted;
        labelText = 'Batal';
        break;
      case 'ready_to_handover':
        color = const Color(0xFF8B5CF6); // Violet 500
        labelText = 'Siap Diambil';
        break;
      case 'active':
        color = PremiumColors.success;
        labelText = 'Disewa';
        break;
      case 'return_requested':
        color = PremiumColors.warning;
        labelText = 'Pengajuan Kembali';
        break;
      case 'returned_checking':
        color = const Color(0xFF14B8A6); // Teal 500
        labelText = 'Pemeriksaan';
        break;
      case 'completed':
        color = PremiumColors.success;
        labelText = 'Selesai';
        break;
      case 'late':
        color = PremiumColors.danger;
        labelText = 'Terlambat';
        break;
      case 'disputed':
        color = PremiumColors.danger;
        labelText = 'Komplain';
        break;
      case 'refunded':
        color = const Color(0xFF64748B); // Slate 500
        labelText = 'Refunded';
        break;

      // Item Statuses
      case 'draft':
        color = PremiumColors.textMuted;
        labelText = 'Draft';
        break;
      case 'pending_review':
        color = PremiumColors.warning;
        labelText = 'Menunggu Review';
        break;
      case 'approved':
        color = PremiumColors.success;
        labelText = 'Disetujui';
        break;
      case 'inactive':
        color = PremiumColors.textMuted;
        labelText = 'Nonaktif';
        break;
      case 'rented':
        color = PremiumColors.info;
        labelText = 'Sedang Disewa';
        break;

      default:
        color = PremiumColors.primary;
        labelText = status.toUpperCase();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.25), width: 1),
      ),
      child: Text(
        labelText,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}
