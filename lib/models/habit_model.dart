import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class Habit {
  final String id;
  final String userId;
  final String title;
  final String description;
  final String iconCode;
  final bool isSystemIcon;
  final int colorValue;
  
  // [THAY ĐỔI] Lưu danh sách các ngày đã hoàn thành
  final List<DateTime> completedDates; 
  
  final DateTime createdAt;
  final String group;
  final DateTime startDate;
  final int targetDays;      
  final List<int> frequency; 
  final String targetDetails; 
  final int repeatInterval;
  final bool isImportant; 
  final bool isUrgent;
  final int? reminderHour;
  final int? reminderMinute;

  Habit({
    required this.id,
    required this.userId,
    required this.title,
    this.description = '',
    this.iconCode = '😊',
    this.isSystemIcon = false,
    this.colorValue = 4280391411,
    
    // Khởi tạo list rỗng
    this.completedDates = const [], 
    
    required this.createdAt,
    this.group = 'Khác',
    required this.startDate,
    this.targetDays = 0,
    this.frequency = const [1, 2, 3, 4, 5, 6, 7],
    this.targetDetails = '', 
    this.repeatInterval = 1,
    this.isImportant = false,
    this.isUrgent = false,
    this.reminderHour,   // [MỚI]
    this.reminderMinute,
  });

  Color get color => Color(colorValue);

  // Helper: Kiểm tra ngày check-in (so sánh ngày/tháng/năm)
  bool isCompletedOnDate(DateTime date) {
    if (completedDates.isEmpty) return false;
    return completedDates.any((d) => 
      d.year == date.year && d.month == date.month && d.day == date.day
    );
  }

  // Helper: Tổng số lần hoàn thành
  int get totalCompleted => completedDates.length;

  // Helper lấy TimeOfDay để hiển thị lên UI
  TimeOfDay? get reminderTime {
    if (reminderHour != null && reminderMinute != null) {
      return TimeOfDay(hour: reminderHour!, minute: reminderMinute!);
    }
    return null;
  }

  factory Habit.fromMap(Map<String, dynamic> data, String documentId) {
    return Habit(
      id: documentId,
      userId: data['userId'] ?? '',
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      iconCode: data['iconCode'] ?? '😊',
      isSystemIcon: data['isSystemIcon'] ?? false,
      colorValue: data['colorValue'] ?? 4280391411,
      
      // Map dữ liệu từ Firebase
      completedDates: (data['completedDates'] as List<dynamic>?)
          ?.map((e) => (e as Timestamp).toDate())
          .toList() ?? [],
          
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      group: data['group'] ?? 'Khác',
      startDate: data['startDate'] != null 
          ? (data['startDate'] as Timestamp).toDate() 
          : DateTime.now(),
      targetDays: data['targetDays'] ?? 0,
      frequency: List<int>.from(data['frequency'] ?? [1, 2, 3, 4, 5, 6, 7]),
      targetDetails: data['targetDetails'] ?? '',
      repeatInterval: data['repeatInterval'] ?? 1,
      isImportant: data['isImportant'] ?? false,
      isUrgent: data['isUrgent'] ?? false,
      reminderHour: data['reminderHour'],
      reminderMinute: data['reminderMinute'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'title': title,
      'description': description,
      'iconCode': iconCode,
      'isSystemIcon': isSystemIcon,
      'colorValue': colorValue,
      
      // Lưu mảng ngày tháng
      'completedDates': completedDates.map((e) => Timestamp.fromDate(e)).toList(),
      
      'createdAt': Timestamp.fromDate(createdAt),
      'group': group,
      'startDate': Timestamp.fromDate(startDate),
      'targetDays': targetDays,
      'frequency': frequency,
      'targetDetails': targetDetails,
      'repeatInterval': repeatInterval,
      'isImportant': isImportant,
      'isUrgent': isUrgent,
      'reminderHour': reminderHour,
      'reminderMinute': reminderMinute,
    };
  }
}