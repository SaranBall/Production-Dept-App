// lib/services/database_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/product_model.dart'; // import model ที่เราสร้างเมื่อกี้เข้ามา

class DatabaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // 1. ดึงข้อมูลแม่พิมพ์ตาม ProductCode
  Future<ProductModel?> getProductDetails(String productCode) async {
    try {
      DocumentSnapshot doc = await _db.collection('products').doc(productCode).get();
      
      if (doc.exists) {
        return ProductModel.fromFirestore(doc);
      } else {
        print("ไม่พบข้อมูล ProductCode: $productCode");
        return null;
      }
    } catch (e) {
      print("เกิดข้อผิดพลาดในการดึงข้อมูล: $e");
      return null;
    }
  }

  // 2. บันทึก Log เมื่อตรวจสอบแม่พิมพ์ผ่านครบถ้วนทั้ง Job (แบบที่ 1)
  Future<bool> saveSuccessfulScanLog({
    required String productCode,
    required String userUid,
    required String userName,
  }) async {
    try {
      await _db.collection('scan_logs').add({
        'product_code': productCode,
        'scanned_by_uid': userUid,
        'scanned_by_name': userName,
        'scanned_at': FieldValue.serverTimestamp(), // เวลาฝั่ง Firebase Server
        'status': 'PASS',
        'details': 'สแกนตรวจสอบแม่พิมพ์ครบถ้วนและถูกต้องตรงตาม Job',
      });
      return true; 
    } catch (e) {
      print("ไม่สามารถบันทึก Log ได้: $e");
      return false; 
    }
  }
}