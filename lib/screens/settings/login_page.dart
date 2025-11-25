import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import 'email_login_screen.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  bool _isLoading = false; // Biến trạng thái loading

  // Hàm xử lý đăng nhập Google
  void _handleGoogleLogin() async {
    setState(() => _isLoading = true); // Hiện loading

    // Gọi hàm đăng nhập
    final user = await AuthService.instance.signInWithGoogle();

    // Tắt loading
    if (mounted) setState(() => _isLoading = false);

    if (user != null) {
      // Thành công -> Đóng trang Login
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Xin chào ${user.displayName}!")),
        );
      }
    } else {
      // Thất bại hoặc hủy (Không làm gì cả hoặc hiện thông báo)
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Đăng nhập / Đăng ký", style: TextStyle(color: Colors.black)),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      backgroundColor: Colors.white,
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.lock_person_outlined, size: 100, color: Colors.blue.shade200),
            const SizedBox(height: 20),
            const Text(
              "Tạo lời nhắc và lặp lại cho các nhiệm vụ.",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, fontSize: 16),
            ),
            const SizedBox(height: 40),

            // Nút Email
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const EmailLoginScreen()),
                );
              },
              icon: const Icon(Icons.email, color: Colors.white),
              label: const Text("Đăng nhập bằng Email"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue.shade300,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 50),
              ),
            ),
            const SizedBox(height: 15),

            // Nút Google
            OutlinedButton.icon(
              onPressed: _isLoading ? null : _handleGoogleLogin, // Khóa nút khi đang load
              icon: _isLoading 
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.g_mobiledata, size: 30, color: Colors.red),
              label: Text(_isLoading ? "Đang kết nối..." : "Đăng nhập bằng Google"),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 15),
              ),
            ),
          ],
        ),
      ),
    );
  }
}