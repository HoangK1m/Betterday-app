import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ForgotPasswordScreen extends StatefulWidget {
  final String email;

  const ForgotPasswordScreen({super.key, required this.email});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  late TextEditingController emailController;
  bool _isLoading = false; 
  bool _showClearButton = false; // Biến để hiện nút X

  @override
  void initState() {
    super.initState();
    emailController = TextEditingController(text: widget.email);
    
    // Kiểm tra xem có chữ chưa để hiện nút X ngay lúc đầu
    _showClearButton = emailController.text.isNotEmpty;

    // Lắng nghe thay đổi để bật/tắt nút X
    emailController.addListener(() {
      setState(() {
        _showClearButton = emailController.text.isNotEmpty;
      });
    });
  }

  @override
  void dispose() {
    emailController.dispose();
    super.dispose();
  }

  // HÀM GỬI EMAIL KHÔI PHỤC
  Future<void> _sendResetEmail() async {
    final email = emailController.text.trim();
    
    // Kiểm tra rỗng
    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Vui lòng nhập email"), backgroundColor: Colors.red),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Gửi yêu cầu lên Firebase
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      
      // Thành công
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: RichText(
              text: TextSpan(
                style: const TextStyle(color: Colors.white, fontSize: 14),
                children: [
                  const TextSpan(text: "Đã gửi email khôi phục!\n"),
                  const TextSpan(text: "Vui lòng kiểm tra cả mục "),
                  TextSpan(
                    text: "Thư rác (Spam)",
                    style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.yellow),
                  ),
                  const TextSpan(text: " nếu không thấy."),
                ],
              ),
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } on FirebaseAuthException catch (e) {
      // Bắt lỗi cụ thể
      if (mounted) {
        String errorMessage = "Đã xảy ra lỗi: ${e.message}";

        // Xử lý các mã lỗi phổ biến của Firebase
        if (e.code == 'user-not-found') {
          errorMessage = "Email này chưa được đăng ký trong hệ thống.";
        } else if (e.code == 'invalid-email') {
          errorMessage = "Định dạng email không hợp lệ.";
        }

        ScaffoldMessenger.of(context).showSnackBar(
           SnackBar(content: Text(errorMessage), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
           const SnackBar(content: Text("Lỗi kết nối mạng."), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () {
            Navigator.pop(context, true); 
          },
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 20),
            const Text(
              "Reset Password",
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              "Nhập email liên kết với tài khoản của bạn, chúng tôi sẽ gửi link đặt lại mật khẩu.",
              style: TextStyle(color: Colors.grey, fontSize: 16),
            ),
            const SizedBox(height: 30),

            TextField(
              controller: emailController,
              enabled: !_isLoading, // Khóa khi đang gửi
              decoration: InputDecoration(
                labelText: "Email",
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300), 
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF2196F3), width: 2),
                ),
                filled: true,
                fillColor: Colors.grey.shade100,
                
                // --- THÊM NÚT X (CLEAR) ---
                suffixIcon: _showClearButton
                    ? IconButton(
                        icon: const Icon(Icons.cancel, color: Colors.grey),
                        onPressed: () {
                          emailController.clear();
                        },
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 30),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _sendResetEmail,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2196F3),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: _isLoading
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white))
                  : const Text(
                      "Reset Password",
                      style: TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.bold),
                    ),
              ),
            ),
            const SizedBox(height: 20),
            
            Center(
              child: TextButton(
                onPressed: () {
                   Navigator.pop(context, true);
                },
                child: const Text(
                  "Quay lại trang đăng nhập",
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}