import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/habit_model.dart';
import 'user_service.dart';
import 'package:flutter/material.dart';
import 'community_service.dart';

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
    };

    await _firestore.collection('habits').add(newHabit);
  }

  // 3. CHECK-IN / UN-CHECK (LOGIC MỚI: Check theo ngày cụ thể)
  Future<void> toggleCheckIn(Habit habit, DateTime date) async {
    final docRef = _firestore.collection('habits').doc(habit.id);
    DateTime dateOnly = DateTime(date.year, date.month, date.day);
    Timestamp timestamp = Timestamp.fromDate(dateOnly);

    if (habit.isCompletedOnDate(dateOnly)) {
      // UN-CHECK: Trừ điểm
      await docRef.update({
        'completedDates': FieldValue.arrayRemove([timestamp]),
      });
      await UserService().updatePoints(_currentUserId, -1);
    } else {
      // CHECK-IN: Cộng điểm
      await docRef.update({
        'completedDates': FieldValue.arrayUnion([timestamp]),
      });
      await UserService().updatePoints(_currentUserId, 1);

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
}
