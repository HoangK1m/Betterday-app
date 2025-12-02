import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';

class UserService {
  final CollectionReference usersCollection =
      FirebaseFirestore.instance.collection('users');

  /// Tạo người dùng mới
  Future<void> createUser(UserModel user) async {
    await usersCollection.doc(user.id).set(user.toMap());
  }

  /// Lấy dữ liệu người dùng từ Firebase
  Future<UserModel?> getUser(String userId) async {
    final doc = await usersCollection.doc(userId).get();
    if (doc.exists) {
      return UserModel.fromMap(doc.data() as Map<String, dynamic>);
    }
    return null;
  }

  /// Cập nhật điểm và cấp độ
  Future<void> updatePoints(String userId, int addedPoints) async {
    final doc = await usersCollection.doc(userId).get();
    if (doc.exists) {
      final user = UserModel.fromMap(doc.data() as Map<String, dynamic>);
      user.addPoints(addedPoints);
      await usersCollection.doc(userId).update(user.toMap());
    }
  }

  /// Cập nhật toàn bộ thông tin người dùng
  Future<void> updateUser(UserModel user) async {
    await usersCollection.doc(user.id).update(user.toMap());
  }
}
