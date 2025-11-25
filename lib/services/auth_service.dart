import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  static final AuthService instance = AuthService._internal();
  AuthService._internal();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  // Khởi tạo GoogleSignIn với scope email để tránh lỗi constructor
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: [
      'email',
    ],
  );

  User? get currentUser => _auth.currentUser;

  // --- CÁC HÀM EMAIL CŨ (GIỮ NGUYÊN) ---
  Future<String?> registerWithEmail(String email, String password) async {
    try {
      await _auth.createUserWithEmailAndPassword(email: email, password: password);
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'weak-password') return 'Mật khẩu quá yếu.';
      if (e.code == 'email-already-in-use') return 'Email này đã được đăng ký trước đó.';
      return e.message;
    } catch (e) {
      return 'Đã xảy ra lỗi không xác định.';
    }
  }

  Future<String?> loginWithEmail(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') return 'Không tìm thấy tài khoản.';
      if (e.code == 'wrong-password') return 'Sai mật khẩu.';
      if (e.code == 'invalid-credential') return 'Email hoặc mật khẩu không đúng.';
      return e.message;
    } catch (e) {
      return 'Lỗi kết nối mạng.';
    }
  }

  // Sửa hàm logout để đăng xuất cả Google
  Future<void> logout() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
  }

  // --- HÀM ĐĂNG NHẬP GOOGLE ---
  Future<User?> signInWithGoogle() async {
    try {
      // 1. Mở cửa sổ chọn tài khoản Google
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();

      if (googleUser == null) {
        return null; // Người dùng hủy chọn
      }

      // 2. Lấy Token xác thực
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

      // 3. Tạo credential để gửi lên Firebase
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // 4. Đăng nhập vào Firebase
      final UserCredential userCredential = 
          await _auth.signInWithCredential(credential);

      return userCredential.user;
    } catch (e) {
      print("Lỗi Google Sign In: $e");
      return null;
    }
  }
}