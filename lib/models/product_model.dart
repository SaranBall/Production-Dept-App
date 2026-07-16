// lib/models/product_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class ProductModel {
  final String productCode;
  final String customer;
  final String productName;
  final int numberOfColors;
  final String cylinderCode;
  final String targetScan;

  ProductModel({
    required this.productCode,
    required this.customer,
    required this.productName,
    required this.numberOfColors,
    required this.cylinderCode,
    required this.targetScan,
  });

  factory ProductModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return ProductModel(
      productCode: data['ProductCode'] ?? '',
      customer: data['Customer'] ?? '',
      productName: data['ProductName'] ?? '',
      numberOfColors: data['Numberofcolor'] ?? 0,
      cylinderCode: data['CylinderCode'] ?? '',
      targetScan: data['Target_Scan'] ?? '',
    );
  }
}
