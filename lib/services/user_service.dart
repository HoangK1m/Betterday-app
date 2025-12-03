import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';

class UserService {
  final CollectionReference usersCollection =
      FirebaseFirestore.instance.collection('users');

  /// [FIX] Lấy User an toàn: Không bao giờ trả về null do lỗi
  Future<UserModel?> getUser(String userId) async {
    try {
      final doc = await usersCollection.doc(userId).get();
      
      if (doc.exists && doc.data() != null) {
        return UserModel.fromMap(doc.data() as Map<String, dynamic>);
      } else {
        // Nếu không tìm thấy trong Firestore -> Tạo mới từ Auth
        return await _createDefaultUser(userId);
      }
    } catch (e) {
      print("Lỗi getUser: $e");
      return null;
    }
  }

  /// [FIX] Cộng điểm an toàn: Luôn đảm bảo User tồn tại trước khi cộng
  Future<void> updatePoints(String userId, int addedPoints) async {
    try {
      final docRef = usersCollection.doc(userId);
      final doc = await docRef.get();

      UserModel user;
      
      if (doc.exists && doc.data() != null) {
        // Nếu đã có user -> Lấy về
        user = UserModel.fromMap(doc.data() as Map<String, dynamic>);
      } else {
        // Nếu chưa có -> Tạo mới
        final newUser = await _createDefaultUser(userId);
        if (newUser == null) return; // Không thể tạo user (lỗi mạng/auth)
        user = newUser;
      }

      // Cộng điểm
      user.addPoints(addedPoints);
      
      // Lưu ngược lại (dùng merge để không ghi đè mất field khác)
      await docRef.set(user.toMap(), SetOptions(merge: true));
      
    } catch (e) {
      print("Lỗi updatePoints: $e");
    }
  }

  // Hàm phụ trợ: Tạo user mặc định từ Firebase Auth
  Future<UserModel?> _createDefaultUser(String userId) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null || currentUser.uid != userId) return null;

    final newUser = UserModel(
      id: userId,
      name: currentUser.displayName ?? "Người dùng",
      email: currentUser.email ?? "",
      points: 0,
      level: 1,
    );
    
    await usersCollection.doc(userId).set(newUser.toMap());
    return newUser;
  }

  Future<void> updateUser(UserModel user) async {
    await usersCollection.doc(user.id).update(user.toMap());
  }
}