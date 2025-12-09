// [FILE: lib/services/community_service.dart]
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'habit_service.dart';

class CommunityService {
  static final CommunityService instance = CommunityService._internal();
  CommunityService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String get _currentUserId => FirebaseAuth.instance.currentUser?.uid ?? '';

  // ================= THỬ THÁCH =================
  Stream<QuerySnapshot> getChallenges() {
    return _firestore.collection('challenges').snapshots();
  }

  Future<void> joinChallenge(String challengeId, Map<String, dynamic> habitData) async {
    if (_currentUserId.isEmpty) return;
    try {
      await _firestore.collection('challenges').doc(challengeId).update({
        'participants': FieldValue.arrayUnion([_currentUserId])
      });
      
      // [QUAN TRỌNG] Lấy trích dẫn từ habitData (do Admin nhập lúc tạo)
      // Lưu ý: Lúc tạo Admin nhập vào field 'description' trong habitData
      String quote = habitData['description'] ?? "Cùng nhau tiến bộ mỗi ngày!";

      await HabitService.instance.addHabit(
        title: habitData['title'],
        description: quote, // Lưu trích dẫn gốc vào đây
        iconCode: habitData['iconCode'] ?? '🏆',
        colorValue: habitData['colorValue'] ?? 4294198070,
        startDate: DateTime.now(),
        targetDays: habitData['targetDays'] ?? 21,
        frequency: List<int>.from(habitData['frequency'] ?? [1,2,3,4,5,6,7]),
        repeatInterval: 1,
        group: 'Thử thách',
      );
    } catch (e) {
      print("Lỗi join challenge: $e");
    }
  }

  

  // ================= BẢNG TIN (FEED) =================

  // 1. LẤY BÀI ĐĂNG CÔNG KHAI
  Stream<QuerySnapshot> getPublicPosts() {
    return _firestore
        .collection('posts')
        .where('status', isEqualTo: 'published')
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  // 2. LẤY KHO BÀI NHÁP CỦA TÔI
  Stream<QuerySnapshot> getMyDrafts() {
    if (_currentUserId.isEmpty) return const Stream.empty();
    return _firestore
        .collection('posts')
        .where('userId', isEqualTo: _currentUserId)
        .where('status', isEqualTo: 'draft')
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  // 3. TẠO BÀI VIẾT (QUAN TRỌNG: Hàm này xử lý cả Nháp và Đăng)
  Future<void> createPost({
    required String content, 
    String type = 'user_post', 
    String status = 'pending',
    String? quote,
    String? customAuthorName
  }) async {
    if (_currentUserId.isEmpty) return;
    
    // Lấy thông tin user để lưu kèm bài viết
    String authorName = customAuthorName ?? 'Người dùng';
    String? avatarUrl;
    // Nếu không phải Admin đăng thông báo, lấy thông tin user thật
    if (customAuthorName == null) {
      final userDoc = await _firestore.collection('users').doc(_currentUserId).get();
      final userData = userDoc.data();
      authorName = userData?['name'] ?? 'Người dùng';
      avatarUrl = userData?['photoURL'];
    }

    await _firestore.collection('posts').add({
      'userId': _currentUserId,
      'authorName': authorName,
      'avatarUrl': avatarUrl,
      'content': content,
      'quote': quote ?? '',
      'type': type, 
      'status': status,
      'reactions': {},
      'timestamp': FieldValue.serverTimestamp(),
      'action': '', 
    });
  }

  // 4. HÀM RIÊNG ĐỂ TẠO NHÁP (Dùng cho Auto Post)
  Future<void> createDraftPost({required String content, required String type}) async {
    await createPost(content: content, type: type);
  }

  // 5. ĐĂNG BÀI TỪ KHO NHÁP
  Future<void> publishPost(String postId) async {
    await _firestore.collection('posts').doc(postId).update({
      'status': 'published',
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  // 6. XÓA BÀI
  Future<void> deletePost(String postId) async {
    await _firestore.collection('posts').doc(postId).delete();
  }

  // 7. THẢ TIM
  Future<void> toggleReaction(String postId, String reactionType) async {
    if (_currentUserId.isEmpty) return;
    final docRef = _firestore.collection('posts').doc(postId);
    final doc = await docRef.get();
    if (doc.exists) {
      Map<String, dynamic> reactions = Map<String, dynamic>.from(doc.data()?['reactions'] ?? {});
      if (reactions[_currentUserId] == reactionType) {
        reactions.remove(_currentUserId);
      } else {
        reactions[_currentUserId] = reactionType;
      }
      await docRef.update({'reactions': reactions});
    }
  }

  // 8. TỰ ĐỘNG TẠO DỮ LIỆU MẪU (Cho Admin test)
  Future<void> seedDuolingoData() async {
    final posts = await _firestore.collection('posts').limit(1).get();
    if (posts.docs.isNotEmpty) return;

    await createPost(
      content: 'Chào mừng đến với BetterDay! Hãy hoàn thành thói quen để lên cấp nhé. 🌱',
      type: 'system_level',
      status: 'published',
    );
  }
  
  // 9. TỰ ĐỘNG POST (Gọi từ các service khác)
  Future<void> autoPostLevelUp(int newLevel) async {
    // [LOGIC MỚI] Chỉ tạo bài nháp khi đạt Cấp độ 7 trở lên (Mỗi cấp đều tạo)
    if (newLevel >= 7) {
      await createPost(
        content: "Vừa đạt Level $newLevel! Một cột mốc đáng nhớ. 🚀",
        type: 'level_up',
        // [SỬA] Chuyển thành 'draft' để vào Kho chia sẻ thay vì đăng ngay
        status: 'draft', 
      );
    }
  }
  Future<void> autoPostChallengeComplete(String challengeTitle, String quote, int targetDays) async {
    // [LOGIC MỚI] Chỉ tạo bài nháp nếu thói quen kéo dài TRÊN 21 ngày
    if (targetDays > 21) {
      await createPost(
        // VD: Đã hoàn thành xuất sắc thử thách 30 ngày...
        content: "Đã hoàn thành xuất sắc thử thách $targetDays ngày: '$challengeTitle'! 🎉", 
        type: 'challenge_complete', 
        quote: quote,
        status: 'draft', // Lưu vào kho nháp
      );
    }
    
    // Vẫn luôn tăng số đếm người hoàn thành trong Database (để thống kê cho Admin/User xem)
    // Việc này độc lập với việc có tạo bài share hay không
    await incrementChallengeCompletion(challengeTitle);
  }
  // [MỚI] Hàm cập nhật số người hoàn thành thử thách
  Future<void> incrementChallengeCompletion(String challengeTitle) async {
    // Tìm challenge dựa trên tiêu đề (hoặc ID nếu bạn lưu ID vào habit)
    final snapshot = await _firestore.collection('challenges')
        .where('title', isEqualTo: challengeTitle)
        .limit(1)
        .get();

    if (snapshot.docs.isNotEmpty) {
      final docRef = snapshot.docs.first.reference;
      await docRef.update({
        'completedCount': FieldValue.increment(1) // Tăng 1 đơn vị
      });
    }
  }
  Future<void> updateChallengeAndReset(String docId, Map<String, dynamic> newData) async {
    // Cập nhật thông tin mới VÀ xóa sạch mảng 'participants' (Reset)
    await _firestore.collection('challenges').doc(docId).update({
      'title': newData['title'],
      'subtitle': newData['subtitle'],
      'iconCode': newData['iconCode'],
      'colorValue': newData['colorValue'],
      'habitData': newData['habitData'], // Cập nhật dữ liệu thói quen bên trong
      'participants': [], // [QUAN TRỌNG] Reset người tham gia về rỗng
      'completedCount': 0, // Reset số người hoàn thành (nếu muốn)
    });
  }
  // [SỬA] Thêm quote mặc định cho bài Admin
  Future<void> postAdminAnnouncement(String content) async {
    await createPost(
      content: content,
      type: 'admin_announcement',
      status: 'published',
      customAuthorName: 'Admin',
      quote: 'Thông báo từ hệ thống', // [MỚI] Thêm dòng này
    );
  }
}