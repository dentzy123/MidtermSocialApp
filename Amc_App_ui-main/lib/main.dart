import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:socmed/firebase_options.dart';
import 'package:socmed/login/login.dart';
import 'package:socmed/screen/home_screen.dart';
import 'package:socmed/services/theme_service.dart';
import 'package:provider/provider.dart';

// --- INSTAVIBE BRAND COLORS ---
const Color primaryColor = Color(0xFFFF007F);  // fuchsia-pink
const Color accentColor  = Color(0xFF9B59B6);  // violet-purple

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(
    ChangeNotifierProvider(
      create: (context) => ThemeService(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeService>(
      builder: (context, themeService, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'INSTAVIBE',
          theme: ThemeData(
            brightness: Brightness.light,
            primaryColor: primaryColor,
            colorScheme: ColorScheme.light(
              primary: primaryColor,
              secondary: accentColor,
              surface: Colors.white,
              background: Colors.white,
              onSurface: Colors.black87,
              onBackground: Colors.black87,
              onPrimary: Colors.white,
              onSecondary: Colors.white,
            ),
            scaffoldBackgroundColor: Colors.white,
            fontFamily: 'Roboto',
            appBarTheme: const AppBarTheme(
              backgroundColor: Colors.white,
              foregroundColor: Colors.black87,
              elevation: 0,
              surfaceTintColor: Colors.transparent,
              shadowColor: Colors.transparent,
              titleTextStyle: TextStyle(
                color: Colors.black87,
                fontSize: 18,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
              ),
            ),
            dividerTheme: const DividerThemeData(
              color: Color(0xFFEEEEEE),
              thickness: 1,
              space: 1,
            ),
            bottomNavigationBarTheme: const BottomNavigationBarThemeData(
              backgroundColor: Colors.white,
              selectedItemColor: Color(0xFFFF007F),
              unselectedItemColor: Colors.black38,
              showSelectedLabels: false,
              showUnselectedLabels: false,
              type: BottomNavigationBarType.fixed,
              elevation: 0,
            ),
          ),
          darkTheme: ThemeData(
            brightness: Brightness.dark,
            primaryColor: primaryColor,
            colorScheme: ColorScheme.dark(
              primary: accentColor,
              secondary: primaryColor,
              surface: Color(0xFF1B2631),
              background: Color(0xFF1B2631),
              onSurface: Colors.white70,
              onBackground: Colors.white70,
              onPrimary: Colors.black,
              onSecondary: Colors.white,
            ),
            scaffoldBackgroundColor: Color(0xFF1B2631),
            fontFamily: 'Roboto',
            appBarTheme: AppBarTheme(
              backgroundColor: Color(0xFF2C3E50),
              foregroundColor: Colors.white,
              elevation: 0,
              titleTextStyle: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            bottomNavigationBarTheme: const BottomNavigationBarThemeData(
              backgroundColor: Color(0xFF121212),
              selectedItemColor: Color(0xFFFF007F),
              unselectedItemColor: Colors.white38,
              showSelectedLabels: false,
              showUnselectedLabels: false,
              type: BottomNavigationBarType.fixed,
              elevation: 0,
            ),
          ),
          themeMode: themeService.themeMode,
          home: StreamBuilder<User?>(
            stream: FirebaseAuth.instance.authStateChanges(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }
              if (snapshot.hasData) {
                return HomeScreen();
              }
              return const LoginScreen();
            },
          ),
        );
      },
    );
  }
}

