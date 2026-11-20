import 'package:flutter/material.dart';

import 'models.dart';
import 'screens/activity.dart';
import 'screens/onboarding.dart';
import 'screens/thumb.dart';
import 'store.dart';
import 'theme.dart';
import 'ui.dart';

final navKey = GlobalKey<NavigatorState>();

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final store = WalletStore()..load();
  runApp(Wallet(store: store, child: const BPayApp()));
}

class BPayApp extends StatelessWidget {
  const BPayApp({super.key});

  @override
  Widget build(BuildContext context) {
    final s = Wallet.of(context);
    return MaterialApp(
      title: 'BPay Wallet',
      debugShowCheckedModeBanner: false,
      navigatorKey: navKey,
      theme: buildTheme(false),
      darkTheme: buildTheme(true),
      themeMode: s.dark ? ThemeMode.dark : ThemeMode.light,
      builder: (context, child) => _AlertBanner(child: child!),
      home: const SplashScreen(),
    );
  }
}

/// Shows new alerts (payments, top-ups, declines) as a banner at the top.
class _AlertBanner extends StatefulWidget {
  final Widget child;
  const _AlertBanner({required this.child});
  @override
  State<_AlertBanner> createState() => _AlertBannerState();
}

class _AlertBannerState extends State<_AlertBanner> {
  Notif? shown;
  int _token = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final b = Wallet.read(context).banner;
    b.removeListener(_onBanner);
    b.addListener(_onBanner);
  }

  void _onBanner() {
    final n = Wallet.read(context).banner.value;
    if (n == null) return;
    final my = ++_token;
    setState(() => shown = n);
    Future.delayed(const Duration(seconds: 5), () {
      if (mounted && my == _token) setState(() => shown = null);
    });
  }

  Future<void> _tap() async {
    final n = shown;
    setState(() => shown = null);
    if (n == null) return;
    final s = Wallet.read(context);
    s.markRead(n);
    final ctx = navKey.currentContext;
    if (ctx == null) return;
    if (n.kind == 'thumb' && !s.frozen && s.thumbActive) {
      await askFreeze(ctx);
    } else if (n.txnId != null && s.txnById(n.txnId) != null) {
      push(ctx, TxnDetailScreen(id: n.txnId!));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Stack(children: [
      widget.child,
      AnimatedPositioned(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
        left: 10,
        right: 10,
        top: shown == null ? -160 : MediaQuery.of(context).padding.top + 8,
        child: Material(
          color: p.sf,
          elevation: 10,
          shadowColor: Colors.black38,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: _tap,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                IconTile(shown?.kind == 'security' ? Icons.shield_outlined : shown?.kind == 'thumb' ? Icons.fingerprint : Icons.notifications_none, strong: true, size: 38),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('BPay · now', style: TextStyle(fontSize: 11.5, color: p.mu, fontWeight: FontWeight.w700)),
                    Text(shown?.title ?? '', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                    Text(shown?.body ?? '', style: TextStyle(color: p.mu, fontSize: 13, height: 1.35)),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      ),
    ]);
  }
}
