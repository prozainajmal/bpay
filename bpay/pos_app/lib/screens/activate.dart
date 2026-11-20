import 'package:flutter/material.dart';

import '../theme.dart';
import '../ui.dart';

class ActivationScreen extends StatefulWidget {
  const ActivationScreen({super.key});
  @override
  State<ActivationScreen> createState() => _ActivationScreenState();
}

class _ActivationScreenState extends State<ActivationScreen> {
  final code = TextEditingController();
  String? err;
  bool busy = false;

  Future<void> _go() async {
    setState(() {
      busy = true;
      err = null;
    });
    await Future.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;
    final e = Pos.read(context).activate(code.text);
    setState(() {
      busy = false;
      err = e;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(24), children: [
          const SizedBox(height: 32),
          const Align(alignment: Alignment.centerLeft, child: IconTile(Icons.point_of_sale, strong: true, size: 64)),
          gap24,
          const Text('Activate this BPay terminal', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, height: 1.15)),
          gap8,
          Text('Enter the activation code from your SMS, or from your BPay for Business status page.', style: TextStyle(color: p.mu, height: 1.5)),
          gap24,
          TextField(
            controller: code,
            textCapitalization: TextCapitalization.characters,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: 6),
            textAlign: TextAlign.center,
            decoration: InputDecoration(hintText: 'XXX-XXX', errorText: err),
            onSubmitted: (_) => _go(),
          ),
          gap16,
          FilledButton(onPressed: busy ? null : _go, child: Text(busy ? 'Connecting to BPay…' : 'Activate')),
          gap16,
          Text('Need help? Call BPay merchant support on 021 111 227 729.', style: TextStyle(color: p.mu, fontSize: 12.5)),
        ]),
      ),
    );
  }
}

class LockScreen extends StatelessWidget {
  const LockScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = Pos.of(context);
    return Scaffold(
      backgroundColor: BP.balanceCard,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.lock_outline, size: 64, color: BP.accent),
              gap16,
              const Text('Terminal locked', style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
              gap8,
              Text('${s.shop!.name} · ${s.shop!.terminal}', style: TextStyle(color: Colors.white.withValues(alpha: .8))),
              gap24,
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: BP.accent, foregroundColor: BP.accentInk),
                onPressed: () async {
                  if (await askShopPin(context, title: 'Unlock terminal')) s.setLocked(false);
                },
                icon: const Icon(Icons.lock_open),
                label: const Text('Unlock with shop PIN'),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
