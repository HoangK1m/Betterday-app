import 'package:flutter/material.dart';

class TodayPage extends StatefulWidget {
  const TodayPage({Key? key}) : super(key: key);

  @override
  State<TodayPage> createState() => _TodayPageState();
}

class _TodayPageState extends State<TodayPage> {
  // Biến theo dõi tab bottom nav (trong ảnh là tab 'check')
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // 1. PHẦN 1 (APPBAR TÙY CHỈNH)
      appBar: AppBar(
        // Đặt màu nền và elevation để giống với ảnh
        backgroundColor: const Color(0xFFF5F5F7),
        elevation: 0,
        // Dấu 3 gạch (Mở Drawer)
        // leading: IconButton(
        //   icon: Icon(Icons.menu, color: Colors.black),
        //   onPressed: () {
        //     // TODO: Mở Drawer (Scaffold.of(context).openDrawer())
        //   },
        // ),
        
        // Tiêu đề "Hôm nay"
        title: Text(
          'Hôm nay',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        // Căn giữa tiêu đề (Nếu cần, mặc định trên iOS là giữa)
        // centerTitle: true, 
        
        // Các nút bấm bên phải
        actions: [
          // Nút "truyền động lực"
          IconButton(
            icon: Icon(Icons.access_time_filled_outlined, color: Colors.black54), // Biểu tượng đồng hồ/lịch sử
            onPressed: () {
              // TODO: Thêm hành động cho nút "truyền động lực"
            },
          ),
          // Nút 3 chấm "cài đặt"
          IconButton(
            icon: Icon(Icons.more_vert, color: Colors.black54), // Nút 3 chấm
            onPressed: () {
              // TODO: Thêm hành động cho nút cài đặt
            },
          ),
        ],
      ),
      // Đặt màu nền chính của trang
      backgroundColor: const Color(0xFFF5F5F7),

      // DẤU CỘNG (Floating Action Button)
      floatingActionButton: Container(
        // Tăng kích thước nút
        height: 65.0,
        width: 65.0,
        child: FloatingActionButton(
          onPressed: () {
            // TODO: Thêm hành động cho nút +
          },
          child: Icon(
            Icons.add,
            color: Colors.white, // Màu của dấu +
            size: 38, // Kích thước icon
          ),
          shape: CircleBorder(),
          backgroundColor: Colors.blue, // Nền trắng
          // Elevation để tạo shadow
          elevation: 8.0, 
        ),
      ),
      body: SingleChildScrollView(
        child: _buildHabitListContainer(), // Gọi hàm mới để tạo card
      ),
    );
  }


  Widget _buildHabitListContainer() {
    return Container(
      // Các thuộc tính giống hệt card bên habit.dart
      margin: EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
      padding: EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.0),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 2,
            blurRadius: 10,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: _buildHabitList(), // Nội dung bên trong card
    );
  }

  /// Widget xây dựng danh sách thói quen (Phần 2)
  Widget _buildHabitList() {
    // Sử dụng ListView để có thể cuộn
    return Column(
      children: [
        // Tiêu đề "THÓI QUEN"
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'THÓI QUEN',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.grey[600],
              ),
            ),
            Row(
              children: [
                Text('3', style: TextStyle(color: Colors.grey, fontSize: 14)),
                SizedBox(width: 4),
                Icon(Icons.expand_more, color: Colors.grey, size: 20),
              ],
            ),
          ],
        ),
        SizedBox(height: 15),

        // Danh sách các item
        // Item "Check-in mỗi ngày"
        ListView(
          shrinkWrap: true,
          physics: NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          children: [
            // Danh sách các item
            _buildHabitItem(
              iconData: Icons.emoji_emotions,
              iconColor: Colors.green,
              backgroundColor: Colors.green.shade100,
              title: 'Check-in mỗi ngày',
              subtitle: 'Hôm nay',
            ),
            _buildHabitItem(
              iconData: Icons.bakery_dining,
              iconColor: Colors.red,
              backgroundColor: Colors.red.shade100,
              title: 'Ăn sáng',
              subtitle: 'Hôm nay',
            ),
            _buildHabitItem(
              iconData: Icons.check,
              iconColor: Colors.blue,
              backgroundColor: Colors.transparent,
              title: 'Đọc sách',
              subtitle: 'Hôm nay',
              useCheckIcon: true,
            ),
          ],
        ),
      ],
    );
  }

  /// Widget con để xây dựng từng item thói quen
  Widget _buildHabitItem({
    required IconData iconData,
    required Color iconColor,
    required Color backgroundColor,
    required String title,
    required String subtitle,
    bool useCheckIcon = false, // Biến để xác định dùng icon check hay icon tròn
  }) {
    Widget habitIcon;

    if (useCheckIcon) {
      // Dùng icon check viền xanh như "Đọc sách"
      habitIcon = Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.blue.shade200, width: 2),
        ),
        child: Icon(
          iconData,
          color: Colors.blue,
          size: 24,
        ),
      );
    } else {
      // Dùng icon có nền màu
      habitIcon = Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: backgroundColor,
          shape: BoxShape.circle,
        ),
        child: Icon(
          iconData,
          color: iconColor,
          size: 24,
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0),
      child: Row(
        children: [
          // Icon thói quen
          habitIcon,
          SizedBox(width: 16),
          // Tên thói quen
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          // Phụ đề (Hôm nay)
          Text(
            subtitle,
            style: TextStyle(
              color: Colors.grey,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}