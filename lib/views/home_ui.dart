// lib/views/home_ui.dart
import 'package:flutter/material.dart';
import 'login_ui.dart';
import 'sideview/printing_ui.dart';
import 'sideview/history_ui.dart';

class HomeUI extends StatefulWidget {
  final String userId;
  final String userName;
  final String department;
  final String role; 

  const HomeUI({
    super.key,
    required this.userId,
    required this.userName,
    required this.department,
    required this.role,
  });

  @override
  State<HomeUI> createState() => _HomeUIState();
}

class _HomeUIState extends State<HomeUI> {
  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> menuItems = [
      {'title': 'Printing', 'icon': Icons.print_rounded, 'color': Colors.blue},
      {
        'title': 'Coming Later',
        'icon': Icons.hourglass_bottom_rounded,
        'color': Colors.blueGrey,
      },
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Production'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      drawer: Drawer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.only(top: 60, left: 16, bottom: 20, right: 16),
              color: Colors.blue,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CircleAvatar(
                    backgroundColor: Colors.white,
                    radius: 45,
                    child: Icon(Icons.person, size: 55, color: Colors.blue),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Name: ${widget.userName}',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'ID: ${widget.userId}',
                    style: const TextStyle(fontSize: 14, color: Colors.white),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Department: ${widget.department}',
                    style: const TextStyle(fontSize: 14, color: Colors.white),
                  ),
                ],
              ),
            ),
            
            if (widget.role.toUpperCase() == 'ADMIN') ...[
              ListTile(
                leading: const Icon(Icons.history_rounded, color: Colors.blue),
                title: const Text(
                  'History',
                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black87),
                ),
                onTap: () {
                  Navigator.of(context).pop(); // ปิด Drawer ก่อนเปิดหน้าใหม่
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (context) => const HistoryUI()),
                  );
                },
              ),
              const Divider(),
            ],

            const Spacer(),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout_rounded, color: Colors.red),
              title: const Text(
                'Logout',
                style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
              ),
              onTap: () {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (context) => const LoginUI()),
                );
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: GridView.builder(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: 1.1,
          ),
          itemCount: menuItems.length,
          itemBuilder: (context, index) {
            final item = menuItems[index];
            return InkWell(
              onTap: () {
                if (item['title'] == 'Printing') {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => PrintingUI(
                        userId: widget.userId,     // 👈 ส่งค่า userId ต่อไปที่ PrintingUI
                        userName: widget.userName, // 👈 ส่งค่า userName ต่อไปที่ PrintingUI
                      ),
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('เมนู ${item['title']} กำลังปรับปรุง')),
                  );
                }
              },
              borderRadius: BorderRadius.circular(16),
              child: Card(
                elevation: 3,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: (item['color'] as Color).withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(item['icon'], size: 40, color: item['color']),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      item['title'],
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}