import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/habit_model.dart'; 

class HabitService {
  // Singleton pattern: Chỉ tạo 1 instance duy nhất trong toàn app
  static final HabitService instance = HabitService._internal();
  HabitService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Lấy User ID hiện tại
  String get _currentUserId => _auth.currentUser?.uid ?? '';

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
        DateTime habitStartDate = DateTime(habit.startDate.year, habit.startDate.month, habit.startDate.day);
        if (selectedDate.isBefore(habitStartDate)) return false;

        // B. Kiểm tra Thứ (Frequency) - Điều kiện tiên quyết
        if (!habit.frequency.contains(selectedDate.weekday)) return false;

        // C. Kiểm tra Mục tiêu (Target Days) - Logic đếm số lần
        if (habit.targetDays > 0) {
          // Nếu có giới hạn số ngày, ta phải tính xem ngày hiện tại (selectedDate)
          // có nằm trong phạm vi cho phép không.
          // Cách tính: Đếm số ngày hợp lệ từ StartDate đến SelectedDate.
          // Nếu count > targetDays -> Đã vượt quá -> Ẩn
          
          int validDaysCount = 0;
          DateTime tempDate = habitStartDate;
          
          // Vòng lặp kiểm tra từng ngày từ lúc bắt đầu đến ngày đang chọn
          while (!tempDate.isAfter(selectedDate)) {
            if (habit.frequency.contains(tempDate.weekday)) {
              validDaysCount++;
            }
            tempDate = tempDate.add(const Duration(days: 1));
          }

          if (validDaysCount > habit.targetDays) return false;
        }

        return true;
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
      'isImportant': isImportant,
      'isUrgent': isUrgent,
    };

    await _firestore.collection('habits').add(newHabit);
  }

  // 3. CHECK-IN / UN-CHECK (LOGIC MỚI: Check theo ngày cụ thể)
  Future<void> toggleCheckIn(Habit habit, DateTime date) async {
    final docRef = _firestore.collection('habits').doc(habit.id);
    
    // Chuẩn hóa ngày về 00:00:00
    DateTime dateOnly = DateTime(date.year, date.month, date.day);
    Timestamp timestamp = Timestamp.fromDate(dateOnly);

    if (habit.isCompletedOnDate(dateOnly)) {
      // Bỏ check: Xóa ngày khỏi mảng
      await docRef.update({
        'completedDates': FieldValue.arrayRemove([timestamp])
      });
    } else {
      // Check: Thêm ngày vào mảng
      await docRef.update({
        'completedDates': FieldValue.arrayUnion([timestamp])
      });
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
        'list': ['Được đề xuất', 'Cuộc sống', 'Sức khỏe', 'Thể thao', 'Học tập']
      });
    }
  }

  // 12. CẬP NHẬT DANH SÁCH DANH MỤC
  Future<void> updateCategories(List<String> newCategories) async {
    await _firestore.collection('app_configs').doc('categories').update({
      'list': newCategories
    });
  }
}