import 'package:cloud_firestore/cloud_firestore.dart';

class TaskModel {
  String id;
  String userId;
  String title;
  String quadrant;
  int priority;
  DateTime? dueDate;
  bool hasTime; // Có set giờ cụ thể không?
  String reminder; // "Đúng giờ", "Trước 10p"...
  String repeat;   // "Hàng ngày", "Hàng tuần"...
  bool isCompleted;
  DateTime createdAt;

  TaskModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.quadrant,
    this.priority = 0,
    this.dueDate,
    this.hasTime = false,
    this.reminder = 'Không',
    this.repeat = 'Không',
    this.isCompleted = false,
    required this.createdAt,
  });

  /// 👉 Dùng khi lấy dữ liệu từ Firestore qua `doc.data()`
  factory TaskModel.fromMap(Map<String, dynamic> data, String documentId) {
    return TaskModel(
      id: documentId,
      userId: data['userId'] ?? '',
      title: data['title'] ?? '',
      quadrant: data['quadrant'] ?? 'IV',
      priority: data['priority'] ?? 0,
      dueDate: data['dueDate'] != null ? (data['dueDate'] as Timestamp).toDate() : null,
      hasTime: data['hasTime'] ?? false,
      reminder: data['reminder'] ?? 'Không',
      repeat: data['repeat'] ?? 'Không',
      isCompleted: data['isCompleted'] ?? false,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }

  /// 👉 Dùng khi lấy trực tiếp DocumentSnapshot từ Firestore
  factory TaskModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return TaskModel.fromMap(data, doc.id);
  }

  /// 👉 Dùng khi lưu ngược lại lên Firestore
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'title': title,
      'quadrant': quadrant,
      'priority': priority,
      'dueDate': dueDate != null ? Timestamp.fromDate(dueDate!) : null,
      'hasTime': hasTime,
      'reminder': reminder,
      'repeat': repeat,
      'isCompleted': isCompleted,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
