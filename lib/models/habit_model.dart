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
  final int completedDays;
  final DateTime? lastCheckInDate;
  final DateTime createdAt;
  
  // --- THÊM TRƯỜNG NÀY ---
  final String group; // Ví dụ: 'Sáng', 'Trưa', 'Chiều', 'Tối', 'Khác'
  
  final bool isImportant; 
  final bool isUrgent;

  Habit({
    required this.id,
    required this.userId,
    required this.title,
    this.description = '',
    this.iconCode = '😊',
    this.isSystemIcon = false,
    this.colorValue = 4280391411,
    this.completedDays = 0,
    this.lastCheckInDate,
    required this.createdAt,
    this.group = 'Khác', // Mặc định là Khác
    this.isImportant = false,
    this.isUrgent = false,
  });

  Color get color => Color(colorValue);

  bool get isCompletedToday {
    if (lastCheckInDate == null) return false;
    final now = DateTime.now();
    return lastCheckInDate!.year == now.year &&
           lastCheckInDate!.month == now.month &&
           lastCheckInDate!.day == now.day;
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
      completedDays: data['completedDays'] ?? 0,
      lastCheckInDate: data['lastCheckInDate'] != null 
          ? (data['lastCheckInDate'] as Timestamp).toDate() 
          : null,
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      
      // --- LẤY DỮ LIỆU GROUP ---
      group: data['group'] ?? 'Khác',
      
      isImportant: data['isImportant'] ?? false,
      isUrgent: data['isUrgent'] ?? false,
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
      'completedDays': completedDays,
      'lastCheckInDate': lastCheckInDate != null 
          ? Timestamp.fromDate(lastCheckInDate!) 
          : null,
      'createdAt': Timestamp.fromDate(createdAt),
      
      // --- LƯU DỮ LIỆU GROUP ---
      'group': group,
      
      'isImportant': isImportant,
      'isUrgent': isUrgent,
    };
  }
}