import 'package:flutter/material.dart';
import 'habit/habit.dart'; // Import trang habit.dart
import 'today/today.dart'; // Import trang today.dart
import 'settings/settings_page.dart';
import 'eisenhower/eisenhower_page.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({Key? key}) : super(key: key);

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  // Biến để "nhớ" xem tab nào đang được chọn (0 = Hôm nay, 1 = Thói quen)
  int _selectedIndex = 0; 

  // Danh sách các trang nội dung mà chúng ta có thể chuyển đổi
  static const List<Widget> _contentPages = <Widget>[
    TodayPage(), // Nội dung ở vị trí 0
    EisenhowerPage(),
    HabitPage(),
    SettingsPage(),
  ];

  // Hàm này được gọi khi người dùng nhấn vào một nút trên thanh điều hướng
  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index; // Cập nhật lại tab đang được chọn
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // PHẦN THÂN: Hiển thị nội dung của trang được chọn
      body: _contentPages.elementAt(_selectedIndex),
      
      // PHẦN ĐIỀU HƯỚNG: Thanh 2 nút nằm ở dưới cùng
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: Colors.white,
        items: const <BottomNavigationBarItem>[
          // Nút 1: "Hôm nay"
          BottomNavigationBarItem(
            icon: Icon(Icons.check_circle_outline),
            label: 'Hôm nay',
            activeIcon: Icon(Icons.check_circle), // Icon khi được chọn
          ),
          // Tab 2: Ma trận (Icon 4 ô vuông) - MỚI
          BottomNavigationBarItem(
            icon: Icon(Icons.grid_view), // Hoặc dashboard_customize_outlined
            label: 'Ma trận',
            activeIcon: Icon(Icons.grid_view_rounded),
          ),
          // Nút 2: "Thói quen"
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_month_outlined),
            label: 'Thói quen',
            activeIcon: Icon(Icons.calendar_month), // Icon khi được chọn
          ),
          // 3. Thêm Item cho Settings
          BottomNavigationBarItem(
            icon: Icon(Icons.settings_outlined),
            label: 'Cài đặt',
            activeIcon: Icon(Icons.settings),
          ),
        ],
        currentIndex: _selectedIndex,  // Báo cho thanh biết nút nào đang sáng
        selectedItemColor: Colors.blue, // Màu nút đang sáng
        unselectedItemColor: Colors.grey, // Màu nút còn lại
        onTap: _onItemTapped,           // Hàm sẽ được gọi khi nhấn nút
        type: BottomNavigationBarType.fixed, 
        showSelectedLabels: true, // Hiển thị chữ của nút được chọn
        showUnselectedLabels: true, // Hiển thị chữ của nút còn lại
      ),
    );
  }
}

