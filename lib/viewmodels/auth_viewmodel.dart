import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class AuthViewModel extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  User? _user;

  User? get user => _user;

  // Проверка: авторизован ли пользователь
  bool get isAuthenticated => _user != null;

  AuthViewModel() {
    // Слушатель состояния авторизации
    _auth.authStateChanges().listen((User? u) {
      _user = u;
      debugPrint("Статус авторизации изменился: ${u?.email ?? 'Вышел'}");
      notifyListeners();
    });
  }

  // Регистрация нового пользователя
  Future<void> signUp(String email, String password) async {
    try {
      await _auth.createUserWithEmailAndPassword(
          email: email,
          password: password
      );
      debugPrint("✅ Пользователь успешно создан");
    } on FirebaseAuthException catch (e) {
      debugPrint("❌ Ошибка регистрации Firebase: ${e.code}");
      // Пробрасываем ошибку дальше для обработки в UI
      throw _handleAuthError(e);
    } catch (e) {
      throw "Произошла непредвиденная ошибка";
    }
  }

  // Вход в существующий аккаунт
  Future<void> signIn(String email, String password) async {
    try {
      await _auth.signInWithEmailAndPassword(
          email: email,
          password: password
      );
      debugPrint("✅ Вход выполнен успешно");
    } on FirebaseAuthException catch (e) {
      debugPrint("❌ Ошибка входа Firebase: ${e.code}");
      throw _handleAuthError(e);
    } catch (e) {
      throw "Не удалось войти в систему";
    }
  }

  // Выход из системы
  Future<void> signOut() async {
    try {
      await _auth.signOut();
      debugPrint("✅ Выход выполнен");
    } catch (e) {
      debugPrint("❌ Ошибка при выходе: $e");
    }
  }

  // Перевод системных ошибок на понятный язык (для критерия UX)
  String _handleAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return "Пользователь с таким email не найден.";
      case 'wrong-password':
        return "Неверный пароль.";
      case 'email-already-in-use':
        return "Этот email уже зарегистрирован.";
      case 'invalid-email':
        return "Некорректный формат email.";
      case 'weak-password':
        return "Слишком слабый пароль.";
      case 'operation-not-allowed':
        return "Вход по Email не включен в консоли Firebase.";
      default:
        return e.message ?? "Ошибка авторизации.";
    }
  }
}