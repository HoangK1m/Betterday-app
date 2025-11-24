import 'package:flutter/material.dart';
import 'package:intl/intl.dart'; // Cần thêm thư viện intl: flutter pub add intl

class HabitPage extends StatefulWidget {
  const HabitPage({Key? key}) : super(key: key);

  @override
  State<HabitPage> createState() => _HabitPageState();
}

class _HabitPageState extends State<HabitPage> {
  // Biến theo dõi ngày đang được chọn (tính theo weekday, 1 = T2, 7 = CN)
  int _selectedWeekday = DateTime.now().weekday; // Chọn ngày hiện tại

  // Biến theo dõi tab bottom nav
  // int _selectedBottomNavIndex = 3;
  
  // Danh sách các thứ cố định trong tuần
  final List<String> _weekDays = ['Th 2', 'Th 3', 'Th 4', 'Th 5', 'Th 6', 'Th 7', 'CN'];
  
  // Dữ liệu giả lập cho thói quen
  final List<Map<String, dynamic>> _habits = [
    {
      'icon': '😊', // Dùng emoji cho icon
      'name': 'Check-in mỗi ngày',
      'days': 0
    },
    {
      'icon': '🍞', // Dùng emoji cho icon
      'name': 'Ăn sáng',
      'days': 0
    },
    {
      'icon': 'book', // Dùng IconData
      'name': 'Đọc sách',
      'days': 1
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // 1. PHẦN TRÊN (TIÊU ĐỀ VÀ CÁC NÚT BẤM)
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor, // Nền trong suốt
        elevation: 0,
        title: Text(
          'Thói quen',
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.access_time, color: Colors.black54),
            onPressed: () {},
          ),
          IconButton(
            icon: Icon(Icons.article_outlined, color: Colors.black54),
            onPressed: () {},
          ),
          IconButton(
            icon: Icon(Icons.tune_outlined, color: Colors.black54),
            onPressed: () {},
          ),
        ],
      ),
      
      backgroundColor: Colors.white70,
      // 4. DẤU CỘNG (Floating Action Button) 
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
      
      // Thân trang
      body: SingleChildScrollView(
        child: Column(
          children: [
            // 2. PHẦN 2 (LỊCH NGANG)
            _buildCalendarView(),
            
            // 3. PHẦN 3 (NỘI DUNG HABIT)
            _buildHabitListContainer(),
          ],
        ),
      ),
    );
  }

  /// Widget xây dựng giao diện lịch ngang (Phần 2) - CỐ ĐỊNH 7 NGÀY
  Widget _buildCalendarView() {
    // Lấy ngày hiện tại
    DateTime now = DateTime.now();
    // Tính toán ngày đầu tiên của tuần (Thứ 2)
    DateTime startOfWeek = now.subtract(Duration(days: now.weekday - 1));

    return Container(
      height: 80,
      padding: EdgeInsets.symmetric(vertical: 10),
      child: Row(
        // Dùng Row để hiển thị 7 ngày
        mainAxisAlignment: MainAxisAlignment.spaceAround, // Chia đều không gian
        children: List.generate(7, (index) {
          // index 0 = T2, index 6 = CN
          final dayName = _weekDays[index];
          // Tính ngày cho từng item
          final date = startOfWeek.add(Duration(days: index));
          // index + 1 là weekday (1-7)
          final isSelected = (index + 1 == _selectedWeekday); 

          return GestureDetector(
            onTap: () {
              setState(() {
                _selectedWeekday = index + 1; // Cập nhật ngày được chọn
              });
            },
            child: _buildDayItem(
              dayName,
              DateFormat('d').format(date), // Chỉ lấy số ngày
              isSelected,
            ),
          );
        }),
      ),
    );
  }

  /// Widget xây dựng từng ngày trong lịch
  Widget _buildDayItem(String dayOfWeek, String date, bool isSelected) {
    return Container(
      width: 50,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            dayOfWeek,
            style: TextStyle(
              fontSize: 12,
              color: isSelected ? Colors.blue : Colors.grey,
            ),
          ),
          SizedBox(height: 6),
          Container(
            padding: EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isSelected ? Colors.blue : Colors.transparent,
              shape: BoxShape.circle,
            ),
            child: Text(
              date,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: isSelected ? Colors.white : Colors.black,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Widget bọc toàn bộ danh sách thói quen (Phần 3) trong 1 card
  Widget _buildHabitListContainer() {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
      padding: EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.0), // Bo góc
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1), // Màu shadow
            spreadRadius: 2,
            blurRadius: 10,
            offset: Offset(0, 5), // Vị trí shadow
          ),
        ],
      ),
      child: Column(
        children: [
          // Tiêu đề "Khác"
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Khác',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Row(
                children: [
                  Text(
                    '${_habits.length}', // Đếm số habit
                    style: TextStyle(color: Colors.grey, fontSize: 16),
                  ),
                  SizedBox(width: 4),
                  Icon(Icons.expand_more, color: Colors.grey),
                ],
              ),
            ],
          ),
          SizedBox(height: 10),
          
          // Dùng Expanded để ListView lấp đầy phần còn lại của card
          ListView(
            // 1. Co lại vừa đủ nội dung
            shrinkWrap: true, 
            // 2. Tắt cuộn của ListView này (để SingleChildScrollView bên ngoài cuộn)
            physics: NeverScrollableScrollPhysics(), 
            
            padding: EdgeInsets.zero, // Xóa khoảng trống thừa
            children: _habits.map((habit) {
              return _buildHabitItem(habit);
            }).toList(),
          ),
        ],
      ),
    );
  }
  
  /// Widget xây dựng từng item thói quen
  Widget _buildHabitItem(Map<String, dynamic> habit) {
    Widget iconWidget;
    
    // Kiểm tra loại icon
    if (habit['days'] == 1) { // Giả lập 'Đọc sách' đã check
       iconWidget = Icon(
          Icons.check_circle,
          color: Colors.blue[600],
          size: 32,
        );
    } else if (habit['icon'] == 'book') { // Trường hợp chưa check
       iconWidget = Icon(
          Icons.check_circle_outline, // Icon viền
          color: Colors.grey[300],
          size: 32,
        );
    }
     else {
      // Icon là emoji
      iconWidget = CircleAvatar(
        radius: 16,
        backgroundColor: Colors.grey[200], // Màu nền cho emoji
        child: Text(
          habit['icon'],
          style: TextStyle(fontSize: 20),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0),
      child: Row(
        children: [
          // Icon
          iconWidget,
          SizedBox(width: 16),
          // Tên thói quen
          Expanded(
            child: Text(
              habit['name'],
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          // Thông tin "Total Days"
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${habit['days']}',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'Total Days',
                style: TextStyle(
                  color: Colors.grey,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

}