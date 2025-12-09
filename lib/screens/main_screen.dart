// [FILE: lib/screens/main_screen.dart]
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/user_service.dart'; 
import 'habit/habit.dart';
import 'today/today.dart';
import 'settings/settings_page.dart';
import 'eisenhower/eisenhower_page.dart';
import 'community/community_page.dart';
import '../services/notification_service.dart'; 
import 'dart:async'; // Import Timer
import '../services/habit_service.dart';
import '../models/habit_model.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({Key? key}) : super(key: key);

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;   
  Timer? _permissionTimer;

  // [MỚI] Gọi hàm đồng bộ dữ liệu ngay khi mở app
  @override
  void initState() {
    super.initState();
    _syncUserData();
    _rescheduleAllHabits();
    // [LOGIC MỚI] Đợi 1 phút, sau đó kiểm tra quyền rồi mới hiện popup
    _permissionTimer = Timer(const Duration(minutes: 1), () async {
      final status = await NotificationService.instance.checkPermissionStatus();
      // Chỉ hiện nếu quyền bị từ chối hoặc chưa xin
      if (status.isDenied || status.isPermanentlyDenied) {
        if (mounted) _showPermissionDialog();
      }
    });
  }
  // [MỚI] Hàm quét và đặt lại lịch cho tất cả Habit chưa hoàn thành
  Future<void> _rescheduleAllHabits() async {
    // Lấy tất cả thói quen của user
    List<Habit> habits = await HabitService.instance.getAllHabits();
    DateTime now = DateTime.now();

    for (var habit in habits) {
      // Chỉ quan tâm habit có hẹn giờ
      if (habit.reminderTime != null) {
        // Nếu hôm nay CHƯA làm -> Đảm bảo có lịch thông báo
        if (!habit.isCompletedOnDate(now)) {
           // Gọi hàm add/schedule lại (nó sẽ ghi đè lịch cũ nên không sao)
           // Cần expose hàm _scheduleNotificationForHabit ra public hoặc gọi addHabit logic
           // Cách nhanh nhất: Gọi lại logic schedule trong Service
           await HabitService.instance.rescheduleHabitNotification(habit);
        } else {
           // Nếu hôm nay ĐÃ làm -> Đảm bảo không có thông báo hôm nay
           // (Service đã lo việc hủy khi check-in rồi, nhưng check lại cho chắc)
           await NotificationService.instance.cancelNotificationForHabit(habit.id);
           
           // [NÂNG CAO] Nếu muốn tuần sau báo lại, ta phải tính toán đặt lịch cho tuần sau.
           // Nhưng với local notification đơn giản, ta chấp nhận là check-in xong là im lặng.
           // Lần sau mở app (ngày mai), hàm này chạy lại và thấy chưa check-in -> nó lại đặt lịch.
        }
      }
    }
  }
  @override
  void dispose() {
    _permissionTimer?.cancel(); // Hủy timer nếu thoát app sớm
    super.dispose();
  }
  void _showPermissionDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(children: [Icon(Icons.notifications_active, color: Colors.blue), SizedBox(width: 10), Text("Bật thông báo")]),
        content: const Text("Đừng bỏ lỡ các thói quen quan trọng! Hãy bật thông báo để BetterDay nhắc nhở bạn đúng giờ."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Để sau", style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await NotificationService.instance.requestPermission();
            },
            child: const Text("Bật ngay"),
          )
        ],
      ),
    );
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