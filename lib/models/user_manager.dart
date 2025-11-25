import 'package:flutter/material.dart';

class UserManager {
  static final UserManager instance = UserManager._internal();
  UserManager._internal();

  // Dữ liệu User
  String? _userName;
  String? _email;
  
  // Thêm biến xác định loại đăng nhập và trạng thái email
  String _authProvider = 'email'; // 'email' hoặc 'google'
  bool _isEmailVerified = false; 

  // Getter
  String get userName => _userName ?? "";
  String get email => _email ?? "";
  bool get isEmailVerified => _isEmailVerified;
  bool get isGoogleLogin => _authProvider == 'google';

  // Hàm Login giả lập
  void login(String inputEmail, {String provider = 'email'}) {
    _email = inputEmail;
    _authProvider = provider;
    
    // GIẢ LẬP DỮ LIỆU
    if (inputEmail == "17vovanloi@gmail.com") {
      _userName = "Võ Lợi";
      _isEmailVerified = true; // Tài khoản cũ đã xác thực
      if (provider == 'email') _authProvider = 'google'; // Giả sử user này link google
    } else {
      _userName = ""; // User mới
      _isEmailVerified = false; // Mới tạo chưa xác thực
    }
  }

  // Hàm gửi lại email xác thực
  void sendEmailVerification() {
    // TODO: Gọi Firebase sendEmailVerification()
    print("Đã gửi email xác thực đến $_email");
  }

  // Hàm giả lập việc xác thực thành công (để test UI)
  void verifyEmailManually() {
    _isEmailVerified = true;
  }

  // Hàm Logout
  void logout() {
    _userName = null;
    _email = null;
    _isEmailVerified = false;
    _authProvider = 'email';
  }

  // Hàm cập nhật Profile
  void updateProfile({String? name, String? newEmail}) {
    if (name != null) _userName = name;
    if (newEmail != null) {
      _email = newEmail;
      _isEmailVerified = false; // Đổi email xong phải xác thực lại
    }
  }

  // Hàm giả lập đổi Avatar (Lưu URL hoặc Icon code)
  void updateAvatar(String newAvatarData) {
    // TODO: Lưu xuống DB
    print("Đã đổi avatar: $newAvatarData");
  }

  // Hàm xóa tài khoản
  void deleteAccount() {
    // TODO: Gọi API xóa User
    logout();
  }
}