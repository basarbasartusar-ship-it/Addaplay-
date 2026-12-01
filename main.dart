import 'package:flutter/material.dart';
import 'screens/login_screen.dart';
import 'screens/main_navigation.dart';
import 'services/api_service.dart';

void main() {
  runApp(const AddaPlayApp());
}

class AddaPlayApp extends StatelessWidget {
  const AddaPlayApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AddaPlay',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF7F8FC),
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF29D2F2)),
        fontFamily: 'Roboto',
      ),
      home: const AuthGate(),
    );
  }
}

/// অ্যাপ খুললে সেভ করা টোকেন দিয়ে স্বয়ংক্রিয় লগইন
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final Future<bool> _restore = _tryRestore();

  Future<bool> _tryRestore() async {
    final token = await ApiService.getToken();
    if (token == null) return false;
    try {
      await ApiService.refreshMe();
      return true;
    } on ApiException catch (e) {
      if (e.status == 401 || e.status == 403) await ApiService.clearSession();
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _restore,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        return snap.data == true ? const MainNavigation() : const LoginScreen();
      },
    );
  }
}
