import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/foundation.dart';

class AuthService {
  static final AuthService instance = AuthService._internal();
  AuthService._internal();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn(scopes: ['email']);

  User? get currentUser => _auth.currentUser;

  // --- CÁC HÀM EMAIL GIỮ NGUYÊN ---
  Future<String?> registerWithEmail(String email, String password) async {
    try {
      await _auth.createUserWithEmailAndPassword(email: email, password: password);
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'weak-password') return 'Mật khẩu quá yếu.';
      if (e.code == 'email-already-in-use') return 'Email này đã được đăng ký trước đó.';
      return e.message;
    } catch (e) {
      return 'Lỗi không xác định.';
    }
  }

  Future<String?> loginWithEmail(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found' || e.code == 'wrong-password' || e.code == 'invalid-credential') {
        return 'LOGIN_FAILED'; 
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

  // --- HÀM ĐĂNG NHẬP GOOGLE (ĐÃ ĐƠN GIẢN HÓA) ---
  Future<User?> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null;

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Đăng nhập thẳng (Firebase tự xử lý việc link account)
      final UserCredential userCredential = await _auth.signInWithCredential(credential);
      
      // --- ĐÃ XÓA ĐOẠN KIỂM TRA MẬT KHẨU TẠI ĐÂY ---
      // Không cần chặn gì cả, cứ cho user vào.
      
      return userCredential.user;

    } on FirebaseAuthException catch (e) {
      // Chỉ bắt lỗi nếu Firebase thực sự chặn (do settings console)
      if (e.code == 'account-exists-with-different-credential' || e.code == 'credential-already-in-use') {
         throw "Email này đã được đăng ký bằng cách khác. Vui lòng kiểm tra lại.";
      }
      throw "Lỗi Firebase: ${e.message}";
    } catch (e) {
      if (e is String) rethrow;
      debugPrint("Lỗi Google: $e");
      throw "Đã xảy ra lỗi khi đăng nhập Google.";
    }
  }
}