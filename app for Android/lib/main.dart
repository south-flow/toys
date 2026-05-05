import 'package:flutter/material.dart';
import 'pages/login_page.dart';
import 'pages/register_page.dart';
import 'pages/home_page.dart';
import 'theme.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Toy AI - 玩具智能对话',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: kPrimary,
          primary: kPrimary,
          secondary: kSecondary,
          surface: kSurface,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: kBg,
        appBarTheme: AppBarTheme(
          backgroundColor: Colors.transparent,
          foregroundColor: kTextPrimary,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          titleTextStyle: kHeadingSmall,
        ),
        cardTheme: CardThemeData(
          color: kCardBg,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: kRadiusLarge,
            side: BorderSide(color: kBorderLight),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: kPrimary,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: kRadiusMedium,
            ),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: kSurfaceLight,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
          border: OutlineInputBorder(
            borderRadius: kRadiusMedium,
            borderSide: BorderSide(color: kBorderLight),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: kRadiusMedium,
            borderSide: BorderSide(color: kBorderLight),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: kRadiusMedium,
            borderSide: BorderSide(color: kPrimary, width: 2),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: kRadiusMedium,
            borderSide: BorderSide(color: kError),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: kRadiusMedium,
            borderSide: BorderSide(color: kError, width: 2),
          ),
          labelStyle: kBodyMedium.copyWith(color: kTextSecondary),
          hintStyle: kBodyMedium.copyWith(color: kTextLight),
        ),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: kPrimary,
          contentTextStyle: const TextStyle(color: Colors.white),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: kRadiusMedium),
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: kCardBg,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: kRadiusXLarge,
          ),
        ),
        bottomNavigationBarTheme: BottomNavigationBarThemeData(
          backgroundColor: Colors.white,
          selectedItemColor: kPrimary,
          unselectedItemColor: kTextSecondary,
          elevation: 0,
          type: BottomNavigationBarType.fixed,
          selectedLabelStyle: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
          unselectedLabelStyle: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      home: const AuthWrapper(),
    );
  }
}

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({Key? key}) : super(key: key);

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  bool inRegister = false;
  bool isLoggedIn = false;
  String _username = '';

  void switchToRegister() {
    setState(() => inRegister = true);
  }

  void switchToLogin() {
    setState(() => inRegister = false);
  }

  void login(String username) {
    setState(() {
      isLoggedIn = true;
      _username = username;
    });
  }

  void logout() {
    setState(() {
      isLoggedIn = false;
      inRegister = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (isLoggedIn) {
      return const HomePage();
    }
    return inRegister
        ? RegisterPage(
            onGoLogin: switchToLogin,
            key: UniqueKey(),
          )
        : LoginPage(
            key: UniqueKey(),
            onGoRegister: switchToRegister,
            onLoginSuccess: (username) => login(username),
          );
  }
}
