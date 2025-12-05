// [FILE: lib/screens/main_screen.dart]
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/user_service.dart'; // [IMPORT]
import 'habit/habit.dart';
import 'today/today.dart';
import 'settings/settings_page.dart';
import 'eisenhower/eisenhower_page.dart';
import 'community/community_page.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({Key? key}) : super(key: key);

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0; 

  // [MỚI] Gọi hàm đồng bộ dữ liệu ngay khi mở app
  @override
  void initState() {
    super.initState();
    _syncUserData();
  }

  Future<void> _syncUserData() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      // Gọi hàm này để nó tự động check và update tên/avatar nếu thiếu
      await UserService().getUser(uid);
    }
  }

  static const List<Widget> _contentPages = <Widget>[
    TodayPage(),
    EisenhowerPage(),
    HabitPage(),
    CommunityPage(),
    SettingsPage(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _contentPages.elementAt(_selectedIndex),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: Colors.white,
        type: BottomNavigationBarType.fixed,
        currentIndex: _selectedIndex,
        selectedItemColor: Colors.blue,
        unselectedItemColor: Colors.grey,
        onTap: _onItemTapped,
        showSelectedLabels: true,
        showUnselectedLabels: true,
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(icon: Icon(Icons.check_circle_outline), label: 'Hôm nay', activeIcon: Icon(Icons.check_circle)),
          BottomNavigationBarItem(icon: Icon(Icons.grid_view), label: 'Ma trận', activeIcon: Icon(Icons.grid_view_rounded)),
          BottomNavigationBarItem(icon: Icon(Icons.calendar_month_outlined), label: 'Thói quen', activeIcon: Icon(Icons.calendar_month)),
          BottomNavigationBarItem(icon: Icon(Icons.groups_2_outlined), label: 'Cộng đồng', activeIcon: Icon(Icons.groups_2)),
          BottomNavigationBarItem(icon: Icon(Icons.settings_outlined), label: 'Cài đặt', activeIcon: Icon(Icons.settings)),
        ],
      ),
    );
  }
}