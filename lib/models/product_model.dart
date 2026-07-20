// lib/models/product_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class MoldItem {
  final String code;
  final String status;
  final DateTime? scannedAt;

  MoldItem({
    required this.code,
    required this.status,
    this.scannedAt,
  });

  factory MoldItem.fromMap(Map<String, dynamic> map) {
    return MoldItem(
      code: map['code'] ?? '',
      status: map['status'] ?? 'pending',
      scannedAt: map['scanned_at'] != null 
          ? (map['scanned_at'] as Timestamp).toDate() 
          : null,
    );
  }
}

class ProductModel {
  final String productCode;
  final String customer;
  final String productName;
  final int numberOfColors;
  final List<MoldItem> molds; // 👈 เปลี่ยนจากแบบ List<String> มาเป็น List ของ Object MoldItem

  ProductModel({
    required this.productCode,
    required this.customer,
    required this.productName,
    required this.numberOfColors,
    required this.molds,
  });

  factory ProductModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    
    // แปลงข้อมูลอาร์เรย์ molds ใน Firestore
    var moldsList = data['molds'] as List<dynamic>? ?? [];
    List<MoldItem> parsedMolds = moldsList.map((m) => MoldItem.fromMap(m)).toList();

    return ProductModel(
      productCode: doc.id, // ใช้ Document ID เป็น Product Code เลยตามที่เราเขียนโครงสร้างไว้
      customer: data['customer'] ?? '',
      productName: data['product_name'] ?? '',
      numberOfColors: data['total_colors'] ?? 0,
      molds: parsedMolds,
    );
  }
}