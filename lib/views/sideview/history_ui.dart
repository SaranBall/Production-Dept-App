// lib/views/sideview/history_ui.dart
import 'package:flutter/material.dart';

class HistoryUI extends StatelessWidget {
  const HistoryUI({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ประวัติการผลิต (History)'),
        backgroundColor: Colors.blueGrey,
        foregroundColor: Colors.white,
      ),
      body: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.history_rounded, size: 64, color: Colors.blueGrey),
            SizedBox(height: 16),
            Text(
              'หน้ารายการประวัติการทำงาน',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text('สำหรับผู้ดูแลระบบ (Admin Only)', style: TextStyle(color: Colors.grey)),
          ],
        ),
      ),
    );
  }
}