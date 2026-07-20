import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class HistoryUI extends StatefulWidget {
  const HistoryUI({super.key});

  @override
  State<HistoryUI> createState() => _HistoryUIState();
}

class _HistoryUIState extends State<HistoryUI> {
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text('ประวัติการผลิต (History)'),
        backgroundColor: Colors.blueGrey.shade800,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // 🔍 ช่องค้นหา
          Container(
            padding: const EdgeInsets.all(12.0),
            color: Colors.white,
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'ค้นหาด้วยรหัสสินค้า, ชื่อสินค้า หรือลูกค้า...',
                prefixIcon: const Icon(Icons.search, color: Colors.blueGrey),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          setState(() {
                            _searchController.clear();
                            _searchQuery = '';
                          });
                        },
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Colors.blueGrey.shade700, width: 2),
                ),
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value.trim().toLowerCase();
                });
              },
            ),
          ),

          // 📋 รายการประวัติสแกนจาก Subcollection "runs" ทั้งหมด
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collectionGroup('runs')
                  .orderBy('updated_at', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('เกิดข้อผิดพลาด: ${snapshot.error}'));
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final docs = snapshot.data?.docs ?? [];

                // กรองข้อมูลตาม Search Query
                final filteredDocs = docs.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final productCode = (data['productCode'] ?? '').toString().toLowerCase();
                  final productName = (data['productName'] ?? data['product_name'] ?? '').toString().toLowerCase();
                  final customer = (data['customer'] ?? data['Customer'] ?? '').toString().toLowerCase();

                  return productCode.contains(_searchQuery) ||
                      productName.contains(_searchQuery) ||
                      customer.contains(_searchQuery);
                }).toList();

                if (filteredDocs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.history_toggle_off, size: 64, color: Colors.grey.shade400),
                        const SizedBox(height: 12),
                        Text(
                          _searchQuery.isEmpty
                              ? 'ยังไม่มีประวัติการสแกนในระบบ'
                              : 'ไม่พบรายการที่ค้นหา "$_searchQuery"',
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 16),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: filteredDocs.length,
                  itemBuilder: (context, index) {
                    final doc = filteredDocs[index];
                    final data = doc.data() as Map<String, dynamic>;

                    final String productCode = data['productCode'] ?? 'ไม่ระบุรหัส';
                    final String productName = data['productName'] ?? data['product_name'] ?? '-';
                    final String customer = data['customer'] ?? data['Customer'] ?? '-';
                    final int runNumber = data['run_number'] ?? 1;
                    
                    final List molds = (data['molds'] ?? data['scanned_molds'] ?? []) as List;
                    final String operatorName = data['scanned_by_name'] ?? data['operator_name'] ?? data['last_updated_by'] ?? 'ไม่ระบุชื่อ';

                    int scannedCount = molds.where((m) => m['status'] == 'scanned').length;
                    bool isComplete = molds.isNotEmpty && scannedCount == molds.length;

                    Timestamp? updatedAtTimestamp = (data['updated_at'] ?? data['started_at']) as Timestamp?;
                    String formattedDate = updatedAtTimestamp != null
                        ? DateFormat('dd/MM/yyyy HH:mm น.').format(updatedAtTimestamp.toDate())
                        : 'ไม่ระบุเวลา';

                    return Card(
                      elevation: 2,
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: isComplete ? Colors.green.shade300 : Colors.orange.shade300,
                          width: 1,
                        ),
                      ),
                      child: ExpansionTile(
                        // 🛠️ ปรับ Padding ภายในให้กระชับขึ้น
                        tilePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        leading: CircleAvatar(
                          backgroundColor: isComplete ? Colors.green.shade100 : Colors.orange.shade100,
                          child: Icon(
                            isComplete ? Icons.check_circle : Icons.pending,
                            color: isComplete ? Colors.green.shade800 : Colors.orange.shade800,
                          ),
                        ),
                        
                        // 🛠️ แก้ไขหลัก: นำโครงสร้าง Header + Subtitle มารวมใน Title ตัวเดียวเพื่อจัด Layout คุม Flex ได้เป๊ะที่สุด
                        title: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Header Row: รหัสสินค้า + Run Number Badge
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    productCode,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis, // 👈 ตัดคำใส่ ... เมื่อยาวเกิน
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.blueGrey.shade100,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    'Run #$runNumber',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.blueGrey.shade900,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),

                            // Subtitle Details
                            Text(
                              'สินค้า: $productName',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 13, color: Colors.grey.shade800),
                            ),
                            Text(
                              'ลูกค้า: $customer',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12, color: Colors.grey),
                            ),
                            Text(
                              'ผู้ดำเนินการ: $operatorName',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 11, color: Colors.blueGrey.shade700),
                            ),
                            const SizedBox(height: 6),

                            // Bottom Status Row
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'สแกนเสร็จ: $scannedCount/${molds.length} บล็อก',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: isComplete ? Colors.green.shade700 : Colors.orange.shade800,
                                    fontSize: 12,
                                  ),
                                ),
                                Text(
                                  formattedDate,
                                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                                ),
                              ],
                            ),
                          ],
                        ),

                        children: [
                          const Divider(height: 1),
                          Container(
                            color: Colors.grey.shade50,
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'รายละเอียดรายการแม่พิมพ์ (Molds Detail):',
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                ),
                                const SizedBox(height: 8),
                                if (molds.isEmpty)
                                  const Text('ไม่มีรายละเอียดแม่พิมพ์', style: TextStyle(color: Colors.grey, fontSize: 12))
                                else
                                  ...molds.map<Widget>((mold) {
                                    bool isScanned = mold['status'] == 'scanned';
                                    Timestamp? scannedAt = mold['scanned_at'] as Timestamp?;
                                    String scannedTimeStr = scannedAt != null
                                        ? DateFormat('HH:mm:ss').format(scannedAt.toDate())
                                        : '-';
                                    
                                    String scannedBy = mold['scanned_by_name'] ?? mold['scanned_by'] ?? mold['operator_name'] ?? '';

                                    return Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 4.0),
                                      child: Row(
                                        children: [
                                          Icon(
                                            isScanned ? Icons.check_circle_outline : Icons.radio_button_unchecked,
                                            size: 18,
                                            color: isScanned ? Colors.green : Colors.grey,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              mold['code'] ?? '-',
                                              style: TextStyle(
                                                fontWeight: isScanned ? FontWeight.bold : FontWeight.normal,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.end,
                                            children: [
                                              Text(
                                                isScanned ? 'สแกนเมื่อ $scannedTimeStr' : 'ยังไม่ได้สแกน',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: isScanned ? Colors.green.shade800 : Colors.grey,
                                                ),
                                              ),
                                              if (isScanned && scannedBy.isNotEmpty)
                                                Text(
                                                  'ผู้สแกน: $scannedBy',
                                                  style: const TextStyle(fontSize: 10, color: Colors.black54),
                                                ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    );
                                  }),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}