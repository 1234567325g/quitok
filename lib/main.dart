import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'screens/splash_screen.dart';
import 'screens/home_screen.dart';
import 'screens/chat_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/main_menu.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Hive (persistencia)
  await Hive.initFlutter();
  await Hive.openBox('userData');

  // Notificaciones (pide permisos en iOS/macOS)
  await NotificationService.I.init(requestPermissions: true);

  // Decide ruta inicial
  final completed =
      Hive.box('userData').get('completedQuestions', defaultValue: false)
          as bool;
  final initialRoute = completed ? '/menu' : '/splash';

  runApp(QuitokApp(initialRoute: initialRoute));
}

class QuitokApp extends StatelessWidget {
  final String initialRoute;
  const QuitokApp({super.key, required this.initialRoute});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Quitok',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.purpleAccent),
        useMaterial3: true,
      ),
      initialRoute: initialRoute,
      routes: {
        '/splash': (context) => const SplashScreen(),
        '/': (context) => const HomeScreen(),
        '/chat': (context) => const ChatScreen(),
        '/profile': (context) => const ProfileScreen(),
        '/menu': (context) => const MainMenu(),
      },
    );
  }
}
