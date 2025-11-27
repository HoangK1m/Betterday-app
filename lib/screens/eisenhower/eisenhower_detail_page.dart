import 'package:flutter/material.dart';

class EisenhowerDetailPage extends StatelessWidget {
  final String title;
  final String subtitle; // Dòng chữ nhỏ "Ghi lại công việc..."
  final Color themeColor; // Màu chủ đạo (để tô màu icon hoặc text nếu cần)

  const EisenhowerDetailPage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.themeColor,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // Nền trắng như ảnh
      // 1. APP BAR
      appBar: AppBar(
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.more_vert, color: Colors.black),
            onPressed: () {},
          ),
        ],
      ),

      // 2. NỘI DUNG (EMPTY STATE)
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Hình minh họa (Dùng Icon thay thế tạm, bạn có thể thay bằng Image.asset)
            Container(
              padding: const EdgeInsets.all(30),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F4FF), // Nền xanh nhạt sau lưng icon
                borderRadius: BorderRadius.circular(200), // Hình méo tự nhiên (giả lập)
              ),
              child: Icon(
                Icons.assignment_outlined, // Icon giấy bút
                size: 80,
                color: Colors.blue.shade200,
              ),
            ),
            const SizedBox(height: 30),
            
            // Text: Không có nhiệm vụ
            const Text(
              "Không có nhiệm vụ",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 10),
            
            // Text: Subtitle
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 14,
                color: Colors.grey,
              ),
              textAlign: TextAlign.center,
            ),
            
            // Đẩy nội dung lên trên một chút cho cân đối
            const SizedBox(height: 100), 
          ],
        ),
      ),

      // 3. FAB (Dấu cộng chuẩn size 65x65)
      floatingActionButton: Container(
        height: 65.0,
        width: 65.0,
        child: FloatingActionButton(
          onPressed: () {
            // TODO: Thêm task vào mục này
          },
          shape: const CircleBorder(),
          backgroundColor: const Color.fromARGB(255, 33, 150, 243), // Màu xanh tím đồng bộ
          elevation: 8.0,
          child: const Icon(
            Icons.add,
            color: Colors.white,
            size: 38,
          ),
        ),
      ),
    );
  }
}