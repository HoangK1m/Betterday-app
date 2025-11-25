import 'package:flutter/material.dart';

class Habit {
  final String id;
  final String title;
  final String iconCode; // Lưu emoji hoặc mã icon
  final bool isSystemIcon; // Để phân biệt icon của Flutter hay Emoji
  final Color color;
  final int completedDays;
  final bool isCompletedToday;

  Habit({
    required this.id,
    required this.title,
    this.iconCode = '😊',
    this.isSystemIcon = false,
    this.color = Colors.blue,
    this.completedDays = 0,
    this.isCompletedToday = false,
  });

  // Sau này bạn sẽ thêm hàm toMap() và fromMap() ở đây để lưu vào Database
}