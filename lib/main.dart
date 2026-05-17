import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'dart:async'; // Добавили для таймера заставки
import 'viewmodels/map_viewmodel.dart';
import 'viewmodels/auth_viewmodel.dart';
import 'views/map_screen.dart';
import 'views/login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp();
    debugPrint("✅ Firebase успешно подключен!");
  } catch (e) {
    debugPrint("❌ Ошибка при подключении Firebase: $e");
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthViewModel()),
        ChangeNotifierProvider(create: (_) => MapViewModel()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Geo Circles',
      theme: ThemeData(
        brightness: Brightness.dark,
        primarySwatch: Colors.deepPurple,
        useMaterial3: true,
      ),
      // Теперь главный экран — это заставка (SplashScreen)
      home: const SplashScreen(),
    );
  }
}

// --- НОВЫЙ ВИДЖЕТ: SplashScreen (Заставка на 3 секунды) ---
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    // Таймер на 3 секунды, после чего переходим на AuthWrapper
    Timer(const Duration(seconds: 3), () {
      if (mounted) {
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            pageBuilder: (context, anim1, anim2) => const AuthWrapper(),
            transitionsBuilder: (context, anim1, anim2, child) =>
                FadeTransition(opacity: anim1, child: child),
            transitionDuration: const Duration(milliseconds: 800), // Плавное появление
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black, // Черный фон как в TikTok
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Твой логотип, который ты скачал и положил в assets/images/
            Image.asset(
              'assets/images/splash_bg.png',
              width: MediaQuery.of(context).size.width * 0.7,
            ),
            const SizedBox(height: 30),
            // Элегантная загрузка в стиле Material 3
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

// Твоя логика проверки авторизации (теперь запускается ПОСЛЕ заставки)
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final authVM = Provider.of<AuthViewModel>(context);

    if (authVM.isAuthenticated) {
      return const MapScreen();
    } else {
      return const LoginScreen();
    }
  }
}