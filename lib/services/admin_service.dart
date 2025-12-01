import 'package:cloud_firestore/cloud_firestore.dart';

class AdminService {
  // Singleton
  static final AdminService instance = AdminService._internal();
  AdminService._internal();

  final CollectionReference _usersRef = FirebaseFirestore.instance.collection('users');

  // 1. LẤY DANH SÁCH USER (STREAM)
  Stream<QuerySnapshot> getAllUsers() {
    // Sắp xếp theo ngày tạo (nếu có trường createdAt), hoặc theo email
    return _usersRef.orderBy('email').snapshots();
  }

  // 2. CẬP NHẬT VAI TRÒ (Phân quyền Admin/User)
  Future<void> updateUserRole(String uid, String newRole) async {
    await _usersRef.doc(uid).update({'role': newRole});
  }

  // 3. XÓA USER (Xóa khỏi Firestore)
  // Lưu ý: Hàm này chỉ xóa thông tin hiển thị trong Database. 
  // Để xóa tài khoản đăng nhập (Auth), cần dùng Cloud Functions (Nâng cao).
  Future<void> deleteUserDoc(String uid) async {
    await _usersRef.doc(uid).delete();
  }
}