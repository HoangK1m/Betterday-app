import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/task_model.dart';
import 'user_service.dart';

class TaskService {
  static final TaskService instance = TaskService._internal();
  TaskService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String get currentUserId => FirebaseAuth.instance.currentUser?.uid ?? '';

  Future<List<TaskModel>> getAllTasksOnce({String? userId}) async {
    try {
      Query<Map<String, dynamic>> query = _firestore.collection('tasks');
      String uid = userId ?? currentUserId;
      if (uid.isNotEmpty) query = query.where('userId', isEqualTo: uid);
      else return [];
      
      final snapshot = await query.get();
      List<TaskModel> safeList = [];
      for (var doc in snapshot.docs) {
        try {
          safeList.add(TaskModel.fromMap(doc.data(), doc.id));
        } catch (e) {
          debugPrint("⚠️ Bỏ qua task lỗi ID ${doc.id}: $e");
        }
      }
      return safeList;
    } catch (e) {
      debugPrint("❌ Lỗi getAllTasksOnce: $e");
      return [];
    }
  }

  Stream<List<TaskModel>> getTasksByQuadrant(String quadrant) {
    if (currentUserId.isEmpty) return Stream.value([]);
    return _firestore
        .collection('tasks')
        .where('userId', isEqualTo: currentUserId)
        .where('quadrant', isEqualTo: quadrant)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => TaskModel.fromMap(doc.data(), doc.id)).toList());
  }
  Stream<List<TaskModel>> getTasksStream() {
    if (currentUserId.isEmpty) return Stream.value([]);
    return _firestore
        .collection('tasks')
        .where('userId', isEqualTo: currentUserId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => TaskModel.fromMap(doc.data(), doc.id)).toList());
  }

  Future<void> addTask({
    required String title,
    required String quadrant,
    required int priority,
    DateTime? dueDate,
    bool hasTime = false,
    String reminder = 'Không',
    String repeat = 'Không',
  }) async {
    if (currentUserId.isEmpty) return;
    try {
      await _firestore.collection('tasks').add({
        'userId': currentUserId,
        'title': title,
        'quadrant': quadrant,
        'priority': priority,
        'dueDate': dueDate != null ? Timestamp.fromDate(dueDate) : null,
        'hasTime': hasTime,
        'reminder': reminder,
        'repeat': repeat,
        'isCompleted': false,
        'createdAt': FieldValue.serverTimestamp(),
        'completedAt': null, 
      });
    } catch (e) {
      debugPrint("Lỗi thêm task: $e");
    }
  }

  Future<void> updateTask({
    required String taskId,
    required String title,
    required int priority,
    DateTime? dueDate,
    required bool hasTime,
    required String reminder,
    required String repeat,
    String? quadrant,
  }) async {
    try {
      // Gom tất cả dữ liệu cần update vào 1 Map
      final Map<String, dynamic> data = {
        'title': title,
        'priority': priority,
        'dueDate': dueDate != null ? Timestamp.fromDate(dueDate) : null,
        'hasTime': hasTime,
        'reminder': reminder,
        'repeat': repeat,
      };

      // Nếu có quadrant mới (do đổi màu cờ), thêm vào Map
      if (quadrant != null) {
        data['quadrant'] = quadrant;
      }

      // Gọi update 1 lần duy nhất
      await _firestore.collection('tasks').doc(taskId).update(data);
    } catch (e) {
      debugPrint("Lỗi update task: $e");
    }
  }

  // [ĐÃ SỬA] Logic chống spam điểm
  Future<void> toggleComplete(TaskModel task) async {
    // 1. Task Lặp lại -> Dời ngày (Vẫn cộng 1 điểm khuyến khích hoàn thành chu kỳ)
    if (!task.isCompleted && task.repeat != "Không có" && task.repeat != "Không" && task.dueDate != null) {
      DateTime nextDate = task.dueDate!;
      if (task.repeat == "Hàng ngày") nextDate = nextDate.add(const Duration(days: 1));
      else if (task.repeat == "Hàng tuần") nextDate = nextDate.add(const Duration(days: 7));
      else if (task.repeat == "Hàng tháng") nextDate = DateTime(nextDate.year, nextDate.month + 1, nextDate.day, nextDate.hour, nextDate.minute);
      else if (task.repeat == "Hàng năm") nextDate = DateTime(nextDate.year + 1, nextDate.month, nextDate.day, nextDate.hour, nextDate.minute);
      
      await _firestore.collection('tasks').doc(task.id).update({
        'dueDate': Timestamp.fromDate(nextDate),
      });
      // Cộng điểm
      await UserService().updatePoints(currentUserId, 1);

    } else {
      // 2. Task thường
      bool isNowCompleted = !task.isCompleted;
      
      await _firestore.collection('tasks').doc(task.id).update({
        'isCompleted': isNowCompleted,
        'completedAt': isNowCompleted ? FieldValue.serverTimestamp() : null,
      });

      if (isNowCompleted) {
        // Nếu hoàn thành -> CỘNG 1 điểm
        await UserService().updatePoints(currentUserId, 1);
      } else {
        // [FIX SPAM] Nếu bỏ hoàn thành -> TRỪ 1 điểm
        // Sử dụng updatePoints với giá trị âm (-1)
        await UserService().updatePoints(currentUserId, -1);
      }
    }
  }

  Future<void> markAllCompleted(String quadrant) async {
    final batch = _firestore.batch();
    final snapshot = await _firestore
        .collection('tasks')
        .where('userId', isEqualTo: currentUserId)
        .where('quadrant', isEqualTo: quadrant)
        .where('isCompleted', isEqualTo: false)
        .get();
    
    int completedCount = 0;
    for (var doc in snapshot.docs) {
      batch.update(doc.reference, {
        'isCompleted': true,
        'completedAt': FieldValue.serverTimestamp(),
      });
      completedCount++;
    }
    
    await batch.commit();
    if (completedCount > 0) {
      await UserService().updatePoints(currentUserId, completedCount);
    }
  }

  Future<void> deleteTask(String taskId) async {
    await _firestore.collection('tasks').doc(taskId).delete();
  }

  Future<void> deleteMultipleTasks(List<String> taskIds) async {
    final batch = _firestore.batch();
    for (String id in taskIds) {
      batch.delete(_firestore.collection('tasks').doc(id));
    }
    await batch.commit();
  }

  Future<void> deleteAllInQuadrant(String quadrant) async {
    final batch = _firestore.batch();
    final snapshot = await _firestore
        .collection('tasks')
        .where('userId', isEqualTo: currentUserId)
        .where('quadrant', isEqualTo: quadrant)
        .get();
    for (var doc in snapshot.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }
}