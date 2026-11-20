import 'package:flutter/material.dart';

import 'screens/activate.dart';
import 'screens/shell.dart';
import 'store.dart';
import 'theme.dart';
import 'ui.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final store = PosStore()..load();
  runApp(Pos(store: store, child: const PosApp()));
}

class PosApp extends StatelessWidget {
  const PosApp({super.key});

  @override
  Widget build(BuildContext context) {
    final s = Pos.of(context);
    return MaterialApp(
      title: 'BPay POS',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(false),
      darkTheme: buildTheme(true),
      themeMode: s.dark ? ThemeMode.dark : ThemeMode.light,
      home: !s.loaded
          ? const Scaffold(backgroundColor: BP.balanceCard, body: Center(child: Ripple(size: 110, color: BP.accent, child: Icon(Icons.fingerprint, size: 56, color: BP.accent))))
          : s.shop == null
              ? const ActivationScreen()
              : s.locked
                  ? const LockScreen()
                  : const TerminalShell(),
    );
  }
}
