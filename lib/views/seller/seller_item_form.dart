import 'dart:io';
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/seller_provider.dart';
import '../../models/item_model.dart';
import '../../models/category_model.dart';
import '../../services/firestore_service.dart';
import '../shared/premium_widgets.dart';

class SellerItemForm extends StatefulWidget {
  final ItemModel? item;

  const SellerItemForm({super.key, this.item});

  @override
  State<SellerItemForm> createState() => _SellerItemFormState();
}

class _SellerItemFormState extends State<SellerItemForm> {
  final _formKey = GlobalKey<FormState>();
  
  late TextEditingController _nameController;
  late TextEditingController _descController;
  late TextEditingController _priceController;
  late TextEditingController _depositController;
  late TextEditingController _stockController;
  late TextEditingController _locationController;
  late TextEditingController _rulesController;
  
  String? _selectedCategoryId;
  List<String> _imageUrls = [];
  bool _isSaving = false;

  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.item?.name ?? '');
    _descController = TextEditingController(text: widget.item?.description ?? '');
    _priceController = TextEditingController(text: widget.item != null ? widget.item!.pricePerDay.toStringAsFixed(0) : '');
    _depositController = TextEditingController(text: widget.item != null ? widget.item!.depositAmount.toStringAsFixed(0) : '');
    _stockController = TextEditingController(text: widget.item != null ? widget.item!.stock.toString() : '1');
    _locationController = TextEditingController(text: widget.item?.location ?? '');
    _rulesController = TextEditingController(text: widget.item?.rentalRules ?? '');
    _selectedCategoryId = widget.item?.categoryId;
    _imageUrls = widget.item != null ? List.from(widget.item!.imageUrls) : [];
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _priceController.dispose();
    _depositController.dispose();
    _stockController.dispose();
    _locationController.dispose();
    _rulesController.dispose();
    super.dispose();
  }

  Future<void> _pickAndUploadImage() async {
    final picker = ImagePicker();
    // Kompresi ekstra kuat agar muat di database Firestore (Limit 1 MB)
    final pickedFile = await picker.pickImage(source: ImageSource.gallery, imageQuality: 25, maxWidth: 600);

    if (pickedFile == null) return;

    setState(() => _isUploading = true);

    try {
      final bytes = await pickedFile.readAsBytes();
      final base64String = base64Encode(bytes);
      
      // Menggunakan skema Data URI standar agar bisa dibedakan dengan URL biasa
      final imageUrl = 'data:image/jpeg;base64,$base64String';

      setState(() {
        _imageUrls.add(imageUrl);
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: PremiumColors.danger,
            content: Text('Gagal memproses gambar: $e', style: const TextStyle(color: PremiumColors.textDark)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  void _saveItem() async {
    if (!_formKey.currentState!.validate()) return;
    
    if (_selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: PremiumColors.warning,
          content: Text('Silakan pilih kategori barang Terlebih dahulu.', style: TextStyle(color: PremiumColors.textDark)),
        ),
      );
      return;
    }

    if (_imageUrls.isEmpty) {
      // Default placeholder premium
      _imageUrls.add('https://images.unsplash.com/photo-1540555700478-4be289fbecef?w=500');
    }

    setState(() => _isSaving = true);

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final seller = Provider.of<SellerProvider>(context, listen: false);

    try {
      if (widget.item == null) {
        // Mode Tambah
        await seller.addSellerItem(
          categoryId: _selectedCategoryId!,
          name: _nameController.text.trim(),
          description: _descController.text.trim(),
          pricePerDay: double.parse(_priceController.text.trim()),
          depositAmount: double.parse(_depositController.text.trim()),
          stock: int.parse(_stockController.text.trim()),
          location: _locationController.text.trim(),
          rentalRules: _rulesController.text.trim(),
          imageUrls: _imageUrls,
          profile: auth.sellerProfile!,
        );
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: PremiumColors.success,
            content: Text('Barang berhasil diajukan dan sedang menunggu persetujuan admin.', style: TextStyle(color: PremiumColors.textDark)),
          ),
        );
      } else {
        // Mode Edit
        final updated = ItemModel(
          id: widget.item!.id,
          sellerId: widget.item!.sellerId,
          categoryId: _selectedCategoryId!,
          name: _nameController.text.trim(),
          description: _descController.text.trim(),
          pricePerDay: double.parse(_priceController.text.trim()),
          depositAmount: double.parse(_depositController.text.trim()),
          stock: int.parse(_stockController.text.trim()),
          location: _locationController.text.trim(),
          rentalRules: _rulesController.text.trim(),
          status: widget.item!.status == 'rejected' ? 'pending_review' : widget.item!.status, // Jika ditolak lalu diedit, ajukan review lagi
          rejectionReason: widget.item!.status == 'rejected' ? null : widget.item!.rejectionReason,
          imageUrls: _imageUrls,
          createdAt: widget.item!.createdAt,
          updatedAt: DateTime.now(),
        );

        await seller.updateSellerItem(updated);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: PremiumColors.success,
            content: Text('Detail barang berhasil diperbarui!', style: TextStyle(color: PremiumColors.textDark)),
          ),
        );
      }

      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: PremiumColors.danger,
          content: Text('Gagal menyimpan barang: $e', style: const TextStyle(color: PremiumColors.textDark)),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _deleteItem() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: PremiumColors.cardBg,
        title: const Text('Hapus Barang', style: TextStyle(color: PremiumColors.textDark)),
        content: const Text('Apakah Anda yakin ingin menghapus barang sewa ini dari toko Anda?', style: TextStyle(color: PremiumColors.textMuted)),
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

    if (confirm == true && widget.item != null) {
      setState(() => _isSaving = true);
      try {
        await Provider.of<SellerProvider>(context, listen: false).deleteSellerItem(widget.item!.id);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: PremiumColors.success,
            content: Text('Barang berhasil dihapus dari toko.', style: TextStyle(color: PremiumColors.textDark)),
          ),
        );
        Navigator.pop(context);
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: PremiumColors.danger,
            content: Text('Gagal menghapus barang: $e', style: const TextStyle(color: PremiumColors.textDark)),
          ),
        );
      } finally {
        if (mounted) setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.item != null;

    return Scaffold(
      backgroundColor: PremiumColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: PremiumColors.textDark),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          isEdit ? 'Ubah Barang Sewa' : 'Tambah Barang Sewa',
          style: const TextStyle(color: PremiumColors.textDark, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        actions: [
          if (isEdit)
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded, color: PremiumColors.danger),
              onPressed: _deleteItem,
            ),
        ],
      ),
      body: Stack(
        children: [
          // Latar Belakang Efek Glow
          Positioned(
            top: -150,
            right: -100,
            child: Container(
              width: 350,
              height: 350,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: PremiumColors.accent.withOpacity(0.08),
                    blurRadius: 120,
                  ),
                ],
              ),
            ),
          ),
          
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Banner Info jika ditolak
                    if (isEdit && widget.item!.status == 'rejected')
                      Padding(
                        padding: const EdgeInsets.only(bottom: 20.0),
                        child: PremiumCard(
                          border: Border.all(color: PremiumColors.danger.withOpacity(0.5)),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Icon(Icons.gavel_rounded, color: PremiumColors.danger, size: 20),
                                  SizedBox(width: 8),
                                  Text(
                                    'Ditolak oleh Admin',
                                    style: TextStyle(color: PremiumColors.textDark, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Alasan penolakan: ${widget.item!.rejectionReason ?? "Tidak ditentukan"}',
                                style: const TextStyle(color: PremiumColors.textMuted, fontSize: 13, height: 1.4),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Silakan perbarui detail barang di bawah ini untuk mengajukan verifikasi kembali.',
                                style: TextStyle(color: PremiumColors.warning, fontSize: 12, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                      ),

                    const Text(
                      'Detail Katalog',
                      style: TextStyle(color: PremiumColors.textDark, fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 14),

                    // Input Nama Barang
                    PremiumTextField(
                      controller: _nameController,
                      label: 'Nama Barang',
                      placeholder: 'Contoh: Kamera Sony a7 III',
                      icon: Icons.shopping_bag_outlined,
                      validator: (v) => v == null || v.isEmpty ? 'Nama barang tidak boleh kosong.' : null,
                    ),
                    const SizedBox(height: 16),

                    // Dropdown Kategori Barang
                    StreamBuilder<List<CategoryModel>>(
                      stream: FirestoreService().streamCategories(),
                      builder: (context, snapshot) {
                        final list = snapshot.data ?? [];
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.black.withOpacity(0.08), width: 1.5),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButtonFormField<String>(
                              dropdownColor: PremiumColors.cardBg,
                              value: _selectedCategoryId,
                              hint: const Text('Pilih Kategori Barang', style: TextStyle(color: PremiumColors.textMuted, fontSize: 14)),
                              style: const TextStyle(color: PremiumColors.textDark, fontSize: 14),
                              icon: const Icon(Icons.keyboard_arrow_down_rounded, color: PremiumColors.textMuted),
                              items: list.map((cat) {
                                return DropdownMenuItem<String>(
                                  value: cat.id,
                                  child: Text(cat.name),
                                );
                              }).toList(),
                              onChanged: (val) {
                                setState(() => _selectedCategoryId = val);
                              },
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                                prefixIcon: Icon(Icons.category_outlined, color: PremiumColors.textMuted),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 16),

                    // Input Deskripsi Barang
                    PremiumTextField(
                      controller: _descController,
                      label: 'Deskripsi Produk',
                      placeholder: 'Spesifikasi produk, kondisi fisik, & kelengkapan paket sewa...',
                      icon: Icons.description_outlined,
                      maxLines: 4,
                      validator: (v) => v == null || v.isEmpty ? 'Deskripsi tidak boleh kosong.' : null,
                    ),
                    const SizedBox(height: 16),

                    // Baris Harga & Jaminan Jaminan Deposit
                    Row(
                      children: [
                        Expanded(
                          child: PremiumTextField(
                            controller: _priceController,
                            label: 'Tarif Sewa (per hari)',
                            placeholder: 'Rp',
                            icon: Icons.sell_outlined,
                            keyboardType: TextInputType.number,
                            validator: (v) {
                              if (v == null || v.isEmpty) return 'Wajib diisi';
                              if (double.tryParse(v) == null) return 'Angka tidak valid';
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: PremiumTextField(
                            controller: _depositController,
                            label: 'Jaminan Deposit',
                            placeholder: 'Rp',
                            icon: Icons.security_rounded,
                            keyboardType: TextInputType.number,
                            validator: (v) {
                              if (v == null || v.isEmpty) return 'Wajib diisi';
                              if (double.tryParse(v) == null) return 'Angka tidak valid';
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Baris Stok & Lokasi
                    Row(
                      children: [
                        Expanded(
                          child: PremiumTextField(
                            controller: _stockController,
                            label: 'Stok Barang',
                            placeholder: '1',
                            icon: Icons.inventory_2_outlined,
                            keyboardType: TextInputType.number,
                            validator: (v) {
                              if (v == null || v.isEmpty) return 'Wajib';
                              final n = int.tryParse(v);
                              if (n == null || n < 1) return 'Stok min 1';
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: PremiumTextField(
                            controller: _locationController,
                            label: 'Lokasi Pengambilan',
                            placeholder: 'Contoh: Bandung',
                            icon: Icons.location_on_outlined,
                            validator: (v) => v == null || v.isEmpty ? 'Lokasi wajib diisi' : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Input Aturan Sewa
                    PremiumTextField(
                      controller: _rulesController,
                      label: 'Aturan & Persyaratan Sewa',
                      placeholder: 'Contoh: Wajib meninggalkan KTP asli saat serah terima barang.',
                      icon: Icons.rule_rounded,
                      maxLines: 2,
                      validator: (v) => v == null || v.isEmpty ? 'Aturan sewa wajib ditulis' : null,
                    ),
                    const SizedBox(height: 24),

                    // Manajemen Galeri Gambar (Rule 9 & Keamanan)
                    const Text(
                      'Galeri Foto Barang',
                      style: TextStyle(color: PremiumColors.textDark, fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Tambahkan minimal 1 foto berkualitas agar barang dilirik penyewa',
                      style: TextStyle(color: PremiumColors.textMuted, fontSize: 12),
                    ),
                    const SizedBox(height: 14),

                    // Tampilan List Gambar Horizontal
                    SizedBox(
                      height: 100,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          ..._imageUrls.map((url) {
                            return Container(
                              margin: const EdgeInsets.only(right: 12),
                              width: 100,
                              height: 100,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Colors.black.withOpacity(0.08), width: 1.5),
                              ),
                              child: Stack(
                                children: [
                                  // Gambar menggunakan Image.memory untuk base64 atau Image.network untuk URL
                                  Positioned.fill(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(14.5),
                                      child: url.startsWith('data:image')
                                          ? Image.memory(
                                              base64Decode(url.split(',').last),
                                              fit: BoxFit.cover,
                                              errorBuilder: (context, error, stackTrace) => const Center(child: Icon(Icons.broken_image, color: Colors.grey, size: 30)),
                                            )
                                          : Image.network(
                                              url,
                                              fit: BoxFit.cover,
                                              errorBuilder: (context, error, stackTrace) {
                                                return const Center(child: Icon(Icons.broken_image, color: Colors.grey, size: 30));
                                              },
                                              loadingBuilder: (context, child, loadingProgress) {
                                                if (loadingProgress == null) return child;
                                                return const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)));
                                              },
                                            ),
                                    ),
                                  ),
                                  
                                  // Tombol hapus
                                  Positioned(
                                    top: 4,
                                    right: 4,
                                    child: GestureDetector(
                                      onTap: () {
                                        setState(() {
                                          _imageUrls.remove(url);
                                        });
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.all(4),
                                        decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                                        child: const Icon(Icons.close, color: Colors.white, size: 14),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                          
                          // Tombol Tambah Gambar
                          GestureDetector(
                            onTap: _isUploading ? null : _pickAndUploadImage,
                            child: Container(
                              width: 100,
                              height: 100,
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.08),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Colors.black.withOpacity(0.08), width: 1.5),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  if (_isUploading)
                                    const Padding(
                                      padding: EdgeInsets.all(8.0),
                                      child: SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: CircularProgressIndicator(color: PremiumColors.accent, strokeWidth: 2),
                                      ),
                                    )
                                  else ...[
                                    const Icon(Icons.add_photo_alternate_outlined, color: PremiumColors.accent, size: 28),
                                    const SizedBox(height: 4),
                                    const Text(
                                      'Tambah Foto',
                                      style: TextStyle(color: PremiumColors.textMuted, fontSize: 11, fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 36),

                    // Tombol Aksi Simpan
                    PremiumButton(
                      text: isEdit ? 'SIMPAN PERUBAHAN BARANG' : 'AJUKAN VERIFIKASI BARANG',
                      isLoading: _isSaving,
                      onPressed: _saveItem,
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
