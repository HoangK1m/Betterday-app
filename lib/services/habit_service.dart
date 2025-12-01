import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/habit_model.dart'; // Đảm bảo đường dẫn import đúng file model của bạn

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

  // 1. LẤY DANH SÁCH THÓI QUEN THEO NGÀY CỤ THỂ
  // Thay thế cho hàm getUserHabits cũ để chỉ hiện thói quen của ngày được chọn
  Stream<List<Habit>> getHabitsByDate(DateTime date) {
    if (_currentUserId.isEmpty) return Stream.value([]);

    // Tính thời điểm bắt đầu ngày (00:00:00) và kết thúc ngày (23:59:59)
    DateTime startOfDay = DateTime(date.year, date.month, date.day);
    DateTime endOfDay = startOfDay.add(const Duration(days: 1)).subtract(const Duration(milliseconds: 1));

    return _firestore
        .collection('habits')
        .where('userId', isEqualTo: _currentUserId)
        // Lọc những thói quen được tạo trong khoảng thời gian của ngày đó
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
        .where('createdAt', isLessThanOrEqualTo: Timestamp.fromDate(endOfDay))
        .orderBy('createdAt', descending: true) // Mới nhất lên đầu
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return Habit.fromMap(doc.data(), doc.id);
      }).toList();
    });
  }

  // 2. THÊM THÓI QUEN MỚI
  Future<void> addHabit({
    required String title,
    String description = '',
    String iconCode = '😊',
    bool isSystemIcon = false,
    int colorValue = 4294198070, // Colors.blue mặc định
    String group = 'Khác',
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
      'completedDays': 0,
      'lastCheckInDate': null,
      'createdAt': Timestamp.now(), // Lưu thời gian tạo là hiện tại
      'group': group,
      'isImportant': isImportant,
      'isUrgent': isUrgent,
    };

    await _firestore.collection('habits').add(newHabit);
  }

  // 3. CHECK-IN / UN-CHECK
  Future<void> toggleCheckIn(Habit habit) async {
    final docRef = _firestore.collection('habits').doc(habit.id);
    final now = DateTime.now();
    
    if (habit.isCompletedToday) {
      // UN-CHECK (Bỏ check)
      await docRef.update({
        'completedDays': FieldValue.increment(-1),
        'lastCheckInDate': null, // Tạm thời set null để báo là chưa check hôm nay
      });
    } else {
      // CHECK-IN
      await docRef.update({
        'completedDays': FieldValue.increment(1),
        'lastCheckInDate': Timestamp.fromDate(now),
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