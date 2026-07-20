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
  final List<MoldItem> molds;
  final String cylinderCode;
  final String targetScan;

  ProductModel({
    required this.productCode,
    required this.customer,
    required this.productName,
    required this.numberOfColors,
    required this.molds,
    required this.cylinderCode,
    required this.targetScan,
  });

  factory ProductModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>? ?? {};
    
    // แปลงข้อมูลอาร์เรย์ molds ใน Firestore
    var moldsList = data['molds'] as List<dynamic>? ?? [];
    List<MoldItem> parsedMolds = moldsList.map((m) => MoldItem.fromMap(m as Map<String, dynamic>)).toList();

    return ProductModel(
      // ดึง Document ID หรือถ้าไม่มีให้ดึงจาก Key ใน Field (รองรับทั้งพิมพ์เล็ก/ใหญ่)
      productCode: doc.id.isNotEmpty ? doc.id : (data['ProductCode'] ?? data['productCode'] ?? ''),
      customer: data['Customer'] ?? data['customer'] ?? '',
      productName: data['ProductName'] ?? data['product_name'] ?? data['productName'] ?? '',
      numberOfColors: data['Numberofcolor'] ?? data['total_colors'] ?? data['numberOfColors'] ?? 0,
      molds: parsedMolds,
      cylinderCode: data['CylinderCode'] ?? data['cylinderCode'] ?? '',
      targetScan: data['Target_Scan'] ?? data['targetScan'] ?? '',
    );
  }
}