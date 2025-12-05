class UserModel {
  final String id;
  final String name;
  final String email;
  int points;
  int level;
  List<String> unlockedThemes;
  List<String> unlockedIcons;
  String? photoURL;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.points = 0,
    this.level = 1,
    List<String>? unlockedThemes,
    List<String>? unlockedIcons,
    this.photoURL,
  })  : unlockedThemes = unlockedThemes ?? [],
        unlockedIcons = unlockedIcons ?? [];

  void addPoints(int value) {
    points += value;
    _updateLevel();
  }

  void _updateLevel() {
    // 100 điểm = 1 cấp
    level = (points ~/ 100) + 1;
    _checkUnlocks();
  }

  void _checkUnlocks() {
    if (level >= 5 && !unlockedThemes.contains('DarkGalaxy')) {
      unlockedThemes.add('DarkGalaxy');
    }
    if (level >= 10 && !unlockedIcons.contains('GoldenStar')) {
      unlockedIcons.add('GoldenStar');
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'points': points,
      'level': level,
      'unlockedThemes': unlockedThemes,
      'unlockedIcons': unlockedIcons,
      'photoURL': photoURL,
    };
  }

  // [FIX] Thêm '??' để không bao giờ bị lỗi Null Crash
  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'] ?? '',
      name: map['name'] ?? 'Người dùng',
      email: map['email'] ?? '',
      points: map['points'] ?? 0,
      level: map['level'] ?? 1,
      unlockedThemes: List<String>.from(map['unlockedThemes'] ?? []),
      unlockedIcons: List<String>.from(map['unlockedIcons'] ?? []),
      photoURL: map['photoURL'],
    );
  }
}