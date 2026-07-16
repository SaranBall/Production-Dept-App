// lib/models/product_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class ProductModel {
  final String productCode;
  final String customer;
  final String productName;
  final int numberOfColors;
  final String cylinderCode;  // เปลี่ยนจาก List มาเป็น String รายบรรทัดตามรูปแบบตารางราบ
  final String targetScan;     // เปลี่ยนจาก List มาเป็น String รายบรรทัดตามรูปแบบตารางราบ

  ProductModel({
    required this.productCode,
    required this.customer,
    required this.productName,
    required this.numberOfColors,
    required this.cylinderCode,
    required this.targetScan,
  });

  // แปลงข้อมูลจาก Firestore Document ให้เป็น ProductModel Object
  factory ProductModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return ProductModel(
      productCode: data['ProductCode'] ?? '',       // 👈 ดึงจากฟิลด์ในข้อมูลดิบ ไม่ใช้ doc.id
      customer: data['Customer'] ?? '',             // ปรับตามตัวพิมพ์ใหญ่-เล็กของตาราง Excel
      productName: data['ProductName'] ?? '',       // ปรับตามตัวพิมพ์ใหญ่-เล็กของตาราง Excel
      numberOfColors: data['Numberofcolor'] ?? 0,   // ปรับตามตัวพิมพ์ใหญ่-เล็กของตาราง Excel
      cylinderCode: data['CylinderCode'] ?? '',     // รองรับข้อมูลรายบล็อก
      targetScan: data['Target_Scan'] ?? '',         // รองรับข้อมูลรายบล็อก
    );
  }
}