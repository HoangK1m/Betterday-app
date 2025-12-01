import 'package:flutter/material.dart';
import 'eisenhower_detail_page.dart'; // Import trang chi tiết vừa tạo

class EisenhowerPage extends StatelessWidget {
  const EisenhowerPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      appBar: AppBar(
        title: const Text(
          'Ma trận Eisenhower',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),
        backgroundColor: const Color(0xFFF5F5F7),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.more_vert, color: Colors.black),
            onPressed: () {},
          ),
        ],
      ),
      
      // SỬA LẠI FAB CHO ĐỒNG BỘ SIZE 65x65
      floatingActionButton: Container(
        height: 65.0,
        width: 65.0,
        child: FloatingActionButton(
          onPressed: () {
            // Hành động thêm nhanh (chung)
          },
          shape: const CircleBorder(),
          backgroundColor: const Color.fromARGB(255, 33, 150, 243), // Màu xanh tím
          elevation: 8.0,
          child: const Icon(
            Icons.add,
            color: Colors.white,
            size: 38,
          ),
        ),
      ),
      
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            // HÀNG TRÊN
            Expanded(
              child: Row(
                children: [
                  _buildQuadrant(
                    context,
                    roman: "I",
                    title: "Khẩn cấp và Quan trọng",
                    subtitle: "Ghi lại công việc \"Làm ngay lập tức\"",
                    color: Colors.redAccent,
                  ),
                  const SizedBox(width: 12),
                  _buildQuadrant(
                    context,
                    roman: "II",
                    title: "Không gấp mà quan trọng",
                    subtitle: "Ghi lại công việc \"Lên kế hoạch\"",
                    color: Colors.orange,
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 12),
            
            // HÀNG DƯỚI
            Expanded(
              child: Row(
                children: [
                  _buildQuadrant(
                    context,
                    roman: "III",
                    title: "Khẩn cấp nhưng không quan trọng",
                    subtitle: "Ghi lại công việc \"Ủy quyền\"",
                    color: Colors.blueAccent,
                  ),
                  const SizedBox(width: 12),
                  _buildQuadrant(
                    context,
                    roman: "IV",
                    title: "Không cấp bách và không quan trọng",
                    subtitle: "Ghi lại công việc \"Xóa bỏ / Giải trí\"",
                    color: Colors.green,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Widget xây dựng từng ô
  Widget _buildQuadrant(BuildContext context, {
    required String roman,
    required String title,
    required String subtitle, // Thêm dòng mô tả để truyền sang trang sau
    required Color color,
  }) {
    return Expanded(
      // Bọc GestureDetector để bắt sự kiện bấm
      child: GestureDetector(
        onTap: () {
          // CHUYỂN SANG TRANG CHI TIẾT
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => EisenhowerDetailPage(
                title: title,
                subtitle: subtitle,
                themeColor: color,
              ),
            ),
          );
        },
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.1),
                spreadRadius: 2,
                blurRadius: 5,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Header
              Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      roman,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              
              const Divider(height: 20, thickness: 0.5),

              // Nội dung hiển thị ở ngoài (Preview)
              Expanded(
                child: Center(
                  child: Text(
                    "Không có Nhiệm vụ",
                    style: TextStyle(
                      color: Colors.grey[400],
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}