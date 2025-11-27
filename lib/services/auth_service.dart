import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/foundation.dart';

class AuthService {
  static final AuthService instance = AuthService._internal();
  AuthService._internal();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn(scopes: ['email']);

  User? get currentUser => _auth.currentUser;

  // --- 1. ĐĂNG KÝ EMAIL ---
  Future<String?> registerWithEmail(String email, String password) async {
    try {
      await _auth.createUserWithEmailAndPassword(email: email, password: password);
      // Bạn có thể gửi email xác thực âm thầm nếu muốn, nhưng không bắt buộc chặn
      // _auth.currentUser?.sendEmailVerification(); 
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'weak-password') return 'Mật khẩu quá yếu.';
      if (e.code == 'email-already-in-use') return 'Email này đã được đăng ký trước đó.';
      return e.message;
    } catch (e) {
      return 'Lỗi không xác định.';
    }
  }

  // --- 2. ĐĂNG NHẬP EMAIL ---
  Future<String?> loginWithEmail(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found' || e.code == 'wrong-password' || e.code == 'invalid-credential') {
        return 'Tài khoản không đúng hoặc sai mật khẩu.'; 
      }
      return e.message;
    } catch (e) {
      return 'Lỗi kết nối mạng.';
    }
  }

  Future<void> logout() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
  }

  // --- 3. ĐĂNG NHẬP GOOGLE (THUẦN TÚY) ---
  Future<User?> signInWithGoogle() async {
    try {
      // 1. Lấy thông tin Google
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null;

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // 2. Đăng nhập vào Firebase
      // Vì đã chọn "Create multiple accounts", dòng này LUÔN THÀNH CÔNG
      // Nó sẽ tự tạo user mới hoặc đăng nhập user cũ tương ứng với Google ID.
      final UserCredential userCredential = await _auth.signInWithCredential(credential);
      
      return userCredential.user;

    } catch (e) {
      debugPrint("Lỗi Google: $e");
      return null; // Hoặc throw lỗi nếu muốn hiện thông báo đỏ
    }
  }
}