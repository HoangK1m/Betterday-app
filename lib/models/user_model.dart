class UserModel {
  final String id;
  final String name;
  final String email;
  int points;
  int level;
  List<String> unlockedThemes;
  List<String> unlockedIcons;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.points = 0,
    this.level = 1,
    List<String>? unlockedThemes,
    List<String>? unlockedIcons,
  })  : unlockedThemes = unlockedThemes ?? [],
        unlockedIcons = unlockedIcons ?? [];

  /// Cộng điểm khi hoàn thành nhiệm vụ
  void addPoints(int value) {
    points += value;
    _updateLevel();
  }

  /// Tính cấp độ dựa trên điểm
  void _updateLevel() {
    level = (points ~/ 100) + 1;
    _checkUnlocks();
  }

  /// Mở khóa giao diện/icon theo cấp độ
  void _checkUnlocks() {
    if (level >= 5 && !unlockedThemes.contains('DarkGalaxy')) {
      unlockedThemes.add('DarkGalaxy');
    }
    if (level >= 10 && !unlockedIcons.contains('GoldenStar')) {
      unlockedIcons.add('GoldenStar');
    }
  }

  /// Chuyển thành Map để lưu Firebase hoặc local
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'points': points,
      'level': level,
      'unlockedThemes': unlockedThemes,
      'unlockedIcons': unlockedIcons,
    };
  }

  /// Tạo từ Map (Firebase hoặc local)
  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'],
      name: map['name'],
      email: map['email'],
      points: map['points'] ?? 0,
      level: map['level'] ?? 1,
      unlockedThemes: List<String>.from(map['unlockedThemes'] ?? []),
      unlockedIcons: List<String>.from(map['unlockedIcons'] ?? []),
    );
  }
}
