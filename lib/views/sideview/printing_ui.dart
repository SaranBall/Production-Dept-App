// lib/views/sideview/printing_ui.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/product_model.dart';
import 'printscan_ui.dart';

class PrintingUI extends StatefulWidget {
  final String userId;
  final String userName;

  const PrintingUI({
    super.key,
    required this.userId,
    required this.userName,
  });

  @override
  State<PrintingUI> createState() => _PrintingUIState();
}

class _PrintingUIState extends State<PrintingUI> {
  ProductModel? _selectedProduct;
  final TextEditingController _typeAheadController = TextEditingController();

  List<ProductModel> _allProducts = [];
  bool _isLoadingProducts = true;

  @override
  void initState() {
    super.initState();
    _fetchProductsFromFirestore();
  }

  Future<void> _fetchProductsFromFirestore() async {
    try {
      // 1. ดึงข้อมูลจากคอลเลกชัน 'production_jobs'
      QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('production_jobs')
          .get();

      List<ProductModel> loadedProducts = snapshot.docs.map((doc) {
        return ProductModel.fromFirestore(doc);
      }).toList();

      setState(() {
        _allProducts = loadedProducts;
        _isLoadingProducts = false;
      });
    } catch (e) {
      setState(() {
        _isLoadingProducts = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('เกิดข้อผิดพลาดในการโหลดข้อมูลสินค้า: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Printing'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: _isLoadingProducts
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'ค้นหารหัสสินค้า (Product Code)',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 8),

                  Autocomplete<ProductModel>(
                    optionsBuilder: (TextEditingValue textEditingValue) {
                      if (textEditingValue.text.isEmpty) {
                        return const Iterable<ProductModel>.empty();
                      }
                      return _allProducts.where((ProductModel option) {
                        return option.productCode.toLowerCase().contains(
                              textEditingValue.text.toLowerCase(),
                            );
                      });
                    },
                    displayStringForOption: (ProductModel option) =>
                        option.productCode,
                    fieldViewBuilder:
                        (
                          context,
                          textEditingController,
                          focusNode,
                          onFieldSubmitted,
                        ) {
                          return TextField(
                            controller: textEditingController,
                            focusNode: focusNode,
                            decoration: InputDecoration(
                              hintText: 'พิมพ์รหัสสินค้า...',
                              prefixIcon: const Icon(Icons.search),
                              suffixIcon: textEditingController.text.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.clear),
                                      onPressed: () {
                                        textEditingController.clear();
                                        setState(() {
                                          _selectedProduct = null;
                                        });
                                      },
                                    )
                                  : null,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderSide: const BorderSide(
                                  color: Colors.blue,
                                  width: 2,
                                ),
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          );
                        },
                    onSelected: (ProductModel selection) {
                      setState(() {
                        _selectedProduct = selection;
                      });
                    },
                  ),

                  const SizedBox(height: 24),

                  if (_selectedProduct != null) ...[
                    Card(
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      color: Colors.blue.shade50,
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.info_outline, color: Colors.blue),
                                SizedBox(width: 8),
                                Text(
                                  'รายละเอียดชิ้นงาน',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue,
                                  ),
                                ),
                              ],
                            ),
                            const Divider(color: Colors.blue),
                            const SizedBox(height: 8),
                            _buildInfoRow(
                              'Customer:',
                              _selectedProduct!.customer,
                            ),
                            _buildInfoRow(
                              'Product Name:',
                              _selectedProduct!.productName,
                            ),
                            _buildInfoRow(
                              'Number of colors:',
                              '${_selectedProduct!.numberOfColors} สี',
                            ),
                            _buildInfoRow(
                              'จำนวนบล็อกทั้งหมดที่ต้องสแกน:',
                              '${_selectedProduct!.molds.length} บล็อกพิมพ์',
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Spacer(),

                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: const Icon(Icons.qr_code_scanner),
                        label: const Text(
                          'Select to Scan',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) => PrintScanUI(
                                product: _selectedProduct!,
                                userId: widget.userId,
                                userName: widget.userName,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                  ] else ...[
                    const Expanded(
                      child: Center(
                        child: Text(
                          'กรุณาพิมพ์เลือก Product Code ด้านบน\nเพื่อดูรายละเอียดงานก่อนกดสแกน',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey, fontSize: 14),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.black54,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              color: Colors.black87,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}