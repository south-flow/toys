import 'package:flutter/material.dart';
import 'pages/login_page.dart';
import 'pages/register_page.dart';
import 'pages/home_page.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WorldMate',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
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