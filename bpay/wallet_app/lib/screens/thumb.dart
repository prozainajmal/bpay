import 'package:flutter/material.dart';

import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../ui.dart';
import 'more.dart';

Future<void> askFreeze(BuildContext context) async {
  final p = Pal.of(context);
  final ok = await confirmSheet(
    context,
    title: 'Freeze Thumb Pay?',
    body: 'Thumb payments stop instantly at every BPay shop. Your balance stays safe and you can still send money in the app. Unfreezing needs your passcode.',
    ok: 'Freeze now',
    danger: true,
    icon: Icons.ac_unit,
    extra: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: p.sf2, borderRadius: BorderRadius.circular(14)),
      child: const Row(children: [
        Icon(Icons.sms_outlined, size: 18),
        SizedBox(width: 10),
        Expanded(child: Text('No phone? You can also SMS BLOCK to 8800 from your registered number.')),
      ]),
    ),
  );
  if (ok && context.mounted) {
    Wallet.read(context).freeze();
    toast(context, 'Thumb Pay frozen. Payments stopped instantly.');
  }
}

Future<void> askUnfreeze(BuildContext context) async {
  if (await askCode(context, CodeKind.passcode, title: 'Passcode to unfreeze') && context.mounted) {
    Wallet.read(context).unfreeze();
    toast(context, 'Thumb Pay unfrozen');
  }
}

const _hands = [
  ('Left hand', [('L5', 'Little', 46.0), ('L4', 'Ring', 60.0), ('L3', 'Middle', 68.0), ('L2', 'Index', 60.0), ('L1', 'Thumb', 42.0)]),
  ('Right hand', [('R1', 'Thumb', 42.0), ('R2', 'Index', 60.0), ('R3', 'Middle', 68.0), ('R4', 'Ring', 60.0), ('R5', 'Little', 46.0)]),
];
const fingerNames = {'L1': 'Left thumb', 'L2': 'Left index', 'R1': 'Right thumb', 'R2': 'Right index', 'L3': 'Left middle', 'R3': 'Right middle'};

class ThumbTab extends StatefulWidget {
  const ThumbTab({super.key});
  @override
  State<ThumbTab> createState() => _ThumbTabState();
}

class _ThumbTabState extends State<ThumbTab> {
  double? draft;

  @override
  Widget build(BuildContext context) {
    final s = Wallet.of(context);
    final p = Pal.of(context);
    final d = (draft ?? s.dailyLimit.toDouble()).round();
    final frozen = s.frozen;
    final heroBg = frozen ? p.ers : s.thumbLive ? p.prs : p.sf2;
    final heroFg = frozen ? p.er : s.thumbLive ? p.prt : p.tx;
    final title = !s.thumbActive ? 'Thumb Pay is not active yet' : frozen ? 'Thumb Pay is frozen' : s.thumbOn ? 'Thumb Pay is on' : 'Thumb Pay is off';
    final sub = !s.thumbActive
        ? 'Register your thumbs at any BPay shop to start paying.'
        : frozen
            ? 'No shop can charge you by thumb. Unfreeze with your passcode.'
            : s.thumbOn
                ? 'Pay at any BPay shop with your thumb. No card or phone needed.'
                : 'Shops cannot charge you by thumb until you turn it on.';
    final paidAt = <String, Txn>{};
    for (final t in s.txns.where((t) => t.type == TxType.thumb)) {
      paidAt.putIfAbsent(t.title, () => t);
    }

    return SafeArea(
      child: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 100), children: [
        const Text('Thumb Pay', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        gap12,
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: heroBg, borderRadius: BorderRadius.circular(26)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(color: p.sf, shape: BoxShape.circle),
                child: s.thumbLive
                    ? Ripple(size: 76, color: heroFg, child: Icon(Icons.fingerprint, size: 40, color: heroFg))
                    : Icon(frozen ? Icons.ac_unit : Icons.fingerprint, size: 40, color: heroFg),
              ),
              const Spacer(),
              if (s.thumbActive && !frozen)
                Switch(
                  value: s.thumbOn,
                  onChanged: (v) async {
                    if (!v) {
                      final ok = await confirmSheet(context,
                          title: 'Turn off Thumb Pay?',
                          body: 'Shops will not be able to charge you by thumb until you turn it back on. Your fingers stay registered. Worried about fraud? Use Freeze instead.',
                          ok: 'Turn off');
                      if (!ok) return;
                    }
                    s.setThumbOn(v);
                    if (context.mounted) toast(context, v ? 'Thumb Pay turned on' : 'Thumb Pay turned off');
                  },
                ),
            ]),
            gap12,
            Text(title, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: heroFg)),
            const SizedBox(height: 4),
            Text(sub, style: TextStyle(color: heroFg, height: 1.45)),
            if (s.thumbActive && !frozen) ...[
              gap16,
              Row(children: [Text('Used today', style: TextStyle(color: heroFg, fontWeight: FontWeight.w700, fontSize: 12.5)), const Spacer(), Amount('${rs(s.usedToday)} of ${rs(s.dailyLimit)}', size: 12.5, color: heroFg)]),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(value: s.dailyLimit == 0 ? 1 : (s.usedToday / s.dailyLimit).clamp(0, 1), minHeight: 8, backgroundColor: p.sf, color: p.pr),
              ),
              gap16,
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: p.er, foregroundColor: Colors.white),
                onPressed: () => askFreeze(context),
                icon: const Icon(Icons.ac_unit),
                label: const Text('Freeze Thumb Pay'),
              ),
            ],
            if (frozen) ...[
              gap16,
              FilledButton.icon(onPressed: () => askUnfreeze(context), icon: const Icon(Icons.lock_open), label: const Text('Unfreeze (passcode)')),
              gap8,
              Text('No phone? SMS BLOCK to 8800 to freeze, from your registered number.', style: TextStyle(color: heroFg, fontSize: 12.5, fontWeight: FontWeight.w600)),
            ],
          ]),
        ),
        gap12,
        if (!s.thumbActive) ...[
          BPCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Text('Activation status', style: TextStyle(fontWeight: FontWeight.w800)),
              gap12,
              for (final st in [
                ('Not started', 'Account verified with NADRA', true),
                ('Fingers registered', 'At any BPay shop with your CNIC', false),
                ('Limit set', 'Choose a daily limit in the app', false),
                ('Active', 'Pay at any BPay shop', false),
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(children: [
                    CircleAvatar(radius: 12, backgroundColor: st.$3 ? p.pr : p.sf2, child: Icon(st.$3 ? Icons.check : Icons.circle_outlined, size: 14, color: st.$3 ? p.onPr : p.mu)),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(st.$1, style: const TextStyle(fontWeight: FontWeight.w700)), Text(st.$2, style: TextStyle(color: p.mu, fontSize: 12.5))])),
                  ]),
                ),
              Text('Thumbs are registered in person at any BPay shop. Bring your original CNIC. It takes about 5 minutes.', style: TextStyle(color: p.mu, fontSize: 12.5)),
              gap12,
              ListTile(contentPadding: EdgeInsets.zero, leading: const IconTile(Icons.storefront_outlined), title: const Text('Al-Madina General Store'), subtitle: const Text('0.4 km · Open till 11:00 PM')),
              Row(children: [
                Expanded(child: OutlinedButton(onPressed: () => toast(context, 'Visit booked: Al-Madina General Store, Sat 5:00 PM'), child: const Text('Book a visit'))),
                const SizedBox(width: 10),
                Expanded(child: OutlinedButton(onPressed: () => push(context, const ShopsScreen()), child: const Text('All shops'))),
              ]),
            ]),
          ),
          gap12,
        ],
        BPCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [const Text('Registered fingers', style: TextStyle(fontWeight: FontWeight.w800)), const Spacer(), Pill.ok(context, '${s.registeredFingers.length} of 10')]),
            gap16,
            Row(mainAxisAlignment: MainAxisAlignment.spaceAround, crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (final h in _hands)
                Column(children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    for (final f in h.$2)
                      Tooltip(
                        message: f.$2,
                        child: Container(
                          margin: EdgeInsets.only(left: 2.5, right: 2.5, top: f.$2 == 'Thumb' ? 26 : 0),
                          width: 26,
                          height: f.$3,
                          decoration: BoxDecoration(
                            color: s.duress == f.$1 ? p.wa : s.registeredFingers.contains(f.$1) ? p.pr : p.sf2,
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(13), bottom: Radius.circular(8)),
                            border: Border.all(color: f.$1 == 'R1' && s.registeredFingers.contains('R1') ? BP.accent : p.ln, width: f.$1 == 'R1' ? 3 : 1.5),
                          ),
                        ),
                      ),
                  ]),
                  Container(width: 140, height: 40, decoration: BoxDecoration(color: p.sf2, borderRadius: BorderRadius.circular(22), border: Border.all(color: p.ln))),
                  const SizedBox(height: 6),
                  Text(h.$1, style: TextStyle(color: p.mu, fontSize: 12.5, fontWeight: FontWeight.w700)),
                ]),
            ]),
            gap12,
            Wrap(spacing: 14, runSpacing: 6, children: [
              _legend(p.pr, 'Registered'),
              _legend(BP.accent, 'Default (right thumb)'),
              _legend(p.wa, 'Duress'),
            ]),
            gap8,
            Text('To add or remove fingers, visit any BPay shop with your CNIC.', style: TextStyle(color: p.mu, fontSize: 12.5)),
          ]),
        ),
        gap12,
        BPCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              IconTile(Icons.shield_outlined, bg: p.was, fg: p.wa),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Duress finger', style: TextStyle(fontWeight: FontWeight.w700)), Text('Optional · ${s.duress == null ? 'not set' : '${fingerNames[s.duress]} set'}', style: TextStyle(color: p.mu, fontSize: 12.5))])),
            ]),
            gap12,
            const Text('If someone forces you to pay, use this finger. The payment looks approved to them, but BPay is silently alerted, holds the money and contacts you safely.', style: TextStyle(height: 1.5)),
            gap12,
            Wrap(children: [
              ChipButton('None', selected: s.duress == null, onTap: () => s.setDuress(null)),
              for (final f in s.registeredFingers.where((f) => f != 'R1'))
                ChipButton(fingerNames[f] ?? f, selected: s.duress == f, onTap: () {
                  s.setDuress(f);
                  toast(context, 'Duress finger set: ${fingerNames[f]}');
                }),
            ]),
          ]),
        ),
        gap12,
        BPCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [const Text('Daily limit', style: TextStyle(fontWeight: FontWeight.w800)), const Spacer(), Amount(rs(d), size: 18)]),
            Slider(
              value: d.toDouble(),
              min: 0,
              max: thumbPayCap.toDouble(),
              divisions: thumbPayCap ~/ 500,
              label: rs(d),
              onChanged: (v) => setState(() => draft = v),
            ),
            Row(children: [Text('Rs 0', style: TextStyle(color: p.mu, fontSize: 12)), const Spacer(), Text('Rs 25,000 max', style: TextStyle(color: p.mu, fontSize: 12))]),
            gap8,
            Wrap(children: [for (final v in [5000, 10000, 25000]) ChipButton(rs(v), selected: d == v, onTap: () => setState(() => draft = v.toDouble()))]),
            Text(d > s.dailyLimit ? 'Raising your limit needs your passcode.' : d < s.dailyLimit ? 'Lowering takes effect immediately.' : 'This is your current daily limit.',
                style: TextStyle(color: p.mu, fontSize: 12.5)),
            if (d != s.dailyLimit) ...[
              gap12,
              FilledButton(
                onPressed: () async {
                  if (d > s.dailyLimit && !await askCode(context, CodeKind.passcode)) return;
                  s.setLimit(d);
                  setState(() => draft = null);
                  if (context.mounted) toast(context, 'Daily limit set to ${rs(d)}');
                },
                child: const Text('Save limit'),
              ),
            ],
          ]),
        ),
        gap12,
        BPCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Text('Pay from', style: TextStyle(fontWeight: FontWeight.w800)),
            gap12,
            Seg(
                options: const ['Main Wallet', 'Savings Pot'],
                value: s.payFrom,
                onChanged: (v) {
                  s.setPayFrom(v);
                  toast(context, 'Thumb Pay now pays from $v');
                }),
            gap8,
            Text('Main Wallet ${rs(s.balance)} · Savings Pot ${rs(s.pot)}', style: TextStyle(color: p.mu, fontSize: 12.5)),
          ]),
        ),
        gap12,
        BPCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              const IconTile(Icons.key_outlined),
              const SizedBox(width: 12),
              const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('BPay PIN', style: TextStyle(fontWeight: FontWeight.w700)), Text('4 digits · set')])),
              TextButton(onPressed: () => push(context, const PinScreen()), child: const Text('Manage')),
            ]),
            gap12,
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: p.sf2, borderRadius: BorderRadius.circular(14)),
              child: Column(children: [
                const KV('Up to Rs 5,000', 'Thumb only'),
                const KV('Rs 5,001 – Rs 25,000', 'Thumb + BPay PIN'),
                KV('Above Rs 25,000', 'Not allowed', vColor: p.er),
              ]),
            ),
          ]),
        ),
        gap12,
        BPCard(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Where you paid by thumb', style: TextStyle(fontWeight: FontWeight.w800)),
            if (paidAt.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text('No thumb payments yet.', style: TextStyle(color: p.mu))),
            for (final t in paidAt.values)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const IconTile(Icons.storefront_outlined),
                title: Text(t.title),
                subtitle: Text('${t.city} · last paid ${fmtDateTime(t.at)}'),
              ),
          ]),
        ),
        gap12,
        BPCard(
          color: p.infs,
          border: Colors.transparent,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [Icon(Icons.shield_outlined, color: p.inf), const SizedBox(width: 8), Text('Security tips', style: TextStyle(fontWeight: FontWeight.w800, color: p.inf))]),
            gap8,
            const Text('Check the amount on the POS screen before you place your thumb. BPay staff will never ask for your PIN or passcode. Keep your daily limit close to what you spend. Freeze instantly if anything looks wrong.', style: TextStyle(height: 1.5)),
          ]),
        ),
      ]),
    );
  }

  Widget _legend(Color c, String t) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(4))),
        const SizedBox(width: 6),
        Text(t, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
      ]);
}

class PinScreen extends StatelessWidget {
  const PinScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = Wallet.of(context);
    final p = Pal.of(context);
    Future<void> change(bool viaOtp) async {
      final ok = await askCode(context, viaOtp ? CodeKind.otp : CodeKind.pin, title: viaOtp ? 'Verify with OTP' : 'Enter your current PIN');
      if (!ok || !context.mounted) return;
      final n = await askNewCode(context, length: 4, title: 'Choose a new BPay PIN');
      if (n == null || !context.mounted) return;
      s.setPin(n);
      toast(context, 'BPay PIN updated. Use it on your next payment above Rs 5,000.');
    }

    return Screen(title: 'BPay PIN', children: [
      BPCard(
        color: p.prs,
        border: Colors.transparent,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('When is my PIN asked?', style: TextStyle(fontWeight: FontWeight.w800, color: p.prt)),
          gap8,
          Text('On the BPay terminal, after your thumb, for any payment from Rs 5,001 to Rs 25,000. Up to Rs 5,000 your thumb is enough. The app also asks for it to confirm transfers.',
              style: TextStyle(color: p.prt, height: 1.5)),
        ]),
      ),
      gap12,
      BPCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        child: Column(children: [
          ListTile(contentPadding: EdgeInsets.zero, leading: const IconTile(Icons.edit_outlined), title: const Text('Change PIN'), subtitle: const Text('Needs your current PIN'), trailing: const Icon(Icons.chevron_right), onTap: () => change(false)),
          ListTile(contentPadding: EdgeInsets.zero, leading: const IconTile(Icons.restart_alt), title: const Text('Forgot PIN? Reset with OTP'), subtitle: Text('Code sent to +92 ${s.phone}'), trailing: const Icon(Icons.chevron_right), onTap: () => change(true)),
        ]),
      ),
      gap12,
      Text('Never share your PIN. Shopkeepers and BPay staff will never ask for it.', style: TextStyle(color: p.mu, fontSize: 12.5)),
    ]);
  }
}
