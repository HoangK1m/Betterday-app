import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/user_manager.dart';
import 'forgot_password_screen.dart';

class EmailLoginScreen extends StatefulWidget {
  const EmailLoginScreen({super.key});

  @override
  State<EmailLoginScreen> createState() => _EmailLoginScreenState();
}

class _EmailLoginScreenState extends State<EmailLoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isPasswordStep = false;
  bool _obscurePassword = true;
  bool _isLoading = false;
  
  // Biến kiểm tra hiển thị nút xóa
  bool _showClearEmailIcon = false; 
  bool _showClearPassIcon = false; // Thêm biến cho password

  String? _emailError;
  String? _passwordError;

  @override
  void initState() {
    super.initState();
    // Lắng nghe thay đổi text để hiện/ẩn nút X
    _emailController.addListener(() {
      setState(() {
        _showClearEmailIcon = _emailController.text.isNotEmpty;
      });
    });
    // Lắng nghe cho password
    _passwordController.addListener(() {
      setState(() {
        _showClearPassIcon = _passwordController.text.isNotEmpty;
      });
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  bool _isValidEmail(String email) {
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    return emailRegex.hasMatch(email);
  }

  // --- BƯỚC 1: NHẬP EMAIL ---
  void _checkEmailAndNext() {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      setState(() => _emailError = "Vui lòng nhập địa chỉ email");
      return;
    } else if (!_isValidEmail(email)) {
      setState(() => _emailError = "Địa chỉ email không hợp lệ");
      return;
    }
    setState(() {
      _emailError = null;
      _isPasswordStep = true;
    });
  }

  // --- BƯỚC 2: XỬ LÝ AUTH ---
  Future<void> _handleAuthAction() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (password.isEmpty) {
      setState(() => _passwordError = "Vui lòng nhập mật khẩu");
      return;
    }
    if (password.length < 6) {
      setState(() => _passwordError = "Mật khẩu phải từ 6 ký tự trở lên");
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 1. Thử Đăng nhập
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      _onAuthSuccess(email); // Truyền email vào để Manager xử lý
    } on FirebaseAuthException catch (e) {
      // 2. Nếu chưa có User -> Đăng ký
      if (e.code == 'user-not-found' || e.code == 'invalid-credential') {
        try {
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
            email: email,
            password: password,
          );
          _onAuthSuccess(email);
        } on FirebaseAuthException catch (regError) {
           setState(() {
            _isLoading = false;
            _passwordError = regError.message;
          });
        }
      } else if (e.code == 'wrong-password') {
        setState(() {
          _isLoading = false;
          _passwordError = "Mật khẩu không chính xác";
        });
      } else {
        setState(() {
          _isLoading = false;
          _passwordError = e.message;
        });
      }
    }
  }

  void _onAuthSuccess(String email) {
    // Gọi Manager để lưu thông tin giả lập DB
    UserManager.instance.login(email);
    if (mounted) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () {
            if (_isPasswordStep) {
              setState(() {
                _isPasswordStep = false;
                _passwordError = null;
                _passwordController.clear();
              });
            } else {
              Navigator.pop(context);
            }
          },
        ),
      ),
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _isPasswordStep ? "Nhập mật khẩu" : "Đăng nhập / Đăng ký",
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),

            Text(
              _isPasswordStep
                  ? "Tiếp tục với ${_emailController.text}"
                  : "Vui lòng nhập email để tiếp tục",
              style: const TextStyle(color: Colors.grey, fontSize: 16),
            ),
            const SizedBox(height: 30),

            // Ô NHẬP LIỆU
            TextField(
              controller: _isPasswordStep ? _passwordController : _emailController,
              obscureText: _isPasswordStep ? _obscurePassword : false,
              keyboardType: _isPasswordStep ? TextInputType.text : TextInputType.emailAddress,
              enabled: !_isLoading,
              onChanged: (value) {
                if (_isPasswordStep && _passwordError != null) setState(() => _passwordError = null);
                if (!_isPasswordStep && _emailError != null) setState(() => _emailError = null);
              },
              decoration: InputDecoration(
                hintText: _isPasswordStep ? "Mật khẩu" : "Email",
                errorText: _isPasswordStep ? _passwordError : _emailError,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                filled: true,
                fillColor: Colors.grey.shade100,
                
                // --- PHẦN SỬA QUAN TRỌNG: ICON ---
                suffixIcon: _isPasswordStep
                    ? Row(
                        mainAxisSize: MainAxisSize.min, // Để icon không chiếm hết chỗ
                        children: [
                          // Nút Xóa (Chỉ hiện khi có chữ)
                          if (_showClearPassIcon)
                            IconButton(
                              icon: const Icon(Icons.cancel, color: Colors.grey),
                              onPressed: () => _passwordController.clear(),
                            ),
                          // Nút Mắt
                          IconButton(
                            icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility, color: Colors.grey),
                            onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                          ),
                        ],
                      )
                    : (_showClearEmailIcon 
                        ? IconButton(
                            icon: const Icon(Icons.cancel, color: Colors.grey),
                            onPressed: () => _emailController.clear(),
                          )
                        : null),
              ),
            ),

            const SizedBox(height: 30),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isLoading
                    ? null
                    : (_isPasswordStep ? _handleAuthAction : _checkEmailAndNext),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF5C6BC0),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  elevation: 0,
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20, width: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
                      )
                    : Text(
                        _isPasswordStep ? "Đăng nhập / Đăng ký" : "Tiếp tục",
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
              ),
            ),
            // ... (Phần Quên mật khẩu giữ nguyên)
             if (_isPasswordStep)
              Center(
                child: Padding(
                  padding: const EdgeInsets.only(top: 20.0),
                  child: TextButton(
                    onPressed: () async {
                      final result = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ForgotPasswordScreen(email: _emailController.text),
                        ),
                      );

                      if (result == true) {
                        setState(() {
                          _isPasswordStep = false;
                          _passwordError = null;
                          _passwordController.clear();
                        });
                      }
                    },
                    child: const Text(
                      "Quên Mật khẩu",
                      style: TextStyle(color: Colors.grey, fontSize: 16),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}