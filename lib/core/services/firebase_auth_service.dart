import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class FirebaseAuthService extends ChangeNotifier {
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;

  User? get currentUser => _firebaseAuth.currentUser;

  bool get isLoggedIn => currentUser != null;

  // 이메일 및 비밀번호로 로그인
  Future<void> signInWithEmail(String email, String password) async {
    try {
      await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      notifyListeners(); // 상태 변경 알림
    } catch (e) {
      rethrow;
    }
  }

  // 이메일 및 비밀번호로 회원가입
  Future<void> registerWithEmail(String email, String password) async {
    try {
      await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      notifyListeners(); // 상태 변경 알림
    } catch (e) {
      rethrow;
    }
  }

  // 로그아웃
  Future<void> signOut() async {
    try {
      await _firebaseAuth.signOut();
      notifyListeners(); // 상태 변경 알림
    } catch (e) {
      rethrow;
    }
  }

  // 익명 로그인
  Future<void> signInAnonymously() async {
    try {
      await _firebaseAuth.signInAnonymously();
      notifyListeners(); // 상태 변경 알림
    } catch (e) {
      rethrow;
    }
  }

  // Firebase 인증 상태 변화 감지
  void monitorAuthStateChanges() {
    _firebaseAuth.authStateChanges().listen((User? user) {
      notifyListeners(); // 상태 변화 시 알림
    });
  }
}
