import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';
import '../ui.dart';
import 'money.dart';
import 'onboarding.dart';
import 'home.dart';
import 'thumb.dart';

// ---------------- Mobile load ----------------

class LoadScreen extends StatefulWidget {
  const LoadScreen({super.key});
  @override
  State<LoadScreen> createState() => _LoadScreenState();
}

class _LoadScreenState extends State<LoadScreen> {
  late final num = TextEditingController(text: '0${Wallet.read(context).phone}');
  int amount = 500;
  final custom = TextEditingController();

  String? get network {
    final d = num.text.replaceAll(RegExp(r'\D'), '').replaceFirst(RegExp(r'^92'), '0');
    if (d.length != 11) return null;
    return switch (d.substring(0, 3)) { '030' || '032' => 'Jazz', '031' => 'Zong', '034' => 'Telenor', '033' => 'Ufone', _ => null };
  }

  @override
  Widget build(BuildContext context) {
    final net = network;
    final a = custom.text.isNotEmpty ? parseAmount(custom.text) : amount;
    return Screen(
      title: 'Mobile load',
      bottom: FilledButton(
        onPressed: () {
          if (net == null) return toast(context, 'Enter a valid Pakistani mobile number');
          if (a < 20) return toast(context, 'Minimum load is Rs 20');
          final err = Wallet.read(context).validateOut(a);
          if (err != null) return toast(context, err);
          push(context, ReviewScreen(flow: MoneyFlow(type: FlowType.load, title: 'Mobile load', to: 'Mobile load', detail: '$net · ${num.text}', amount: a)..network = net));
        },
        child: Text('Load ${rs(a)}'),
      ),
      children: [
        TextField(controller: num, keyboardType: TextInputType.phone, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'Mobile number')),
        gap12,
        Row(children: [
          Text('Network  ', style: TextStyle(color: Pal.of(context).mu)),
          net == null ? Pill.muted(context, 'Not detected') : Pill.ok(context, '$net · detected'),
        ]),
        gap16,
        const Text('Amount', style: TextStyle(fontWeight: FontWeight.w800)),
        gap8,
        Wrap(children: [
          for (final v in [100, 200, 500, 1000, 2000])
            ChipButton(rs(v), selected: custom.text.isEmpty && amount == v, onTap: () => setState(() {
                  amount = v;
                  custom.clear();
                })),
        ]),
        TextField(controller: custom, keyboardType: TextInputType.number, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'Or type an amount (Rs)')),
      ],
    );
  }
}

// ---------------- Bills ----------------

class BillsScreen extends StatefulWidget {
  const BillsScreen({super.key});
  @override
  State<BillsScreen> createState() => _BillsScreenState();
}

class _BillsScreenState extends State<BillsScreen> {
  Biller? b;
  final consumer = TextEditingController(text: '0412 3398 7710');
  bool fetched = false;
  bool loading = false;

  @override
  Widget build(BuildContext context) {
    final s = Wallet.of(context);
    final p = Pal.of(context);
    final paid = b == null ? null : s.txns.where((t) => t.type == TxType.bill && t.title == b!.name && t.sub.endsWith(consumer.text) && t.at.month == DateTime.now().month).firstOrNull;
    return Screen(title: 'Pay bills', children: [
      for (final x in billers)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: BPCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            border: b == x ? p.pr : null,
            color: b == x ? p.prs : null,
            onTap: () => setState(() {
              b = x;
              fetched = false;
            }),
            child: Row(children: [IconTile(x.icon), const SizedBox(width: 12), Expanded(child: Text(x.category, style: const TextStyle(fontWeight: FontWeight.w700))), Text(x.name, style: TextStyle(color: p.mu, fontSize: 12.5))]),
          ),
        ),
      if (b != null) ...[
        gap8,
        BPCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('${b!.category} · ${b!.name}', style: const TextStyle(fontWeight: FontWeight.w800)),
            gap12,
            TextField(controller: consumer, onChanged: (_) => setState(() => fetched = false), decoration: const InputDecoration(labelText: 'Consumer / reference number')),
            gap12,
            if (!fetched)
              FilledButton(
                onPressed: loading
                    ? null
                    : () async {
                        if (consumer.text.replaceAll(RegExp(r'\D'), '').length < 8) return toast(context, 'Enter the full consumer number');
                        setState(() => loading = true);
                        await Future.delayed(const Duration(milliseconds: 900));
                        if (mounted) {
                          setState(() {
                            loading = false;
                            fetched = true;
                          });
                        }
                      },
                child: Text(loading ? 'Fetching bill…' : 'Fetch bill'),
              )
            else if (paid != null)
              BPCard(color: p.oks, border: Colors.transparent, child: Text('Already paid on ${fmtDateTime(paid.at)} · ref ${paid.ref}', style: TextStyle(color: p.ok, fontWeight: FontWeight.w700)))
            else ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                decoration: BoxDecoration(color: p.sf2, borderRadius: BorderRadius.circular(14)),
                child: Column(children: [
                  KV('Name', s.name.toUpperCase()),
                  KV('Due date', fmtDate(DateTime.now().add(const Duration(days: 7)))),
                  KV('Amount due', rs(b!.amount)),
                  KV('After due date', rs((b!.amount * 1.1).round()), vColor: p.wa),
                ]),
              ),
              gap12,
              FilledButton(
                onPressed: () {
                  final err = s.validateOut(b!.amount);
                  if (err != null) return toast(context, err);
                  push(context, ReviewScreen(flow: MoneyFlow(type: FlowType.bill, title: 'Pay bill', to: b!.name, detail: '${b!.category} · ${consumer.text}', amount: b!.amount)..biller = b));
                },
                child: Text('Pay ${rs(b!.amount)}'),
              ),
            ],
          ]),
        ),
      ],
    ]);
  }
}

// ---------------- Savings ----------------

class SavingsTab extends StatelessWidget {
  const SavingsTab({super.key});
  @override
  Widget build(BuildContext context) {
    final s = Wallet.of(context);
    final p = Pal.of(context);
    final pct = s.goalTarget == 0 ? 0.0 : (s.pot / s.goalTarget).clamp(0.0, 1.0);
    final potTxns = s.txns.where((t) => t.type == TxType.pot || (t.account == 'Savings Pot')).toList();
    return SafeArea(
      child: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 100), children: [
        const Text('Savings Pot', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        gap12,
        BPCard(
          child: Column(children: [
            SizedBox(
              width: 190,
              height: 190,
              child: Stack(alignment: Alignment.center, children: [
                SizedBox(
                  width: 170,
                  height: 170,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: pct),
                    duration: const Duration(milliseconds: 800),
                    builder: (_, v, _) => CircularProgressIndicator(value: v, strokeWidth: 12, backgroundColor: p.sf2, color: p.pr, strokeCap: StrokeCap.round),
                  ),
                ),
                Column(mainAxisSize: MainAxisSize.min, children: [Amount(rs(s.pot), size: 24), Text('${(pct * 100).round()}% of goal', style: TextStyle(color: p.mu))]),
              ]),
            ),
            gap12,
            Text('${s.goalName} · ${rs(s.goalTarget)}', style: const TextStyle(fontWeight: FontWeight.w700)),
            Text('${rs((s.goalTarget - s.pot).clamp(0, s.goalTarget))} to go', style: TextStyle(color: p.mu)),
            TextButton(onPressed: () => _editGoal(context), child: const Text('Edit goal')),
            Row(children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => push(context, AmountScreen(flow: MoneyFlow(type: FlowType.potAdd, title: 'Add to Savings Pot', to: 'Savings Pot', detail: 'Goal: ${s.goalName}'))),
                  icon: const Icon(Icons.add),
                  label: const Text('Add money'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                  onPressed: () => push(context, AmountScreen(flow: MoneyFlow(type: FlowType.potMove, title: 'Move to Main Wallet', to: 'Main Wallet', detail: 'From Savings Pot'))),
                  child: const Text('Move to wallet'),
                ),
              ),
            ]),
          ]),
        ),
        gap12,
        BPCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('About your pot', style: TextStyle(fontWeight: FontWeight.w800)),
            gap8,
            Text('Money in your Savings Pot is kept apart from everyday spending. You can choose it as your Thumb Pay account in Thumb Pay settings.', style: TextStyle(color: p.mu, height: 1.5)),
          ]),
        ),
        if (potTxns.isNotEmpty) ...[
          const Caps('Pot activity'),
          BPCard(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2), child: Column(children: [for (final t in potTxns.take(8)) TxnTile(t, onTap: () {})])),
        ],
      ]),
    );
  }

  Future<void> _editGoal(BuildContext context) async {
    final s = Wallet.read(context);
    final name = TextEditingController(text: s.goalName);
    final target = TextEditingController(text: '${s.goalTarget}');
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Savings goal'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, decoration: const InputDecoration(labelText: 'Goal name')),
          gap12,
          TextField(controller: target, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Target (Rs)')),
        ]),
        actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')), TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Save'))],
      ),
    );
    if (ok == true) {
      s.goalName = name.text.trim().isEmpty ? s.goalName : name.text.trim();
      s.goalTarget = parseAmount(target.text) > 0 ? parseAmount(target.text) : s.goalTarget;
      s.setPayFrom(s.payFrom); // saves
    }
  }
}

// ---------------- Profile ----------------

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});
  @override
  Widget build(BuildContext context) {
    final s = Wallet.of(context);
    final p = Pal.of(context);
    Widget item(IconData i, String t, VoidCallback onTap, {Widget? trailing}) =>
        ListTile(contentPadding: EdgeInsets.zero, leading: IconTile(i), title: Text(t, style: const TextStyle(fontWeight: FontWeight.w700)), trailing: trailing ?? const Icon(Icons.chevron_right), onTap: onTap);
    return SafeArea(
      child: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 100), children: [
        const Text('Profile', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        gap12,
        BPCard(
          child: Row(children: [
            Avatar(s.name.split(' ').map((w) => w.isEmpty ? '' : w[0]).take(2).join(), size: 60),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                Amount('CNIC ${s.cnic}', size: 13, color: p.mu),
                Amount('+92 ${s.phone}', size: 13, color: p.mu),
              ]),
            ),
          ]),
        ),
        gap12,
        BPCard(
          color: p.prs,
          border: Colors.transparent,
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.level == 2 ? 'Level 2 · Full' : 'Level 1 · Basic', style: TextStyle(fontWeight: FontWeight.w800, color: p.prt)),
                Text('Raast ID +92 ${s.phone}', style: TextStyle(color: p.prt, fontSize: 12.5)),
              ]),
            ),
            if (s.level != 2)
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                onPressed: () async {
                  if (await askCode(context, CodeKind.passcode) && context.mounted) {
                    s.upgrade();
                    toast(context, 'You are now on Level 2 · Full');
                  }
                },
                child: const Text('Upgrade'),
              ),
          ]),
        ),
        gap12,
        BPCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Column(children: [
            item(Icons.lock_outline, 'Security', () => push(context, const SecurityScreen())),
            item(Icons.tune, 'Limits', () => push(context, const LimitsScreen())),
            item(Icons.account_balance_outlined, 'Linked bank accounts', () => push(context, const BanksScreen())),
            item(Icons.notifications_none, 'Notifications', () => push(context, const PrefsScreen())),
            item(Icons.location_on_outlined, 'Find BPay shops', () => push(context, const ShopsScreen())),
            item(Icons.help_outline, 'Help and support', () => push(context, const HelpScreen())),
            item(Icons.description_outlined, 'Terms and privacy', () => push(context, const LegalScreen())),
            item(Icons.dark_mode_outlined, 'Dark theme', () => s.setDark(!s.dark), trailing: Switch(value: s.dark, onChanged: s.setDark)),
          ]),
        ),
        gap12,
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(foregroundColor: p.er, minimumSize: const Size.fromHeight(50)),
          onPressed: () async {
            if (await confirmSheet(context, title: 'Log out of BPay?', body: 'Thumb Pay keeps working at shops. You will need your passcode to log back in.', ok: 'Log out', danger: true) && context.mounted) {
              Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
            }
          },
          icon: const Icon(Icons.logout),
          label: const Text('Log out'),
        ),
        gap8,
        const _VersionTapper(),
      ]),
    );
  }
}

class SecurityScreen extends StatelessWidget {
  const SecurityScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = Wallet.of(context);
    final p = Pal.of(context);
    return Screen(title: 'Security', children: [
      BPCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        child: Column(children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const IconTile(Icons.key_outlined),
            title: const Text('Change app passcode'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              if (!await askCode(context, CodeKind.passcode, title: 'Current passcode') || !context.mounted) return;
              final n = await askNewCode(context, length: 6, title: 'New 6-digit passcode');
              if (n == null || !context.mounted) return;
              s.setPasscode(n);
              toast(context, 'App passcode changed');
            },
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const IconTile(Icons.face),
            title: const Text('Face ID / fingerprint login'),
            subtitle: const Text('Phone unlock only, not Thumb Pay'),
            value: s.bioLogin,
            onChanged: s.setBio,
          ),
          ListTile(contentPadding: EdgeInsets.zero, leading: const IconTile(Icons.fingerprint), title: const Text('BPay PIN'), trailing: const Icon(Icons.chevron_right), onTap: () => push(context, const PinScreen())),
        ]),
      ),
      const Caps('Logged-in devices'),
      BPCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        child: Column(children: [
          for (final d in s.devices)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const IconTile(Icons.smartphone),
              title: Text(d['name']),
              subtitle: Text(d['meta']),
              trailing: d['current'] == true
                  ? Pill.ok(context, 'This device')
                  : TextButton(
                      style: TextButton.styleFrom(foregroundColor: p.er),
                      onPressed: () {
                        s.logoutDevice(d['id']);
                        toast(context, '${d['name']} logged out');
                      },
                      child: const Text('Log out'),
                    ),
            ),
        ]),
      ),
      const Caps('Login history'),
      BPCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Column(children: [
          KV(fmtDateTime(DateTime.now()), 'This phone · Passcode'),
          KV(fmtDateTime(DateTime.now().subtract(const Duration(hours: 19))), 'This phone · Face ID'),
          const KV('12 Nov 2026, 9:14 PM', 'Samsung Galaxy A54'),
        ]),
      ),
    ]);
  }
}

class LimitsScreen extends StatelessWidget {
  const LimitsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = Wallet.of(context);
    final l2 = s.level == 2;
    return Screen(title: 'Limits', children: [
      BPCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Column(children: [
          KV('Account level', l2 ? 'Level 2 · Full' : 'Level 1 · Basic'),
          KV('Thumb Pay per day', rs(s.dailyLimit)),
          KV('Used today', rs(s.usedToday)),
          const KV('Thumb only (no PIN)', 'Up to Rs 5,000'),
          const KV('Thumb + BPay PIN', 'Rs 5,001 – 25,000'),
          KV('Send per day', l2 ? 'Rs 500,000' : 'Rs 25,000'),
          KV('Monthly in/out', l2 ? 'Rs 1,000,000' : 'Rs 50,000'),
          KV('Max balance', l2 ? 'No cap' : 'Rs 200,000'),
        ]),
      ),
      gap12,
      OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Change Thumb Pay limit in the Thumb Pay tab')),
    ]);
  }
}

class PrefsScreen extends StatelessWidget {
  const PrefsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = Wallet.of(context);
    const labels = {'pay': 'Payments and receipts', 'thumb': 'Every Thumb Pay payment', 'recv': 'Money received', 'security': 'Security and login alerts', 'promo': 'Offers and new shops'};
    return Screen(title: 'Notifications', children: [
      BPCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        child: Column(children: [
          for (final e in labels.entries)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(e.value),
              value: s.notifPrefs[e.key] ?? false,
              onChanged: (v) {
                if (e.key == 'thumb' || e.key == 'security') return toast(context, 'This alert keeps you safe and stays on');
                s.setNotifPref(e.key, v);
              },
            ),
        ]),
      ),
      gap8,
      Text('Thumb Pay and security alerts always stay on, so you can freeze quickly if something looks wrong.', style: TextStyle(color: Pal.of(context).mu, fontSize: 12.5)),
    ]);
  }
}

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});
  @override
  Widget build(BuildContext context) {
    const faqs = [
      ('How does Thumb Pay know it is me?', 'Your fingerprint is matched with your NADRA record in under a second. BPay never stores an image of your finger.'),
      ('What if someone forces me to pay?', 'Use your duress finger. The payment looks approved, but BPay is alerted and holds the money.'),
      ('I lost my phone. How do I stop payments?', 'SMS BLOCK to 8800 from your registered number, or call support. Thumb Pay freezes instantly.'),
      ('Why is a PIN asked at some shops?', 'Payments from Rs 5,001 to Rs 25,000 need your thumb and your 4-digit BPay PIN.'),
    ];
    return Screen(title: 'Help and support', children: [
      Row(children: [
        Expanded(child: FilledButton.icon(onPressed: () => push(context, const ChatScreen()), icon: const Icon(Icons.chat_bubble_outline), label: const Text('Chat with us'))),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            onPressed: () => toast(context, 'Call BPay support: 042 111 227 729'),
            icon: const Icon(Icons.call_outlined),
            label: const Text('Call'),
          ),
        ),
      ]),
      gap8,
      Center(child: Text('Support line 042 111 227 729 · 8 AM to 11 PM daily', style: TextStyle(color: Pal.of(context).mu, fontSize: 12.5))),
      const Caps('Frequently asked'),
      BPCard(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Column(children: [
          for (final f in faqs)
            ExpansionTile(
              shape: const Border(),
              title: Text(f.$1, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
              children: [Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 14), child: Text(f.$2, style: TextStyle(color: Pal.of(context).mu, height: 1.5)))],
            ),
        ]),
      ),
    ]);
  }
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final c = TextEditingController();
  @override
  Widget build(BuildContext context) {
    final s = Wallet.of(context);
    final p = Pal.of(context);
    void send() {
      if (c.text.trim().isEmpty) return;
      s.sendChat(c.text.trim());
      c.clear();
    }

    return Scaffold(
      appBar: AppBar(title: const Text('BPay Support'), actions: [Padding(padding: const EdgeInsets.only(right: 16), child: Center(child: Pill.ok(context, 'Online')))]),
      body: ListView(
        reverse: true,
        padding: const EdgeInsets.all(16),
        children: [
          for (final m in s.chat.reversed)
            Align(
              alignment: m['me'] == true ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                constraints: const BoxConstraints(maxWidth: 300),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                decoration: BoxDecoration(
                  color: m['me'] == true ? p.pr : p.sf,
                  border: m['me'] == true ? null : Border.all(color: p.ln),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(m['text'], style: TextStyle(color: m['me'] == true ? p.onPr : p.tx, height: 1.4)),
              ),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(12, 8, 12, 8 + MediaQuery.of(context).viewInsets.bottom),
          child: Row(children: [
            Expanded(child: TextField(controller: c, onSubmitted: (_) => send(), decoration: const InputDecoration(hintText: 'Type a message'))),
            const SizedBox(width: 8),
            IconButton.filled(onPressed: send, icon: const Icon(Icons.send), tooltip: 'Send'),
          ]),
        ),
      ),
    );
  }
}

class ShopMap extends StatelessWidget {
  final double height;
  const ShopMap({super.key, this.height = 300});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Container(
        height: height,
        color: p.sf2,
        child: LayoutBuilder(builder: (_, c) {
          final w = c.maxWidth, h = c.maxHeight;
          return Stack(children: [
            Positioned(left: 0, right: 0, top: h * .4, height: 14, child: Container(color: p.sf)),
            Positioned(top: 0, bottom: 0, left: w * .45, width: 12, child: Container(color: p.sf)),
            Positioned(left: 0, right: 0, top: h * .76, height: 9, child: Container(color: p.sf)),
            Positioned(top: 0, bottom: 0, left: w * .18, width: 8, child: Container(color: p.sf)),
            for (final s in shops)
              Positioned(
                left: w * s.x - 15,
                top: h * s.y - 30,
                child: Tooltip(message: s.name, child: Icon(Icons.location_on, size: 32, color: p.pr)),
              ),
            Positioned(
              left: w * .5 - 9,
              top: h * .55 - 9,
              child: Container(width: 18, height: 18, decoration: BoxDecoration(color: BP.info, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 3))),
            ),
          ]);
        }),
      ),
    );
  }
}

class ShopList extends StatelessWidget {
  const ShopList({super.key});
  @override
  Widget build(BuildContext context) => BPCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        child: Column(children: [
          for (final s in shops)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const IconTile(Icons.storefront_outlined),
              title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('${s.address}\n${s.hours}'),
              isThreeLine: true,
              trailing: Amount(s.distance, size: 13),
            ),
        ]),
      );
}

class ShopsScreen extends StatefulWidget {
  const ShopsScreen({super.key});
  @override
  State<ShopsScreen> createState() => _ShopsScreenState();
}

class _ShopsScreenState extends State<ShopsScreen> {
  String view = 'Map';
  @override
  Widget build(BuildContext context) => Screen(title: 'BPay shops', children: [
        Seg(options: const ['Map', 'List'], value: view, onChanged: (v) => setState(() => view = v)),
        gap12,
        if (view == 'Map') ...[const ShopMap(), gap12],
        const ShopList(),
      ]);
}

class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Screen(title: 'Terms and privacy', children: [
      BPCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Terms of use', style: TextStyle(fontWeight: FontWeight.w800)),
          gap8,
          Text(
              'BPay Wallet is an e-money account. Your balance is held with our Partner Bank. Thumb Pay lets registered BPay shops charge your wallet after your identity is verified with NADRA, within the limits you set. You are responsible for keeping your passcode and BPay PIN secret.',
              style: TextStyle(color: p.mu, height: 1.5)),
        ]),
      ),
      gap12,
      BPCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Privacy', style: TextStyle(fontWeight: FontWeight.w800)),
          gap8,
          Text(
              'We never store images of your fingerprints. Biometric matching is done by NADRA. We keep transaction records as required by law and never sell your data.',
              style: TextStyle(color: p.mu, height: 1.5)),
        ]),
      ),
    ]);
  }
}


/// Version line. Tapping it 7 times opens Developer options (like Android).
class _VersionTapper extends StatefulWidget {
  const _VersionTapper();
  @override
  State<_VersionTapper> createState() => _VersionTapperState();
}

class _VersionTapperState extends State<_VersionTapper> {
  int taps = 0;
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () {
          taps++;
          if (taps >= 7) {
            taps = 0;
            showDeveloperOptions(context);
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Center(child: Text('BPay Wallet · version 1.0.0', style: TextStyle(color: Pal.of(context).mu, fontSize: 12))),
        ),
      );
}
