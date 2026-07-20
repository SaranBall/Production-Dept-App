import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/product_model.dart';

class PrintScanUI extends StatefulWidget {
  final ProductModel product;
  final String userId;   // รับ User ID ของผู้ใช้งาน
  final String userName; // รับ ชื่อ-นามสกุล ของผู้ใช้งาน

  const PrintScanUI({
    super.key,
    required this.product,
    required this.userId,
    required this.userName,
  });

  @override
  State<PrintScanUI> createState() => _PrintScanUIState();
}

class _PrintScanUIState extends State<PrintScanUI> {
  // --- ระบบกล้อง & OCR ---
  CameraController? _cameraController;
  final TextRecognizer _textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
  bool _isCameraInitialized = false;
  bool _isProcessingFrame = false;
  bool _isFlashOn = false;

  // --- ข้อมูลแม่พิมพ์ที่ต้องสแกน ---
  late List<MoldStatusItem> _moldList;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    // ดึงข้อมูลรหัสแม่พิมพ์และตั้งค่าเริ่มต้น
    _moldList = widget.product.molds
        .map((m) => MoldStatusItem(
              code: m.code,
              isScanned: false, // ตั้งเป็น false เพื่อเริ่มสแกนใหม่ในรอบนี้
              scannedAt: null,
            ))
        .toList();
    _initializeCamera();
  }

  // 1. ตั้งค่าเริ่มต้นขอใช้กล้องและเปิด Stream ส่อง OCR
  Future<void> _initializeCamera() async {
    final cameras = await availableCameras();
    if (cameras.isEmpty) return;

    final backCamera = cameras.firstWhere(
      (cam) => cam.lensDirection == CameraLensDirection.back,
      orElse: () => cameras.first,
    );

    _cameraController = CameraController(
      backCamera,
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.yuv420,
    );

    try {
      await _cameraController!.initialize();
      if (!mounted) return;

      setState(() {
        _isCameraInitialized = true;
      });

      _cameraController!.startImageStream((CameraImage image) {
        if (_isProcessingFrame) return;
        _processCameraImage(image, backCamera);
      });
    } catch (e) {
      debugPrint("Camera initialization error: $e");
    }
  }

  // 2. ฟังก์ชันประมวลผลวิดีโอสดและตรวจจับตัวอักษรบนกระบอกพิมพ์
  Future<void> _processCameraImage(CameraImage image, CameraDescription camera) async {
    _isProcessingFrame = true;

    try {
      final InputImage? inputImage = _inputImageFromCameraImage(image, camera);
      if (inputImage == null) return;

      final RecognizedText recognizedText = await _textRecognizer.processImage(inputImage);
      final String scannedRawText = recognizedText.text.replaceAll(RegExp(r'\s+'), '').toUpperCase();

      if (scannedRawText.isNotEmpty) {
        for (var item in _moldList) {
          if (!item.isScanned) {
            final cleanedTarget = item.code.replaceAll(RegExp(r'\s+'), '').toUpperCase();

            if (scannedRawText.contains(cleanedTarget)) {
              _onMoldMatchSuccess(item);
              break;
            }
          }
        }
      }
    } catch (e) {
      debugPrint("OCR Processing error: $e");
    } finally {
      await Future.delayed(const Duration(milliseconds: 300));
      _isProcessingFrame = false;
    }
  }

  // 3. เมื่อสแกนตรงสำเร็จ
  void _onMoldMatchSuccess(MoldStatusItem item) async {
    setState(() {
      item.isScanned = true;
      item.scannedAt = DateTime.now();
      item.scannedBy = widget.userName; // บันทึกชื่อผู้สแกน
    });

    SystemSound.play(SystemSoundType.click);
    HapticFeedback.vibrate();
  }

  // 4. สลับเปิด/ปิด ไฟแฟลช (Torch)
  Future<void> _toggleFlash() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) return;

    try {
      if (_isFlashOn) {
        await _cameraController!.setFlashMode(FlashMode.off);
      } else {
        await _cameraController!.setFlashMode(FlashMode.torch);
      }
      setState(() {
        _isFlashOn = !_isFlashOn;
      });
    } catch (e) {
      debugPrint("Flash toggle error: $e");
    }
  }

  // หยุด Stream กล้องอย่างปลอดภัย
  Future<void> _stopCameraStream() async {
    if (_cameraController != null && _cameraController!.value.isStreamingImages) {
      await _cameraController!.stopImageStream();
    }
  }

  // 5. ปุ่มพิมพ์รหัสมือ (Manual Input) สำรอง
  void _showManualInputDialog() {
    final TextEditingController manualController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('คีย์รหัสแม่พิมพ์มือ'),
        content: TextField(
          controller: manualController,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'ป้อนรหัสแม่พิมพ์',
            hintText: 'เช่น CYL-12345',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('ยกเลิก'),
          ),
          ElevatedButton(
            onPressed: () {
              final inputCode = manualController.text.trim().replaceAll(RegExp(r'\s+'), '').toUpperCase();
              if (inputCode.isNotEmpty) {
                int index = _moldList.indexWhere((item) =>
                    !item.isScanned &&
                    item.code.replaceAll(RegExp(r'\s+'), '').toUpperCase() == inputCode);

                if (index != -1) {
                  _onMoldMatchSuccess(_moldList[index]);
                  Navigator.pop(context);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('ไม่พบรหัสแม่พิมพ์นี้ หรือสแกนผ่านไปแล้ว'), backgroundColor: Colors.red),
                  );
                }
              }
            },
            child: const Text('ตกลง'),
          ),
        ],
      ),
    );
  }

  // 6. ส่งข้อมูลอัปเดตสถานะขึ้น Firestore
  Future<void> _submitJob() async {
    setState(() {
      _isSubmitting = true;
    });

    try {
      final String productCode = widget.product.productCode;

      // อ้างอิงไปที่ Sub-collection "runs" ภายใต้ Job นั้นๆ
      final runsCollection = FirebaseFirestore.instance
          .collection('production_jobs')
          .doc(productCode)
          .collection('runs');

      // ตรวจสอบจำนวน Run ที่เคยมี เพื่อรัน Run Number ถัดไป
      final existingRuns = await runsCollection.get();
      int nextRunNumber = existingRuns.docs.length + 1;

      // เตรียมข้อมูลบล็อกแม่พิมพ์ที่สแกนในรอบนี้
      final List<Map<String, dynamic>> moldsData = _moldList.map((item) => {
        'code': item.code,
        'status': item.isScanned ? 'scanned' : 'pending',
        'scanned_at': item.scannedAt != null ? Timestamp.fromDate(item.scannedAt!) : null,
        'scanned_by': item.scannedBy ?? widget.userName,
      }).toList();

      // บันทึก Document ลงใน Sub-collection "runs" (พร้อมเพิ่ม Field ที่ต้องใช้ใน History)
      await runsCollection.add({
        'productCode': widget.product.productCode,   // 👈 เพิ่มเพื่อให้ HistoryUI ดึงไปแสดงและกรองได้
        'productName': widget.product.productName,   // 👈 เพิ่ม
        'customer': widget.product.customer,         // 👈 เพิ่ม
        'run_number': nextRunNumber,
        'operator_id': widget.userId,
        'operator_name': widget.userName,
        'status': 'scanned_ready',
        'scanned_molds': moldsData,
        'started_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),  // 👈 เพิ่มเพื่อให้เรียงตาม updated_at ใน History ได้
      });

      // อัปเดตข้อมูลสรุปล่าสุดกลับไปที่ Master Document (production_jobs)
      await FirebaseFirestore.instance
          .collection('production_jobs')
          .doc(productCode)
          .set({
        'productCode': widget.product.productCode,
        'productName': widget.product.productName,
        'customer': widget.product.customer,
        'latest_run': nextRunNumber,
        'last_updated_by': widget.userName,
        'updated_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // หยุด Stream กล้องก่อนเปลี่ยนหน้า
      await _stopCameraStream();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('บันทึกการสแกนสำหรับ รอบที่ $nextRunNumber สำเร็จ!'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('เกิดข้อผิดพลาดในการบันทึก: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  void dispose() {
    _stopCameraStream();
    _cameraController?.dispose();
    _textRecognizer.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    int scannedCount = _moldList.where((m) => m.isScanned).length;
    bool isAllScanned = scannedCount == _moldList.length && _moldList.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mold Scan Verification'),
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
      ),
      body: Stack(
        children: [
          Column(
            children: [
              _buildHeaderSummary(),
              Expanded(
                flex: 4,
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        _isCameraInitialized
                            ? CameraPreview(_cameraController!)
                            : const Center(child: CircularProgressIndicator(color: Colors.white)),

                        Container(
                          width: 260,
                          height: 120,
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.cyanAccent, width: 2.5),
                            borderRadius: BorderRadius.circular(8),
                            color: Colors.white.withOpacity(0.08),
                          ),
                        ),

                        Positioned(
                          top: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'ส่องกล้องไปที่รหัสบนกระบอกพิมพ์',
                              style: TextStyle(color: Colors.white, fontSize: 12),
                            ),
                          ),
                        ),

                        Positioned(
                          right: 12,
                          bottom: 12,
                          child: FloatingActionButton.small(
                            heroTag: 'flash_btn',
                            backgroundColor: _isFlashOn ? Colors.amber : Colors.black54,
                            onPressed: _toggleFlash,
                            child: Icon(
                              _isFlashOn ? Icons.flash_on : Icons.flash_off,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('ความคืบหน้าการจัดเตรียม:', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey.shade800)),
                    Text(
                      '$scannedCount / ${_moldList.length} บล็อก',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isAllScanned ? Colors.green : Colors.blue.shade800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),

              Expanded(
                flex: 5,
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                  itemCount: _moldList.length,
                  itemBuilder: (context, index) {
                    final item = _moldList[index];
                    return Card(
                      elevation: item.isScanned ? 1 : 2,
                      margin: const EdgeInsets.symmetric(vertical: 4.0),
                      color: item.isScanned ? Colors.green.shade50 : Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: BorderSide(
                          color: item.isScanned ? Colors.green : Colors.grey.shade300,
                          width: item.isScanned ? 1.5 : 1,
                        ),
                      ),
                      child: ListTile(
                        dense: true,
                        leading: CircleAvatar(
                          radius: 14,
                          backgroundColor: item.isScanned ? Colors.green : Colors.grey.shade300,
                          foregroundColor: Colors.white,
                          child: Text('${index + 1}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        ),
                        title: Text(
                          item.code,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: item.isScanned ? Colors.green.shade900 : Colors.black87,
                          ),
                        ),
                        subtitle: item.isScanned && item.scannedAt != null
                            ? Text('สแกนโดย: ${item.scannedBy ?? widget.userName} (${item.scannedAt!.hour.toString().padLeft(2, '0')}:${item.scannedAt!.minute.toString().padLeft(2, '0')} น.)',
                                style: TextStyle(color: Colors.green.shade700, fontSize: 11))
                            : const Text('รอสแกนตรวจสอบ...', style: TextStyle(color: Colors.grey, fontSize: 11)),
                        trailing: Icon(
                          item.isScanned ? Icons.check_circle : Icons.radio_button_unchecked,
                          color: item.isScanned ? Colors.green : Colors.grey.shade400,
                          size: 24,
                        ),
                      ),
                    );
                  },
                ),
              ),

              Container(
                padding: const EdgeInsets.all(12.0),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, -2))],
                ),
                child: Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: _showManualInputDialog,
                      icon: const Icon(Icons.keyboard),
                      label: const Text('พิมพ์คีย์มือ'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      ),
                    ),
                    const SizedBox(width: 8),

                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: isAllScanned && !_isSubmitting ? _submitJob : null,
                        icon: const Icon(Icons.cloud_upload),
                        label: Text(isAllScanned ? 'ยืนยันเริ่มงานพิมพ์' : 'สแกนให้ครบทุกบล็อก'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green.shade600,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: Colors.grey.shade300,
                          disabledForegroundColor: Colors.grey.shade600,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          if (_isSubmitting)
            Container(
              color: Colors.black38,
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }

  Widget _buildHeaderSummary() {
    return Container(
      width: double.infinity,
      color: Colors.blue.shade50,
      padding: const EdgeInsets.all(12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Product: ${widget.product.productCode}',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.blue.shade900)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: Colors.blue.shade100, borderRadius: BorderRadius.circular(4)),
                child: Text('${widget.product.molds.length} สี/บล็อก',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.blue.shade900)),
              )
            ],
          ),
          const SizedBox(height: 2),
          Text('ชื่อสินค้า: ${widget.product.productName}', style: const TextStyle(fontSize: 12, color: Colors.black87)),
          Text('ลูกค้า: ${widget.product.customer}', style: const TextStyle(fontSize: 12, color: Colors.black54)),
          Text('ผู้ปฏิบัติงาน: ${widget.userName}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Colors.blue.shade800)),
        ],
      ),
    );
  }

  // ปรับการดึง Bytes รวมจากทุก Plane ให้รองรับ Android (YUV420)
  InputImage? _inputImageFromCameraImage(CameraImage image, CameraDescription camera) {
    final sensorOrientation = camera.sensorOrientation;

    InputImageRotation? rotation = InputImageRotationValue.fromRawValue(sensorOrientation);
    if (rotation == null) return null;

    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == null) return null;

    if (image.planes.isEmpty) return null;

    final WriteBuffer allBytes = WriteBuffer();
    for (final Plane plane in image.planes) {
      allBytes.putUint8List(plane.bytes);
    }
    final bytes = allBytes.done().buffer.asUint8List();

    return InputImage.fromBytes(
      bytes: bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: image.planes.first.bytesPerRow,
      ),
    );
  }
}

class MoldStatusItem {
  final String code;
  bool isScanned;
  DateTime? scannedAt;
  String? scannedBy;

  MoldStatusItem({
    required this.code,
    this.isScanned = false,
    this.scannedAt,
    this.scannedBy,
  });
}