import 'package:flutter/material.dart';

import '../data/api.dart';
import 'admin/admin_shell.dart';
import 'auth/login_screen.dart';
import 'user/user_shell.dart';

/// Pintu masuk aplikasi:
///  - belum login        -> LoginScreen
///  - role == 'admin'    -> AdminShell
///  - role lain ('user') -> UserShell
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Session.instance,
      builder: (context, _) {
        final s = Session.instance;
        if (!s.ready) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        if (!s.loggedIn) return const LoginScreen();
        return s.isAdmin ? const AdminShell() : const UserShell();
      },
    );
  }
}
