import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart'; // [MỚI] Import Firestore

class AuthService {
  static final AuthService instance = AuthService._internal();
  AuthService._internal();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn(scopes: ['email']);
  final FirebaseFirestore _firestore = FirebaseFirestore.instance; // [MỚI]

  User? get currentUser => _auth.currentUser;

  // --- 1. ĐĂNG KÝ EMAIL ---
  Future<String?> registerWithEmail(String email, String password) async {
    try {
      // 1. Tạo tài khoản Auth
      UserCredential cred = await _auth.createUserWithEmailAndPassword(email: email, password: password);
      
      // 2. [QUAN TRỌNG] Lưu thông tin user vào Firestore để Admin thấy
      if (cred.user != null) {
        await _firestore.collection('users').doc(cred.user!.uid).set({
          'email': email,
          'role': 'user', // Mặc định là user thường
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'weak-password') return 'Mật khẩu quá yếu.';
      if (e.code == 'email-already-in-use') return 'Email này đã được đăng ký trước đó.';
      return e.message;
    } catch (e) {
      return 'Lỗi không xác định.';
    }
  }

  // --- 2. ĐĂNG NHẬP EMAIL (Giữ nguyên) ---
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

  // --- 3. ĐĂNG NHẬP GOOGLE ---
  Future<User?> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null;

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final UserCredential userCredential = await _auth.signInWithCredential(credential);
      final User? user = userCredential.user;

      // [QUAN TRỌNG] Kiểm tra xem user này đã có trong Firestore chưa
      if (user != null) {
        final userDoc = await _firestore.collection('users').doc(user.uid).get();
        
        // Nếu chưa có (đăng nhập lần đầu) -> Tạo mới
        if (!userDoc.exists) {
          await _firestore.collection('users').doc(user.uid).set({
            'email': user.email,
            'role': 'user',
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      }
      
      return user;

    } catch (e) {
      debugPrint("Lỗi Google: $e");
      return null;
    }
  }
}