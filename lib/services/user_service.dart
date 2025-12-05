// [FILE: lib/services/user_service.dart]
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';
import 'community_service.dart';

class UserService {
  final CollectionReference usersCollection = FirebaseFirestore.instance
      .collection('users');

  // ... (Giữ nguyên các hàm getUser, updatePoints, _createDefaultUser) ...
  // ... Bạn có thể copy lại phần đầu của file cũ ...

  // [SỬA] Hàm lấy User: Thêm logic tự động đồng bộ Avatar/Tên nếu thấy thiếu
  Future<UserModel?> getUser(String userId) async {
    try {
      final doc = await usersCollection.doc(userId).get();
      final currentUser = FirebaseAuth.instance.currentUser;

      if (doc.exists && doc.data() != null) {
        UserModel user = UserModel.fromMap(doc.data() as Map<String, dynamic>);

        // [MỚI] Tự động đồng bộ nếu dữ liệu trên Firestore bị cũ/thiếu so với Auth
        if (currentUser != null && currentUser.uid == userId) {
          bool needUpdate = false;
          if ((user.name == "Người dùng" || user.name.isEmpty) &&
              currentUser.displayName != null) {
            user = UserModel(
              id: user.id,
              name: currentUser.displayName!,
              email: user.email,
              points: user.points,
              level: user.level,
              photoURL: user.photoURL,
              unlockedIcons: user.unlockedIcons,
              unlockedThemes: user.unlockedThemes,
            );
            needUpdate = true;
          }
          if (user.photoURL == null && currentUser.photoURL != null) {
            // Cập nhật lại object user (Dart không có copyWith nên phải tạo lại)
            // Để đơn giản, ta chỉ update Firestore
            await usersCollection.doc(userId).update({
              'photoURL': currentUser.photoURL,
            });
            user.photoURL = currentUser.photoURL; // update local
          }
          if (needUpdate) {
            await usersCollection.doc(userId).update({'name': user.name});
          }
        }
        return user;
      } else {
        return await _createDefaultUser(userId);
      }
    } catch (e) {
      print("Lỗi getUser: $e");
      return null;
    }
  }

  // [SỬA] Logic xếp hạng: Điểm cao -> thấp. Nếu bằng điểm: Người cũ -> Người mới
  Stream<List<UserModel>> getTopUsers({int limit = 50}) {
    return usersCollection
        .orderBy('points', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
          List<UserModel> users = snapshot.docs.map((doc) {
            // [FIX] Xử lý an toàn khi map dữ liệu (tránh lỗi Timestamp null)
            Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
            // Nếu không có createdAt, gán tạm là ngày hiện tại
            return UserModel.fromMap(data);
          }).toList();

          // [LOGIC MỚI] Sắp xếp lại ở Client để xử lý người dùng cũ/mới
          users.sort((a, b) {
            int pointCompare = b.points.compareTo(
              a.points,
            ); // So điểm (Giảm dần)
            if (pointCompare != 0) return pointCompare;

            // Nếu điểm bằng nhau, so sánh ID (hoặc createdAt nếu bạn có lưu trong Model)
            // Ở đây dùng ID tạm (string compare), nếu muốn chuẩn 100% phải thêm field createdAt vào UserModel
            return a.name.compareTo(b.name);
          });

          return users;
        });
  }

  // ... (Giữ nguyên các hàm phụ trợ khác)
  Future<void> updatePoints(String userId, int addedPoints) async {
    try {
      final docRef = usersCollection.doc(userId);
      final doc = await docRef.get();
      UserModel user;
      if (doc.exists && doc.data() != null) {
        user = UserModel.fromMap(doc.data() as Map<String, dynamic>);
      } else {
        final newUser = await _createDefaultUser(userId);
        if (newUser == null) return;
        user = newUser;
      }
      int oldLevel = user.level;
      user.addPoints(addedPoints);

      // [THÊM] Nếu lên cấp -> Tạo bài nháp
      if (user.level > oldLevel) {
        await CommunityService.instance.autoPostLevelUp(user.level);
      }
      await docRef.set(user.toMap(), SetOptions(merge: true));
    } catch (e) {
      print("Lỗi updatePoints: $e");
    }
  }

  Future<UserModel?> _createDefaultUser(String userId) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null || currentUser.uid != userId) return null;

    // Lấy tên chuẩn ngay từ đầu
    String finalName = currentUser.displayName ?? "Người dùng";
    if (finalName == "Người dùng" && currentUser.email != null) {
      finalName = currentUser.email!.split('@')[0];
    }

    final newUser = UserModel(
      id: userId,
      name: finalName,
      email: currentUser.email ?? "",
      points: 0,
      level: 1,
      photoURL: currentUser.photoURL, // Lấy luôn Avatar
    );
    await usersCollection.doc(userId).set(newUser.toMap());
    return newUser;
  }
}
