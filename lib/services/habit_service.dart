import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/habit_model.dart';
import 'user_service.dart';
import 'package:flutter/material.dart';
import 'community_service.dart';
import 'notification_service.dart';

class HabitService {
  // Singleton pattern: Chỉ tạo 1 instance duy nhất trong toàn app
  static final HabitService instance = HabitService._internal();
  HabitService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Lấy User ID hiện tại
  String get _currentUserId => _auth.currentUser?.uid ?? '';

  Future<List<Habit>> getAllHabits() async {
    if (_currentUserId.isEmpty) return [];
    try {
      final snapshot = await _firestore
          .collection('habits')
          .where('userId', isEqualTo: _currentUserId)
          .get();
      return snapshot.docs
          .map((doc) => Habit.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      debugPrint("Lỗi getAllHabits: $e");
      return [];
    }
  }

  // ==========================================================
  // PHẦN 1: QUẢN LÝ THÓI QUEN CÁ NHÂN (Của User)
  // ==========================================================

  // 1. LẤY DANH SÁCH THÓI QUEN THEO NGÀY
  Stream<List<Habit>> getHabitsByDate(DateTime date) {
    if (_currentUserId.isEmpty) return Stream.value([]);

    DateTime selectedDate = DateTime(date.year, date.month, date.day);

    return _firestore
        .collection('habits')
        .where('userId', isEqualTo: _currentUserId)
        .snapshots()
        .map((snapshot) {
          List<Habit> allHabits = snapshot.docs.map((doc) {
            return Habit.fromMap(doc.data(), doc.id);
          }).toList();

          return allHabits.where((habit) {
            // A. Ngày bắt đầu
            DateTime habitStartDate = DateTime(
              habit.startDate.year,
              habit.startDate.month,
              habit.startDate.day,
            );
            // 1. Nếu ngày chọn nhỏ hơn ngày bắt đầu -> Ẩn
            if (selectedDate.isBefore(habitStartDate)) return false;

            // Tính khoảng cách ngày (Số ngày nguyên)
            int daysDiff = selectedDate.difference(habitStartDate).inDays;

            if (habit.repeatInterval > 1) {
              // Kiểm tra xem ngày này có rơi vào nhịp lặp không
              // Ví dụ: Mỗi 3 ngày -> Ngày 0, 3, 6... (Chia hết cho 3)
              if (daysDiff % habit.repeatInterval != 0) return false;

              // Kiểm tra mục tiêu (Target Days)
              if (habit.targetDays > 0) {
                // Tính xem đây là lần thực hiện thứ mấy
                // Ví dụ: Ngày 0 là lần 1, Ngày 3 là lần 2...
                // Công thức: (Khoảng cách / Interval) + 1
                int occurrenceIndex = (daysDiff ~/ habit.repeatInterval) + 1;

                // Nếu vượt quá số lần mục tiêu -> Ẩn
                if (occurrenceIndex > habit.targetDays) return false;
              }

              return true; // Hợp lệ
            } // === TRƯỜNG HỢP B: LẶP THEO THỨ (Daily / Frequency) ===
            else {
              // Kiểm tra thứ trong tuần
              if (!habit.frequency.contains(selectedDate.weekday)) return false;

              // Kiểm tra mục tiêu (Target Days)
              // Với trường hợp này, ta buộc phải dùng vòng lặp để đếm vì có thể có ngày nghỉ
              if (habit.targetDays > 0) {
                int validDaysCount = 0;
                DateTime tempDate = habitStartDate;

                // Chạy từ ngày bắt đầu đến ngày đang chọn để đếm số ngày hợp lệ
                while (!tempDate.isAfter(selectedDate)) {
                  if (habit.frequency.contains(tempDate.weekday)) {
                    validDaysCount++;
                  }
                  tempDate = tempDate.add(const Duration(days: 1));
                }

                if (validDaysCount > habit.targetDays) return false;
              }

              return true;
            }
          }).toList();
        });
  }

  // 2. THÊM THÓI QUEN MỚI
  Future<void> addHabit({
    required String title,
    String description = '',
    String iconCode = '😊',
    bool isSystemIcon = false,
    int colorValue = 4294198070,
    String group = 'Khác',
    required DateTime startDate,
    required int targetDays,
    required List<int> frequency,
    required int repeatInterval,
    String targetDetails = '',
    bool isImportant = false,
    bool isUrgent = false,
    TimeOfDay? reminderTime,
  }) async {
    if (_currentUserId.isEmpty) return;

    final newHabit = {
      'userId': _currentUserId,
      'title': title,
      'description': description,
      'iconCode': iconCode,
      'isSystemIcon': isSystemIcon,
      'colorValue': colorValue,
      'completedDates': [],
      'createdAt': Timestamp.now(),
      'group': group,
      'startDate': Timestamp.fromDate(startDate),
      'targetDays': targetDays,
      'frequency': frequency,
      'targetDetails': targetDetails,
      'repeatInterval': repeatInterval,
      'isImportant': isImportant,
      'isUrgent': isUrgent,
      'reminderHour': reminderTime?.hour,
      'reminderMinute': reminderTime?.minute,
    };

    DocumentReference docRef = await _firestore.collection('habits').add(newHabit);
    // [LÊN LỊCH THÔNG BÁO]
    if (reminderTime != null) {
      try {
        await _scheduleNotificationForHabit(
          habitId: docRef.id,
          title: title,
          reminderTime: reminderTime,
          frequency: frequency,
          repeatInterval: repeatInterval,
          startDate: startDate
        );
      } catch (e) {
        debugPrint("⚠️ Lỗi lên lịch thông báo: $e");
        // Không throw lỗi ra ngoài để UI vẫn pop được
      }
    }
  }

  // Hàm phụ trợ để định tuyến cách đặt lịch
  Future<void> _scheduleNotificationForHabit({
    required String habitId,
    required String title,
    required TimeOfDay reminderTime,
    required List<int> frequency,
    required int repeatInterval,
    required DateTime startDate,
  }) async {
    // A. Nếu là Interval (> 1 ngày) -> Tính ngày tiếp theo và đặt One-shot
    if (repeatInterval > 1) {
      DateTime now = DateTime.now();
      DateTime nextDate = DateTime(startDate.year, startDate.month, startDate.day, reminderTime.hour, reminderTime.minute);
      
      // Tìm ngày hợp lệ tiếp theo trong tương lai
      while (nextDate.isBefore(now)) {
        nextDate = nextDate.add(Duration(days: repeatInterval));
      }
      
      await NotificationService.instance.scheduleOneShot(
        habitId: habitId, 
        title: "Thói quen: $title", 
        date: nextDate
      );
    } 
    // B. Nếu là Hàng ngày hoặc Chọn thứ (Frequency)
    else {
      // Nếu chọn full tuần (1-7) -> Gửi list full
      // Nếu chọn lẻ (2,4,6) -> Gửi list lẻ
      await NotificationService.instance.scheduleWeeklyHabit(
        habitId: habitId,
        title: "Thói quen: $title",
        time: reminderTime,
        weekdays: frequency
      );
    }
  }

  // 3. CHECK-IN / UN-CHECK (LOGIC MỚI: Check theo ngày cụ thể)
  Future<void> toggleCheckIn(Habit habit, DateTime date) async {
    final docRef = _firestore.collection('habits').doc(habit.id);
    DateTime dateOnly = DateTime(date.year, date.month, date.day);
    Timestamp timestamp = Timestamp.fromDate(dateOnly);
    bool isToday = DateUtils.isSameDay(date, DateTime.now());

    if (habit.isCompletedOnDate(dateOnly)) {
      // UN-CHECK: Trừ điểm
      await docRef.update({
        'completedDates': FieldValue.arrayRemove([timestamp]),
      });
      await UserService().updatePoints(_currentUserId, -1);

      // [LOGIC THÔNG BÁO] Nếu bỏ check hôm nay -> Bật lại thông báo hôm nay (nếu còn hạn)
      if (isToday && habit.reminderTime != null) {
        // Gọi lại hàm schedule để nó đặt lại lịch cho các ngày (bao gồm hôm nay nếu chưa qua giờ)
        await _scheduleNotificationForHabit(
          habitId: habit.id,
          title: habit.title,
          reminderTime: habit.reminderTime!,
          frequency: habit.frequency,
          repeatInterval: habit.repeatInterval,
          startDate: habit.startDate
        );
      }
    } else {
      // CHECK-IN: Cộng điểm
      await docRef.update({
        'completedDates': FieldValue.arrayUnion([timestamp]),
      });
      await UserService().updatePoints(_currentUserId, 1);

      // [LOGIC] Nếu xong hôm nay -> HỦY thông báo của RIÊNG HÔM NAY
      if (isToday && habit.reminderTime != null) {
        // Nếu là Interval > 1, hủy ID gốc
        if (habit.repeatInterval > 1) {
           await NotificationService.instance.cancelNotification(habit.id.hashCode);
           
           // (Nâng cao) Tính ngày lặp tiếp theo và đặt lịch mới luôn cho tương lai
           // DateTime nextRun = DateTime.now().add(Duration(days: habit.repeatInterval));
           // ... gọi scheduleOneShot(nextRun)
        } else {
           // Nếu là Weekly/Daily: Chỉ hủy thông báo của Thứ hôm nay
           // Các thứ khác trong tuần vẫn giữ nguyên
           // Nhưng vì thư viện zonedSchedule lặp lại, ta không thể "tắt 1 ngày" trong chuỗi lặp.
           // => Cách tốt nhất: Hủy toàn bộ, sau đó đặt lại lịch NHƯNG bỏ qua hôm nay? KHÓ.
           
           // => GIẢI PHÁP THỰC TẾ: Hủy ID của thứ hôm nay.
           // Vì ta dùng ID = hash(habitId + weekday), nên ta chỉ cần hủy đúng ID đó.
           // zonedSchedule của ngày hôm nay sẽ bị mất, nhưng tuần sau nó có tự tạo lại không?
           // KHÔNG. Nếu cancel zonedSchedule, nó mất vĩnh viễn.
           
           // => VẬY NÊN: Ta Hủy cái cũ, và đặt lại cái mới bắt đầu từ TUẦN SAU (cho riêng thứ này)
           // Tuy nhiên, logic này phức tạp.
           
           // => GIẢI PHÁP ĐƠN GIẢN NHẤT MÀ HIỆU QUẢ:
           // Hủy thông báo hôm nay.
           // Khi User mở app vào ngày mai (hoặc lần tới), App sẽ tự đồng bộ lại (cần thêm logic sync ở Main).
           // HOẶC: Chấp nhận hủy luôn lịch của Thứ này.
           // Khi User Un-check, ta lại gọi `_scheduleNotificationForHabit` để khôi phục.
           
           // Code thực hiện: Hủy thông báo của thứ hôm nay
           // (Lưu ý: Việc này sẽ hủy luôn lịch lặp của Thứ này cho các tuần sau.
           // Nhưng thói quen tốt là User vào App mỗi ngày, nên ta có thể check lại lịch sau)
           // Tạm thời: Hủy hết cho đỡ phiền hôm nay.
           await NotificationService.instance.cancelNotificationForHabit(habit.id);
           
           // Sau đó đặt lại lịch NHƯNG loại bỏ ngày hôm nay ra khỏi danh sách (Hack)
           // Thôi, cách an toàn nhất: Cứ hủy. Ngày mai User vào App, ta sẽ check và đặt lại (Cần thêm logic ở MainScreen).
        }
      }

      // [LOGIC MỚI - ĐÃ SỬA]
      int newTotal = habit.totalCompleted + 1;

      // ƯU TIÊN 1: Kiểm tra xem đã VỀ ĐÍCH chưa?
      // Nếu có mục tiêu (targetDays > 0) và số ngày làm == mục tiêu
      if (habit.targetDays > 0 && newTotal == habit.targetDays) {
        // Đây là ngày cuối cùng! -> Gọi hàm Chúc mừng hoàn thành
        // Truyền habit.targetDays để hiện đúng số 9 (hoặc 21, 30...) thay vì số hiện tại
        await CommunityService.instance.autoPostChallengeComplete(
          habit.title, 
          habit.description,
          habit.targetDays // [QUAN TRỌNG] Truyền tổng ngày mục tiêu
        );
      } 
    }
  }

  // 4. XÓA THÓI QUEN
  Future<void> deleteHabit(String habitId) async {
    await _firestore.collection('habits').doc(habitId).delete();
    await NotificationService.instance.cancelNotification(habitId.hashCode);
  }
  Future<void> deleteMultipleHabits(List<String> habitIds) async {
    final batch = _firestore.batch();
    for (String id in habitIds) {
      batch.delete(_firestore.collection('habits').doc(id));
    }
    // Cam kết xóa trên DB trước (nhanh)
    await batch.commit();

    // Sau đó chạy ngầm hủy thông báo (không cần chờ)
    for (String id in habitIds) {
      NotificationService.instance.cancelNotificationForHabit(id);
    }
  }
  // ==========================================================
  // PHẦN 2: DỮ LIỆU MẪU (BỘ SƯU TẬP CHO ADMIN)
  // ==========================================================

  // 5. LẤY DANH SÁCH MẪU (TEMPLATES)
  Stream<QuerySnapshot> getHabitTemplates() {
    return _firestore.collection('habit_templates').snapshots();
  }

  // 6. HÀM TẠO DỮ LIỆU MẪU TỰ ĐỘNG (Seeding)
  // Hàm này sẽ kiểm tra nếu chưa có dữ liệu mẫu thì tự thêm vào Firebase
  Future<void> seedSampleTemplates() async {
    final templates = _firestore.collection('habit_templates');

    // Kiểm tra xem đã có dữ liệu chưa, nếu có rồi thì không thêm nữa
    final snapshot = await templates.get();
    if (snapshot.docs.isNotEmpty) return;

    // Danh sách mẫu
    List<Map<String, dynamic>> sampleData = [
      {
        'title': 'Check-in mỗi ngày',
        'subtitle': 'Cố gắng hơn một chút để trở nên tốt hơn',
        'category': 'Được đề xuất',
        'iconCode': '😊',
        'colorValue': 0xFF81C784, // Xanh lá
      },
      {
        'title': 'Uống nước',
        'subtitle': 'Dưỡng ẩm da',
        'category': 'Sức khỏe',
        'iconCode': '🥤',
        'colorValue': 0xFF64B5F6, // Xanh dương
      },
      {
        'title': 'Ăn sáng',
        'subtitle': 'Cuộc sống bắt đầu sau bữa sáng',
        'category': 'Cuộc sống',
        'iconCode': '🍞',
        'colorValue': 0xFFE57373, // Đỏ nhạt
      },
      {
        'title': 'Ăn trái cây',
        'subtitle': 'Giữ sức khỏe, hạnh phúc hơn',
        'category': 'Sức khỏe',
        'iconCode': '🍌',
        'colorValue': 0xFFAED581, // Xanh cốm
      },
      {
        'title': 'Dậy sớm',
        'subtitle': 'Hãy thức dậy và trở nên tuyệt vời',
        'category': 'Được đề xuất',
        'iconCode': '☀',
        'colorValue': 0xFFFFD54F, // Vàng
      },
      {
        'title': 'Đi ngủ sớm',
        'subtitle': 'Mơ ước mơ cao cả',
        'category': 'Sức khỏe',
        'iconCode': '💤',
        'colorValue': 0xFF7986CB, // Tím nhạt
      },
      {
        'title': 'Học từ mới',
        'subtitle': 'Số nhỏ, kết quả lớn',
        'category': 'Cuộc sống',
        'iconCode': '📖',
        'colorValue': 0xFF4DD0E1, // Cyan
      },
    ];

    for (var data in sampleData) {
      await templates.add(data);
    }
  }

  // 7. THÊM HABIT TEMPLATE (Cho Admin)
  Future<void> addHabitTemplate({
    required String title,
    required String subtitle,
    required String category,
    required String iconCode,
    required int colorValue,
  }) async {
    await _firestore.collection('habit_templates').add({
      'title': title,
      'subtitle': subtitle,
      'category': category,
      'iconCode': iconCode,
      'colorValue': colorValue,
    });
  }

  // 8. CẬP NHẬT TEMPLATE
  Future<void> updateHabitTemplate({
    required String docId,
    required String title,
    required String subtitle,
    required String category,
    required String iconCode,
    required int colorValue,
  }) async {
    await _firestore.collection('habit_templates').doc(docId).update({
      'title': title,
      'subtitle': subtitle,
      'category': category,
      'iconCode': iconCode,
      'colorValue': colorValue,
    });
  }

  // 9. XÓA TEMPLATE
  Future<void> deleteHabitTemplate(String docId) async {
    await _firestore.collection('habit_templates').doc(docId).delete();
  }

  // ==========================================================
  // PHẦN 3: QUẢN LÝ DANH MỤC (CATEGORIES)
  // ==========================================================

  // 10. LẤY DANH SÁCH DANH MỤC
  Stream<DocumentSnapshot> getCategories() {
    return _firestore.collection('app_configs').doc('categories').snapshots();
  }

  // 11. KHỞI TẠO DANH MỤC MẶC ĐỊNH (Chạy 1 lần nếu chưa có)
  Future<void> seedCategories() async {
    final docRef = _firestore.collection('app_configs').doc('categories');
    final doc = await docRef.get();
    if (!doc.exists) {
      await docRef.set({
        'list': [
          'Được đề xuất',
          'Cuộc sống',
          'Sức khỏe',
          'Thể thao',
          'Học tập',
        ],
      });
    }
  }

  // 12. CẬP NHẬT DANH SÁCH DANH MỤC
  Future<void> updateCategories(List<String> newCategories) async {
    await _firestore.collection('app_configs').doc('categories').update({
      'list': newCategories,
    });
  }
  Future<void> rescheduleHabitNotification(Habit habit) async {
    if (habit.reminderTime == null) return;
    
    await _scheduleNotificationForHabit(
      habitId: habit.id,
      title: habit.title,
      reminderTime: habit.reminderTime!,
      frequency: habit.frequency,
      repeatInterval: habit.repeatInterval,
      startDate: habit.startDate
    );
  }
  Future<int> cleanupFinishedHabits() async {
    if (_currentUserId.isEmpty) return 0;
    
    int deletedCount = 0;
    DateTime now = DateTime.now();
    DateTime todayMidnight = DateTime(now.year, now.month, now.day);

    try {
      // 1. Lấy tất cả thói quen
      final snapshot = await _firestore.collection('habits').where('userId', isEqualTo: _currentUserId).get();
      final batch = _firestore.batch();

      for (var doc in snapshot.docs) {
        Habit habit = Habit.fromMap(doc.data(), doc.id);

        // ĐIỀU KIỆN 1: Phải là thói quen có mục tiêu (targetDays > 0)
        if (habit.targetDays > 0) {
          // ĐIỀU KIỆN 2: Đã hoàn thành đủ số ngày
          if (habit.completedDates.length >= habit.targetDays) {
            
            // Tìm ngày check-in cuối cùng
            if (habit.completedDates.isNotEmpty) {
              // Sắp xếp để lấy ngày lớn nhất
              List<DateTime> sortedDates = List.from(habit.completedDates);
              sortedDates.sort((a, b) => b.compareTo(a)); // Giảm dần
              DateTime lastCheckIn = sortedDates.first;
              DateTime lastCheckInDateOnly = DateTime(lastCheckIn.year, lastCheckIn.month, lastCheckIn.day);

              // ĐIỀU KIỆN 3: Lần cuối check-in phải là TRƯỚC HÔM NAY
              // (Nghĩa là thói quen xong từ hôm qua, hôm kia... Hôm nay xong thì giữ lại để ngắm)
              if (lastCheckInDateOnly.isBefore(todayMidnight)) {
                // Thỏa mãn tất cả -> Xóa
                batch.delete(doc.reference);
                
                // Hủy luôn thông báo của nó (nếu còn sót)
                NotificationService.instance.cancelNotificationForHabit(habit.id);
                deletedCount++;
              }
            }
          }
        }
      }

      if (deletedCount > 0) {
        await batch.commit();
      }
    } catch (e) {
      debugPrint("Lỗi dọn dẹp thói quen cũ: $e");
    }
    
    return deletedCount;
  }
}
