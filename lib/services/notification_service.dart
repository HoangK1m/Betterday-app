import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/material.dart';
import 'dart:io';

class NotificationService {
  static final NotificationService instance = NotificationService._internal();
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin = FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;

  // [PRODUCTION] Cấu hình kênh chính thức
  final String _channelId = 'betterday_official_channel';
  final String _channelName = 'BetterDay'; // Tên hiển thị trong cài đặt Android

  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      tz.initializeTimeZones();
      final String timeZoneName = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timeZoneName));
    } catch (e) {
      debugPrint("⚠️ Lỗi Timezone: $e -> Dùng UTC");
      tz.setLocalLocation(tz.getLocation('UTC')); 
    }

    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    // Cấu hình iOS cần xin quyền ngay lúc init để tránh lỗi
    final DarwinInitializationSettings iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _notificationsPlugin.initialize(
      InitializationSettings(android: androidSettings, iOS: iosSettings),
    );
    
    _isInitialized = true;
  }

  Future<PermissionStatus> checkPermissionStatus() async {
    return await Permission.notification.status;
  }

  Future<bool> requestPermission() async {
    if (Platform.isAndroid) {
      final androidImplementation = _notificationsPlugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      
      // 1. Xin quyền hiện thông báo (Android 13+)
      if (androidImplementation != null) {
        await androidImplementation.requestNotificationsPermission();
      }

      // 2. Xin quyền Lịch chính xác (Exact Alarm) - Android 12+
      // Nếu không có quyền này, hàm zonedSchedule sẽ CRASH app
      var status = await Permission.scheduleExactAlarm.status;
      if (status.isDenied) {
        // Trên một số máy, phải mở setting cho user bật
        // Nhưng tạm thời ta request, nếu user từ chối thì chịu
        await Permission.scheduleExactAlarm.request();
      }
    }
    return true;
  }

  // Tạo ID duy nhất cho từng thói quen vào từng ngày cụ thể (để tránh xung đột)
  int _generateNotificationId(String habitId, {int? dayOfWeek}) {
    if (dayOfWeek == null) return habitId.hashCode; 
    // Kết hợp ID và Thứ để tạo ra ID khác nhau cho T2, T3...
    return "${habitId}_$dayOfWeek".hashCode;
  }

  // 1. Hủy TOÀN BỘ thông báo của 1 Habit (Dùng khi xóa hoặc hoàn thành)
  Future<void> cancelNotificationForHabit(String habitId) async {
    // Hủy ID gốc (nếu có)
    await _notificationsPlugin.cancel(habitId.hashCode);
    // Hủy ID của tất cả các thứ trong tuần (1-7)
    for (int i = 1; i <= 7; i++) {
      await _notificationsPlugin.cancel(_generateNotificationId(habitId, dayOfWeek: i));
    }
  }

  // 2. Lên lịch THEO NGÀY CỤ THỂ TRONG TUẦN (Weekly)
  // Dùng cho: Chọn T2, T4, T6
  Future<void> scheduleWeeklyHabit({
    required String habitId,
    required String title,
    required TimeOfDay time,
    required List<int> weekdays, // List [1, 3, 5] (T2, T4, T6)
  }) async {
    if (!_isInitialized) await initialize();

    // [FIX] Kiểm tra quyền trước khi đặt lịch để tránh crash
    if (Platform.isAndroid) {
       if (await Permission.scheduleExactAlarm.isDenied) {
         debugPrint("❌ Không có quyền Exact Alarm -> Bỏ qua đặt lịch để tránh crash");
         return; 
       }
    }
    // Hủy cũ trước khi đặt mới
    await cancelNotificationForHabit(habitId);

    for (int day in weekdays) {
      await _scheduleForSpecificDay(habitId, title, time, day);
    }
  }

  Future<void> _scheduleForSpecificDay(String habitId, String title, TimeOfDay time, int day) async {
    try {
      final now = tz.TZDateTime.now(tz.local);
      
      // Tìm ngày gần nhất khớp với 'day' (Thứ) và 'time' (Giờ)
      tz.TZDateTime scheduledDate = tz.TZDateTime(tz.local, now.year, now.month, now.day, time.hour, time.minute);
      
      // Loop để tìm đúng thứ trong tuần
      while (scheduledDate.weekday != day) {
        scheduledDate = scheduledDate.add(const Duration(days: 1));
      }
      // Nếu giờ đã qua -> Cộng thêm 1 tuần
      if (scheduledDate.isBefore(now)) {
        scheduledDate = scheduledDate.add(const Duration(days: 7));
      }

      int notifId = _generateNotificationId(habitId, dayOfWeek: day);

      await _notificationsPlugin.zonedSchedule(
        notifId,
        title,
        "Đến giờ thực hiện thói quen!",
        scheduledDate,
        NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId, _channelName,
            channelDescription: 'Nhắc nhở thói quen',
            importance: Importance.max, priority: Priority.high,
            icon: '@mipmap/ic_launcher',
            // [QUAN TRỌNG] Để nó không hiện lại nếu đã xong, ta quản lý bằng code check-in
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime, // [QUAN TRỌNG] Lặp lại đúng thứ này hàng tuần
      );
    } catch (e) {
      debugPrint("❌ Lỗi đặt lịch T$day: $e");
    }
  }

  // 3. Lên lịch MỘT LẦN (One-shot)
  // Dùng cho: Interval (3 ngày 1 lần) - Ta tính ngày kế tiếp rồi đặt
  Future<void> scheduleOneShot({
    required String habitId,
    required String title,
    required DateTime date,
  }) async {
    if (!_isInitialized) await initialize();
    try {
      await _notificationsPlugin.zonedSchedule(
        habitId.hashCode, // One-shot dùng ID gốc
        title,
        "Đến giờ thực hiện thói quen!",
        tz.TZDateTime.from(date, tz.local),
        NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId, _channelName,
            importance: Importance.max, priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        // Không có matchDateTimeComponents -> Chỉ báo 1 lần
      );
    } catch (e) {
      debugPrint("❌ Lỗi One-shot: $e");
    }
  }
  // Lên lịch cho Nhiệm vụ (Task)
  Future<void> scheduleTaskNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
  }) async {
    if (!_isInitialized) await initialize();

    try {
      if (scheduledDate.isBefore(DateTime.now())) return;

      await _notificationsPlugin.zonedSchedule(
        id,
        title,
        body,
        tz.TZDateTime.from(scheduledDate, tz.local),
        NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            _channelName,
            channelDescription: 'Nhắc nhở nhiệm vụ',
            importance: Importance.max,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
            playSound: true,
            enableVibration: true,
            category: AndroidNotificationCategory.reminder,
          ),
          iOS: const DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (e) {
      debugPrint("Lỗi lên lịch Task: $e");
    }
  }

  // Lên lịch cho Thói quen (Habit) - Lặp lại hàng ngày
  Future<void> scheduleDailyHabit({
    required int id,
    required String title,
    required TimeOfDay time,
    bool isNextDay = false,
  }) async {
    if (!_isInitialized) await initialize();

    try {
      final now = tz.TZDateTime.now(tz.local);
      var scheduledDate = tz.TZDateTime(tz.local, now.year, now.month, now.day, time.hour, time.minute);
      
      if (isNextDay || scheduledDate.isBefore(now)) {
        scheduledDate = scheduledDate.add(const Duration(days: 1));
      }

      await _notificationsPlugin.zonedSchedule(
        id,
        title,
        "Đã đến giờ thực hiện thói quen của bạn!",
        scheduledDate,
        NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            _channelName,
            channelDescription: 'Nhắc nhở thói quen hàng ngày',
            importance: Importance.max,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
            playSound: true,
            enableVibration: true,
            category: AndroidNotificationCategory.reminder,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time, 
      );
    } catch (e) {
      debugPrint("Lỗi lên lịch Habit: $e");
    }
  }

  Future<void> cancelNotification(int id) async {
    await _notificationsPlugin.cancel(id);
  }
  
  Future<void> cancelAll() async {
    await _notificationsPlugin.cancelAll();
  }
}