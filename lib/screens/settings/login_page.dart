import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import 'email_login_screen.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  bool _isLoading = false;

  // --- HÀM XỬ LÝ ĐĂNG NHẬP GOOGLE ---
  void _handleGoogleLogin() async {
    setState(() => _isLoading = true);

    try {
      final user = await AuthService.instance.signInWithGoogle();
      
      if (user != null && mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Xin chào ${user.displayName}!")),
        );
      }
    } catch (e) {
      // Hiện thông báo lỗi (bao gồm cả thông báo bị chặn nếu trùng email mật khẩu)
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()), 
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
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
            
            // --- NÚT 1: ĐĂNG NHẬP EMAIL (Bo tròn, Chiều cao 55) ---
            SizedBox(
              width: double.infinity,
              height: 55, 
              child: ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const EmailLoginScreen()),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF5C6BC0), // Màu xanh tím
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30), // Bo tròn viên thuốc
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Icon(Icons.email, color: Colors.white),
                    SizedBox(width: 10),
                    Text(
                      "Đăng nhập bằng Email",
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 15),
            
            // --- NÚT 2: ĐĂNG NHẬP GOOGLE (Bo tròn, Chiều cao 55, Icon màu) ---
            SizedBox(
              width: double.infinity,
              height: 55,
              child: OutlinedButton(
                onPressed: _isLoading ? null : _handleGoogleLogin,
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                  elevation: 0,
                  side: const BorderSide(color: Colors.grey), // Viền xám
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30), // Bo tròn giống hệt nút trên
                  ),
                ),
                child: _isLoading 
                  ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // LOGO GOOGLE CHUẨN MÀU
                        // Bạn nhớ tải ảnh google_logo.png bỏ vào assets/images/ nhé
                        Image.asset(
                          'assets/images/google_logo.png',
                          height: 24, 
                          width: 24,
                          // Nếu chưa có ảnh asset thì dùng tạm dòng dưới này để test (cần mạng):
                          // image: const NetworkImage('https://upload.wikimedia.org/wikipedia/commons/thumb/c/c1/Google_%22G%22_logo.svg/1200px-Google_%22G%22_logo.svg.png'),
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          "Đăng nhập bằng Google",
                          style: TextStyle(
                            fontSize: 16, 
                            fontWeight: FontWeight.bold,
                            color: Colors.black54
                          ),
                        ),
                      ],
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}