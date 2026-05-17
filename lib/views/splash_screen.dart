import 'package:flutter/material.dart';
import 'dart:async';
import 'login_screen.dart'; // Импортируй свой экран логина

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    // Таймер на 3 секунды
    Timer(const Duration(seconds: 3), () {
      // Плавный переход к логину
      Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          pageBuilder: (context, anim1, anim2) => const LoginScreen(),
          transitionsBuilder: (context, anim1, anim2, child) =>
              FadeTransition(opacity: anim1, child: child),
          transitionDuration: const Duration(milliseconds: 800),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black, // Тот самый черный фон
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Твой новый логотип (используй правую часть картинки)
            Image.asset(
              'assets/images/splash_bg.png',
              width: MediaQuery.of(context).size.width * 0.7,
            ),
            const SizedBox(height: 30),
            // Анимация загрузки снизу (как в дорогих приложениях)
            const CircularProgressIndicator(
              color: Colors.deepPurple,
              strokeWidth: 2,
            ),
          ],
        ),
      ),
    );
  }
}