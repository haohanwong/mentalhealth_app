import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:frondend/firebase_options.dart';
import 'dart:developer';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:frondend/screens/welcome/welcome_screen.dart';
import 'package:frondend/screens/home/home_screen.dart';
import 'package:frondend/constants.dart';
import 'dart:ui' as ui;

import 'providers/chat_provider.dart';
import 'providers/diary_provider.dart';
import 'providers/theme_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final systemLocale = ui.PlatformDispatcher.instance.locale.toString(); 
  await initializeDateFormatting(systemLocale, null);
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  log("🔥 Firebase 初始化成功！");

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ChatProvider()),
        ChangeNotifierProvider(create: (_) => DiaryProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, child) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'Mental Health App',
            themeMode: themeProvider.themeMode,
            theme: ThemeData(
              primaryColor: cPrimaryColor,
              scaffoldBackgroundColor: Colors.white,
              brightness: Brightness.light,
            ),
            darkTheme: ThemeData(
              brightness: Brightness.dark,
              primaryColor: cPrimaryColor,
              scaffoldBackgroundColor: const Color(0xFF121212),
            ),
            home: StreamBuilder<User?>(
              stream: FirebaseAuth.instance.authStateChanges(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Scaffold(
                    body: Center(
                      child: CircularProgressIndicator(),
                    ),
                  );
                }
                if (snapshot.hasData) {
                  return const HomeScreen();
                }
                return const WelcomeScreen();
              },
            ),
          );
        },
      ),
    );
  }
}
