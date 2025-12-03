import 'package:cloud_firestore/cloud_firestore.dart';

class TaskModel {
  String id;
  String userId;
  String title;
  String quadrant;
  int priority;
  DateTime? dueDate;
  bool hasTime;
  String reminder;
  String repeat;
  bool isCompleted;
  DateTime createdAt;
  DateTime? completedAt; 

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
    this.completedAt, 
  });

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  factory TaskModel.fromMap(Map<String, dynamic> data, String documentId) {
    return TaskModel(
      id: documentId,
      userId: data['userId'] ?? '',
      title: data['title'] ?? '',
      quadrant: data['quadrant'] ?? 'IV',
      priority: data['priority'] ?? 0,
      dueDate: _parseDate(data['dueDate']),
      hasTime: data['hasTime'] ?? false,
      reminder: data['reminder'] ?? 'Không',
      repeat: data['repeat'] ?? 'Không',
      isCompleted: data['isCompleted'] ?? false,
      createdAt: _parseDate(data['createdAt']) ?? DateTime.now(),
      completedAt: _parseDate(data['completedAt']),
    );
  }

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
      'completedAt': completedAt != null ? Timestamp.fromDate(completedAt!) : null,
    };
  }
}