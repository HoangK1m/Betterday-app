import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  static final AuthService instance = AuthService._internal();
  AuthService._internal();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn(scopes: ['email']);
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;

  // --- 1. ĐĂNG KÝ EMAIL ---
  Future<String?> registerWithEmail(String email, String password) async {
    try {
      UserCredential cred = await _auth.createUserWithEmailAndPassword(email: email, password: password);

      if (cred.user != null) {
        String defaultName = email.split('@')[0];

        await _firestore.collection('users').doc(cred.user!.uid).set({
          'id': cred.user!.uid,
          'email': email,
          'name': defaultName,
          'role': 'user',
          'points': 0,
          'level': 1,
          'photoURL': null,
          'createdAt': FieldValue.serverTimestamp(),
        });

        await cred.user!.updateDisplayName(defaultName);
      }
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'weak-password') return 'Mật khẩu quá yếu.';
      if (e.code == 'email-already-in-use') return 'Email này đã được đăng ký.';
      return e.message;
    } catch (e) {
      return 'Lỗi không xác định.';
    }
  }

  // --- 2. ĐĂNG NHẬP EMAIL ---
  Future<String?> loginWithEmail(String email, String password) async {
    try {
      UserCredential cred = await _auth.signInWithEmailAndPassword(email: email, password: password);

      if (cred.user != null) {
        final doc = await _firestore.collection('users').doc(cred.user!.uid).get();
        // Nếu user chưa tồn tại trong Firestore, tạo mới
        if (!doc.exists) {
          String defaultName = email.split('@')[0];
          await _firestore.collection('users').doc(cred.user!.uid).set({
            'id': cred.user!.uid,
            'email': email,
            'name': defaultName,
            'role': 'user',
            'points': 0,
            'level': 1,
            'createdAt': FieldValue.serverTimestamp(),
          });
        }
      }
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message;
    } catch (e) {
      return 'Lỗi kết nối mạng.';
    }
  }

  // --- 3. LOGOUT ---
  Future<void> logout() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
  }

  // --- 4. ĐĂNG NHẬP GOOGLE ---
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

      if (user != null) {
        final userDocRef = _firestore.collection('users').doc(user.uid);
        final userDoc = await userDocRef.get();

        // Fallback: nếu user.email null, lấy từ GoogleSignInAccount
        String email = user.email ?? googleUser.email;
        String name = user.displayName ?? email.split('@')[0];

        if (!userDoc.exists) {
          // Tạo mới user trong Firestore
          await userDocRef.set({
            'id': user.uid,
            'email': email,
            'name': name,
            'photoURL': user.photoURL,
            'role': 'user',
            'points': 0,
            'level': 1,
            'createdAt': FieldValue.serverTimestamp(),
          });
        } else {
          // Merge thông tin Google (name, photoURL, email) mà không mất dữ liệu cũ
          await userDocRef.set({
            'email': email,
            'name': name,
            'photoURL': user.photoURL,
          }, SetOptions(merge: true));

          // Nếu chưa có role, điểm, level -> set mặc định
          final data = userDoc.data();
          if (data != null && !data.containsKey('role')) {
            await userDocRef.set({
              'role': 'user',
              'points': 0,
              'level': 1,
              'createdAt': FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
          }
        }
      }
      return user;
    } catch (e) {
      debugPrint("Lỗi Google: $e");
      return null;
    }
  }
}
