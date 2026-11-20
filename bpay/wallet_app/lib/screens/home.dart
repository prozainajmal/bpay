import 'package:flutter/material.dart';

import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../ui.dart';
import 'activity.dart';
import 'money.dart';
import 'more.dart';
import 'thumb.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  static void goTab(BuildContext c, int i) => c.findAncestorStateOfType<_HomeShellState>()?.setTab(i);
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int tab = 0;
  void setTab(int i) => setState(() => tab = i);

  @override
  Widget build(BuildContext context) {
    final s = Wallet.of(context);
    final p = Pal.of(context);
    final items = [
      (Icons.home_outlined, Icons.home, 'Home'),
      (Icons.receipt_long_outlined, Icons.receipt_long, 'Activity'),
      (Icons.fingerprint, Icons.fingerprint, 'Thumb Pay'),
      (Icons.savings_outlined, Icons.savings, 'Savings'),
      (Icons.person_outline, Icons.person, 'Profile'),
    ];
    return Scaffold(
      body: IndexedStack(index: tab, children: const [HomeTab(), ActivityTab(), ThumbTab(), SavingsTab(), ProfileTab()]),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(color: p.sf, border: Border(top: BorderSide(color: p.ln))),
        child: SafeArea(
          child: SizedBox(
            height: 66,
            child: Row(children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: InkWell(
                    onTap: () => setTab(i),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      if (i == 2)
                        Container(
                          width: 46,
                          height: 40,
                          decoration: BoxDecoration(color: s.frozen ? p.er : p.pr, borderRadius: BorderRadius.circular(14)),
                          child: Icon(s.frozen ? Icons.ac_unit : Icons.fingerprint, color: s.frozen ? Colors.white : BP.accent),
                        )
                      else
                        Icon(tab == i ? items[i].$2 : items[i].$1, color: tab == i ? p.pr : p.mu),
                      const SizedBox(height: 2),
                      Text(items[i].$3, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: tab == i ? p.pr : p.mu)),
                    ]),
                  ),
                )
            ]),
          ),
        ),
      ),
    );
  }
}

class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context) {
    final s = Wallet.of(context);
    final p = Pal.of(context);

    final hour = DateTime.now().hour;
    final greet = hour < 12 ? 'Good morning' : hour < 17 ? 'Good afternoon' : 'Good evening';
    final quick = [
      (Icons.add, 'Top Up', () => showTopUpSheet(context)),
      (Icons.north_east, 'Send', () => push(context, const SendScreen())),
      (Icons.south_west, 'Withdraw', () => push(context, const WithdrawScreen())),
      (Icons.fingerprint, 'Thumb Pay', () => HomeShell.goTab(context, 2)),
      (Icons.smartphone_outlined, 'Mobile Load', () => push(context, const LoadScreen())),
      (Icons.receipt_long_outlined, 'Pay Bills', () => push(context, const BillsScreen())),
      (Icons.call_received, 'Request', () => push(context, const RequestScreen())),
      (Icons.description_outlined, 'Statement', () => push(context, const StatementScreen())),
    ];
    final used = s.usedToday;
    return SafeArea(
      child: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 100), children: [
        Row(children: [
          Avatar(s.name.split(' ').map((w) => w.isEmpty ? '' : w[0]).take(2).join()),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(greet, style: TextStyle(color: p.mu, fontSize: 12.5)),
              Text(s.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
            ]),
          ),
          Stack(children: [
            IconButton.filledTonal(onPressed: () => push(context, const NotificationsScreen()), icon: const Icon(Icons.notifications_none), tooltip: 'Notifications'),
            if (s.unread > 0)
              Positioned(
                right: 4,
                top: 4,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(color: p.er, borderRadius: BorderRadius.circular(99)),
                  child: Text('${s.unread}', style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800)),
                ),
              ),
          ]),
        ]),
        gap16,
        // Balance card
        Container(
          padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
          decoration: BoxDecoration(color: BP.balanceCard, borderRadius: BorderRadius.circular(24)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text('Main wallet', style: TextStyle(color: Colors.white.withValues(alpha: .85), fontWeight: FontWeight.w700, fontSize: 13)),
              const Spacer(),
              IconButton(
                onPressed: s.toggleHide,
                tooltip: s.hideBalance ? 'Show balance' : 'Hide balance',
                icon: Icon(s.hideBalance ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: Colors.white),
              ),
            ]),
            TweenAnimationBuilder<int>(
              tween: IntTween(begin: 0, end: s.balance),
              duration: const Duration(milliseconds: 700),
              builder: (_, v, _) => Amount(s.hideBalance ? 'Rs ••••••' : rs(v), size: 38, color: Colors.white),
            ),
            gap12,
            Row(children: [
              Material(
                color: Colors.white.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => HomeShell.goTab(context, 3),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    child: Row(children: [
                      const Icon(Icons.savings_outlined, color: Colors.white, size: 16),
                      const SizedBox(width: 6),
                      Text('Savings Pot ', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
                      Amount(s.hideBalance ? 'Rs ••••' : rs(s.pot), size: 13, color: Colors.white),
                    ]),
                  ),
                ),
              ),
              const Spacer(),
              Text(s.level == 2 ? 'Level 2 · Full' : 'Level 1 · Basic', style: TextStyle(color: Colors.white.withValues(alpha: .8), fontSize: 12)),
              const SizedBox(width: 8),
            ]),
          ]),
        ),
        gap16,
        GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: .82,
          children: [
            for (final q in quick)
              InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: q.$3,
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: q.$2 == 'Thumb Pay' ? p.pr : p.sf,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: q.$2 == 'Thumb Pay' ? p.pr : p.ln),
                    ),
                    child: Icon(q.$1, color: q.$2 == 'Thumb Pay' ? BP.accent : p.pr),
                  ),
                  const SizedBox(height: 6),
                  Text(q.$2, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                ]),
              )
          ],
        ),
        gap12,
        // Thumb Pay card
        BPCard(
          color: s.frozen ? p.ers : null,
          border: s.frozen ? p.er : null,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              IconTile(Icons.fingerprint, strong: true, bg: s.frozen ? p.er : null, fg: s.frozen ? Colors.white : null),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Thumb Pay', style: TextStyle(fontWeight: FontWeight.w700)),
                  Text(
                    s.frozen
                        ? 'Frozen — shops cannot charge you'
                        : !s.thumbActive
                            ? 'Register at any BPay shop'
                            : s.thumbOn
                                ? 'Pays from ${s.payFrom}'
                                : 'Turned off',
                    style: TextStyle(color: p.mu, fontSize: 12.5),
                  ),
                ]),
              ),
              s.frozen ? Pill.err(context, 'Frozen') : s.thumbLive ? Pill.ok(context, 'On') : Pill.muted(context, s.thumbState),
            ]),
            gap12,
            Row(children: [
              Text('Used today', style: TextStyle(color: p.mu, fontSize: 12.5)),
              const Spacer(),
              Amount('${rs(used)} of ${rs(s.dailyLimit)}', size: 12.5),
            ]),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(value: s.dailyLimit == 0 ? 1 : (used / s.dailyLimit).clamp(0, 1), minHeight: 8, backgroundColor: p.sf2, color: p.pr),
            ),
            gap12,
            Row(children: [
              Expanded(child: OutlinedButton(onPressed: () => HomeShell.goTab(context, 2), child: const Text('Manage'))),
              const SizedBox(width: 10),
              Expanded(
                child: s.frozen
                    ? FilledButton.icon(
                        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(42)),
                        onPressed: () => askUnfreeze(context),
                        icon: const Icon(Icons.lock_open, size: 18),
                        label: const Text('Unfreeze'),
                      )
                    : FilledButton.icon(
                        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(42), backgroundColor: p.er, foregroundColor: Colors.white),
                        onPressed: s.thumbActive ? () => askFreeze(context) : null,
                        icon: const Icon(Icons.ac_unit, size: 18),
                        label: const Text('Freeze'),
                      ),
              ),
            ]),
          ]),
        ),
        gap12,
        BPCard(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Column(children: [
            Row(children: [
              const Text('Recent activity', style: TextStyle(fontWeight: FontWeight.w800)),
              const Spacer(),
              TextButton(onPressed: () => HomeShell.goTab(context, 1), child: const Text('See all')),
            ]),
            if (s.txns.isEmpty)
              Padding(padding: const EdgeInsets.all(16), child: Text('No activity yet. Tap Top Up to add money.', style: TextStyle(color: p.mu))),
            for (final t in s.txns.take(5)) TxnTile(t, onTap: () => push(context, TxnDetailScreen(id: t.id))),
          ]),
        ),
        gap12,
        BPCard(
          color: p.prs,
          border: Colors.transparent,
          onTap: () => push(context, const ShopsScreen()),
          child: Row(children: [
            const IconTile(Icons.location_on_outlined, strong: true),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Find BPay shops near you', style: TextStyle(fontWeight: FontWeight.w800, color: p.prt)),
                Text('12 shops in Gulberg accept Thumb Pay', style: TextStyle(fontSize: 12.5, color: p.prt)),
              ]),
            ),
            Icon(Icons.chevron_right, color: p.prt),
          ]),
        ),
      ]),
    );
  }
}

// ---------------- Developer options (Profile → tap the version 7 times) ----------------

Future<void> showDeveloperOptions(BuildContext context) => showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) {
        final s = Wallet.read(context);
        Widget row(IconData i, Color bg, Color fg, String t, String sub, VoidCallback onTap) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: IconTile(i, bg: bg, fg: fg),
              title: Text(t, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(sub),
              onTap: () {
                Navigator.pop(ctx);
                onTap();
              },
            );
        final p = Pal.of(ctx);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const Text('Developer options', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                Text('Trigger account events on this device.', style: TextStyle(color: p.mu)),
                gap8,
                row(Icons.add, p.oks, p.ok, 'Incoming Raast transfer', 'Choose the amount and bank', () => showDialog(context: context, builder: (_) => const IncomingTransferDialog())),
                row(Icons.payments_outlined, p.oks, p.ok, 'Cash deposit at a shop', 'Shopkeeper accepts cash for this wallet', () => showDialog(context: context, builder: (_) => const CashDepositDialog())),
                row(Icons.fingerprint, p.prs, p.pr, 'Shop terminal payment', 'Shop, amount, PIN and finger', () => push(context, const ShopTerminalScreen())),
                row(Icons.warning_amber_rounded, p.ers, p.er, 'Suspicious payment alert', 'Rs 4,900 at Peshawar Dry Fruits', () {
                  final r = s.thumbPurchase(merchants[4], 4900);
                  if (r.error == null) {
                    s.notify('Unusual payment: Rs 4,900', 'Paid by thumb at Peshawar Dry Fruits, 430 km from your last payment. Not you? Tap to freeze.', kind: 'thumb', txnId: r.txn!.id);
                  }
                }),
                row(Icons.call_received, p.infs, p.inf, 'Receive money from a friend', 'Rs 1,500 from Usman Ali', () => s.receive('Usman Ali', 1500)),
                if (!s.thumbActive)
                  row(Icons.storefront_outlined, p.prs, p.pr, 'Register thumbs at a shop', 'Activates Thumb Pay with 4 fingers', s.registerAtShop),
                row(Icons.restart_alt, p.sf2, p.tx, 'Reset app data', 'Restore the original account and history', () async {
                  await s.resetData();
                  if (context.mounted) toast(context, 'App data reset');
                }),
              ]),
            ),
          ),
        );
      },
    );

/// A payment made at a BPay POS terminal at a shop: pick a merchant, type an amount,
/// choose the finger and enter the PIN when the rules need it.
class ShopTerminalScreen extends StatefulWidget {
  const ShopTerminalScreen({super.key});
  @override
  State<ShopTerminalScreen> createState() => _ShopTerminalScreenState();
}

class _ShopTerminalScreenState extends State<ShopTerminalScreen> {
  Merchant m = merchants.first;
  final amt = TextEditingController(text: '640');
  final pin = TextEditingController();
  bool duressFinger = false;
  String? result;
  bool ok = false;
  bool scanning = false;

  int get amount => parseAmount(amt.text);

  Future<void> _pay() async {
    setState(() {
      scanning = true;
      result = null;
    });
    await Future.delayed(const Duration(milliseconds: 1100));
    if (!mounted) return;
    final s = Wallet.read(context);
    final r = s.thumbPurchase(m, amount, pinEntered: amount > thumbOnlyMax ? pin.text : null, duressFinger: duressFinger);
    setState(() {
      scanning = false;
      ok = r.error == null;
      result = r.error ?? (duressFinger ? 'Approved on screen. BPay was silently alerted.' : 'Paid. Ref ${r.txn!.ref}');
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = Wallet.of(context);
    final p = Pal.of(context);
    final needPin = amount > thumbOnlyMax;
    final rule = amount > thumbPayCap
        ? 'Above Rs 25,000: Thumb Pay not allowed'
        : needPin
            ? 'Rs 5,001 – 25,000: thumb + BPay PIN'
            : 'Up to Rs 5,000: thumb only';
    return Screen(title: 'Shop terminal', children: [
      Text('A payment made at a BPay terminal, checked against your Thumb Pay settings.', style: TextStyle(color: p.mu)),
      gap16,
      DropdownButtonFormField<Merchant>(
        initialValue: m,
        decoration: const InputDecoration(labelText: 'Shop'),
        items: [for (final x in merchants) DropdownMenuItem(value: x, child: Text('${x.name} · ${x.terminal}'))],
        onChanged: (v) => setState(() => m = v!),
      ),
      gap12,
      TextField(
        controller: amt,
        keyboardType: TextInputType.number,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(labelText: 'Amount (Rs)', helperText: rule),
      ),
      gap12,
      if (needPin && amount <= thumbPayCap) ...[
        TextField(controller: pin, obscureText: true, keyboardType: TextInputType.number, maxLength: 4, decoration: const InputDecoration(labelText: 'BPay PIN on the terminal')),
        gap8,
      ],
      if (s.duress != null)
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: duressFinger,
          onChanged: (v) => setState(() => duressFinger = v),
          title: const Text('Use my duress finger'),
          subtitle: const Text('Looks approved, but BPay is alerted'),
        ),
      gap16,
      Center(
        child: scanning
            ? Ripple(size: 120, color: p.pr, child: Icon(Icons.fingerprint, size: 60, color: p.pr))
            : Icon(Icons.fingerprint, size: 80, color: p.mu),
      ),
      gap16,
      if (result != null)
        BPCard(
          color: ok ? p.oks : p.ers,
          border: Colors.transparent,
          child: Row(children: [
            Icon(ok ? Icons.check_circle : Icons.cancel, color: ok ? p.ok : p.er),
            const SizedBox(width: 10),
            Expanded(child: Text(result!, style: TextStyle(fontWeight: FontWeight.w700, color: ok ? p.ok : p.er))),
          ]),
        ),
      gap16,
      FilledButton.icon(onPressed: scanning ? null : _pay, icon: const Icon(Icons.fingerprint), label: Text('Place thumb · ${rs(amount)}')),
      gap8,
      Text('Thumb Pay is ${s.thumbState.toLowerCase()} · used today ${rs(s.usedToday)} of ${rs(s.dailyLimit)} · pays from ${s.payFrom}',
          textAlign: TextAlign.center, style: TextStyle(color: p.mu, fontSize: 12.5)),
    ]);
  }
}
