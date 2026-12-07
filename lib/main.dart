import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'core/app_theme.dart';
import 'core/theme_controller.dart';
import 'data/api.dart';
import 'providers/tour_cart.dart';
import 'screens/auth_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  await ThemeController.instance.load(); // pulihkan pilihan Terang/Gelap
  await Session.instance.restore(); // pulihkan login terakhir
  runApp(
    ChangeNotifierProvider(
      create: (_) => TourCart(),
      child: const BatourApp(),
    ),
  );
}

class BatourApp extends StatelessWidget {
  const BatourApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ThemeController.instance,
      builder: (context, _) => MaterialApp(
        title: 'BATOUR',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: ThemeController.instance.mode,
        home: const AuthGate(),
        // Di Chrome, tampilan dibatasi 480 px di tengah layar agar mirip HP.
        builder: (context, child) => ColoredBox(
          color: Theme.of(context).brightness == Brightness.dark
              ? const Color(0xFF0C1214)
              : const Color(0xFFE3DED2),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
