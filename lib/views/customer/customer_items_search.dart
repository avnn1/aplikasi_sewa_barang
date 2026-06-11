import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import '../../providers/customer_provider.dart';
import '../../providers/admin_provider.dart';
import '../../models/item_model.dart';
import '../shared/premium_widgets.dart';
import 'customer_item_detail.dart';

class CustomerItemsSearchView extends StatefulWidget {
  const CustomerItemsSearchView({super.key});

  @override
  State<CustomerItemsSearchView> createState() => _CustomerItemsSearchViewState();
}

class _CustomerItemsSearchViewState extends State<CustomerItemsSearchView> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String? _selectedCategoryId;
  String _selectedLocation = '';
  String _sortBy = 'latest'; // 'latest', 'price_asc', 'price_desc'

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final customerProvider = Provider.of<CustomerProvider>(context);
    final adminProvider = Provider.of<AdminProvider>(context);
    
    // 1. FILTERING DATA SECARA AMAN DI SISI CLIENT
    List<ItemModel> results = customerProvider.activeItems.where((item) {
      final matchesSearch = item.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          item.description.toLowerCase().contains(_searchQuery.toLowerCase());
      
      final matchesCategory = _selectedCategoryId == null || item.categoryId == _selectedCategoryId;
      
      final matchesLocation = _selectedLocation.isEmpty ||
          item.location.toLowerCase().contains(_selectedLocation.toLowerCase());
      
      return matchesSearch && matchesCategory && matchesLocation;
    }).toList();

    // 2. SORTING DATA
    if (_sortBy == 'price_asc') {
      results.sort((a, b) => a.pricePerDay.compareTo(b.pricePerDay));
    } else if (_sortBy == 'price_desc') {
      results.sort((a, b) => b.pricePerDay.compareTo(a.pricePerDay));
    } else {
      results.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }

    final currencyFormat = NumberFormat.currency(locale: 'id', symbol: 'Rp ', decimalDigits: 0);

    return Scaffold(
      backgroundColor: PremiumColors.background,
      appBar: AppBar(
        title: const Text('Pencarian Barang'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20.0),
        child: Column(
          children: [
            // Search Input
            PremiumTextField(
              controller: _searchController,
              label: '',
              placeholder: 'Ketik nama barang...',
              icon: Icons.search_rounded,
              validator: null,
            ),
            const SizedBox(height: 12),

            // Live Update Query
            Row(
              children: [
                Expanded(
                  child: PremiumTextField(
                    controller: TextEditingController(text: _selectedLocation),
                    label: '',
                    placeholder: 'Filter Lokasi (misal: Bandung)',
                    icon: Icons.location_on_outlined,
                    validator: null,
                  ),
                ),
                const SizedBox(width: 12),
                
                // Urutan / Sorting Dropdown
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: PremiumColors.cardBg.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.black.withOpacity(0.08)),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _sortBy,
                      dropdownColor: PremiumColors.cardBg,
                      icon: const Icon(Icons.swap_vert_rounded, color: PremiumColors.accent),
                      items: const [
                        DropdownMenuItem(value: 'latest', child: Text('Terbaru', style: TextStyle(fontSize: 13))),
                        DropdownMenuItem(value: 'price_asc', child: Text('Harga Terendah', style: TextStyle(fontSize: 13))),
                        DropdownMenuItem(value: 'price_desc', child: Text('Harga Tertinggi', style: TextStyle(fontSize: 13))),
                      ],
                      onChanged: (val) {
                        if (val != null) setState(() => _sortBy = val);
                      },
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Listen to typing query
            Row(
              children: [
                Expanded(
                  child: PremiumButton(
                    text: 'CARI',
                    height: 44,
                    onPressed: () {
                      setState(() {
                        _searchQuery = _searchController.text;
                      });
                    },
                  ),
                ),
                if (_searchQuery.isNotEmpty || _selectedCategoryId != null || _selectedLocation.isNotEmpty) ...[
                  const SizedBox(width: 12),
                  IconButton(
                    icon: const Icon(Icons.refresh_rounded, color: PremiumColors.danger),
                    onPressed: () {
                      setState(() {
                        _searchController.clear();
                        _searchQuery = '';
                        _selectedCategoryId = null;
                        _selectedLocation = '';
                      });
                    },
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),

            // Category Chips
            SizedBox(
              height: 38,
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
                    child: ChoiceChip(
                      selected: isSelected,
                      label: Text(isAll ? 'Semua Kategori' : cat!.name),
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : PremiumColors.textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                      selectedColor: PremiumColors.primary,
                      backgroundColor: PremiumColors.cardBg.withOpacity(0.4),
                      onSelected: (_) {
                        setState(() {
                          _selectedCategoryId = isAll ? null : cat!.id;
                        });
                      },
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 20),

            // Results Grid
            Expanded(
              child: results.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.search_off_rounded, color: Colors.black.withOpacity(0.2), size: 64),
                          const SizedBox(height: 12),
                          const Text(
                            'Barang tidak ditemukan.',
                            style: TextStyle(color: PremiumColors.textMuted, fontSize: 14),
                          ),
                        ],
                      ),
                    )
                  : GridView.builder(
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        childAspectRatio: 0.72,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                      ),
                      itemCount: results.length,
                      itemBuilder: (context, index) {
                        final item = results[index];
                        return GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => CustomerItemDetail(item: item),
                              ),
                            );
                          },
                          child: PremiumCard(
                            padding: EdgeInsets.zero,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 11,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                                      image: DecorationImage(
                                        image: item.imageUrls.first.startsWith('data:image')
                                            ? MemoryImage(base64Decode(item.imageUrls.first.split(',').last)) as ImageProvider
                                            : NetworkImage(item.imageUrls.first),
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 10,
                                  child: Padding(
                                    padding: const EdgeInsets.all(12.0),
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
                                                fontWeight: FontWeight.bold,
                                                fontSize: 14,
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
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              currencyFormat.format(item.pricePerDay),
                                              style: const TextStyle(
                                                color: PremiumColors.primary,
                                                fontWeight: FontWeight.w900,
                                                fontSize: 14,
                                              ),
                                            ),
                                            const Text(
                                              '/ hari',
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
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
