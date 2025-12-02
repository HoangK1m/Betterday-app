import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../models/task_model.dart';

class TaskService {
  static final TaskService instance = TaskService._internal();
  TaskService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// 👉 Lấy tất cả task, có thể lọc theo userId
  Future<List<TaskModel>> getAllTasksOnce({String? userId}) async {
    Query<Map<String, dynamic>> query = _firestore.collection('tasks');
    if (userId != null && userId.isNotEmpty) {
      query = query.where('userId', isEqualTo: userId);
    }
    final snapshot = await query.get();
    return snapshot.docs.map((doc) => TaskModel.fromFirestore(doc)).toList();
  }

  /// 👉 Getter public để lấy uid hiện tại
  String get currentUserId => FirebaseAuth.instance.currentUser?.uid ?? '';

  // 1. LẤY DANH SÁCH THEO QUADRANT
  Stream<List<TaskModel>> getTasksByQuadrant(String quadrant) {
    if (currentUserId.isEmpty) return Stream.value([]);
    return _firestore
        .collection('tasks')
        .where('userId', isEqualTo: currentUserId)
        .where('quadrant', isEqualTo: quadrant)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => TaskModel.fromFirestore(doc)).toList();
    });
  }

  // 2. THÊM TASK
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
      });
    } catch (e) {
      debugPrint("Lỗi thêm task: $e");
    }
  }

  // 3. CẬP NHẬT TASK
  Future<void> updateTask({
    required String taskId,
    required String title,
    required int priority,
    DateTime? dueDate,
    required bool hasTime,
    required String reminder,
    required String repeat,
  }) async {
    try {
      await _firestore.collection('tasks').doc(taskId).update({
        'title': title,
        'priority': priority,
        'dueDate': dueDate != null ? Timestamp.fromDate(dueDate) : null,
        'hasTime': hasTime,
        'reminder': reminder,
        'repeat': repeat,
      });
    } catch (e) {
      debugPrint("Lỗi update task: $e");
    }
  }

  // 4. CHECK / UNCHECK
  Future<void> toggleComplete(TaskModel task) async {
    if (!task.isCompleted &&
        task.repeat != "Không có" &&
        task.repeat != "Không" &&
        task.dueDate != null) {
      DateTime nextDate = task.dueDate!;
      if (task.repeat == "Hàng ngày") {
        nextDate = nextDate.add(const Duration(days: 1));
      } else if (task.repeat == "Hàng tuần") {
        nextDate = nextDate.add(const Duration(days: 7));
      } else if (task.repeat == "Hàng tháng") {
        nextDate = DateTime(nextDate.year, nextDate.month + 1, nextDate.day,
            nextDate.hour, nextDate.minute);
      } else if (task.repeat == "Hàng năm") {
        nextDate = DateTime(nextDate.year + 1, nextDate.month, nextDate.day,
            nextDate.hour, nextDate.minute);
      }
      await _firestore.collection('tasks').doc(task.id).update({
        'dueDate': Timestamp.fromDate(nextDate),
      });
    } else {
      await _firestore.collection('tasks').doc(task.id).update({
        'isCompleted': !task.isCompleted,
      });
    }
  }

  // 5. XÓA 1 TASK
  Future<void> deleteTask(String taskId) async {
    await _firestore.collection('tasks').doc(taskId).delete();
  }

  // 6. XÓA NHIỀU TASK
  Future<void> deleteMultipleTasks(List<String> taskIds) async {
    final batch = _firestore.batch();
    for (String id in taskIds) {
      batch.delete(_firestore.collection('tasks').doc(id));
    }
    await batch.commit();
  }

  // 7. ĐÁNH DẤU TẤT CẢ LÀ HOÀN THÀNH
  Future<void> markAllCompleted(String quadrant) async {
    final batch = _firestore.batch();
    final snapshot = await _firestore
        .collection('tasks')
        .where('userId', isEqualTo: currentUserId)
        .where('quadrant', isEqualTo: quadrant)
        .where('isCompleted', isEqualTo: false)
        .get();
    for (var doc in snapshot.docs) {
      batch.update(doc.reference, {'isCompleted': true});
    }
    await batch.commit();
  }

  // 8. XÓA TẤT CẢ TRONG MỤC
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
