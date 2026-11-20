import 'dart:math';

import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';
import '../ui.dart';
import 'money.dart';
import 'thumb.dart';

const _filters = {
  'All': <TxType>[],
  'Thumb Pay': [TxType.thumb],
  'Sent': [TxType.sent],
  'Received': [TxType.recv],
  'Top-ups': [TxType.topup],
  'Bills': [TxType.bill, TxType.load],
  'Withdrawals': [TxType.wd],
};

class ActivityTab extends StatefulWidget {
  const ActivityTab({super.key});
  @override
  State<ActivityTab> createState() => _ActivityTabState();
}

class _ActivityTabState extends State<ActivityTab> {
  String filter = 'All';
  final q = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final s = Wallet.of(context);
    final p = Pal.of(context);
    final types = _filters[filter]!;
    final query = q.text.toLowerCase();
    final list = s.txns.where((t) => (types.isEmpty || types.contains(t.type)) && (query.isEmpty || t.title.toLowerCase().contains(query) || t.ref.toLowerCase().contains(query))).toList();
    final groups = <String, List<Txn>>{};
    for (final t in list) {
      groups.putIfAbsent(dayLabel(t.at), () => []).add(t);
    }
    return SafeArea(
      child: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 100), children: [
        Row(children: [
          const Expanded(child: Text('Activity', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800))),
          IconButton.filledTonal(tooltip: 'Spending insights', onPressed: () => push(context, const InsightsScreen()), icon: const Icon(Icons.pie_chart_outline)),
          const SizedBox(width: 6),
          IconButton.filledTonal(tooltip: 'Monthly statement', onPressed: () => push(context, const StatementScreen()), icon: const Icon(Icons.description_outlined)),
        ]),
        gap12,
        TextField(controller: q, onChanged: (_) => setState(() {}), decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search name, shop or reference')),
        gap12,
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [for (final f in _filters.keys) ChipButton(f, selected: filter == f, onTap: () => setState(() => filter = f))]),
        ),
        if (groups.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 48),
            child: Column(children: [
              IconTile(Icons.search, size: 56, bg: p.prs),
              gap12,
              const Text('No transactions match', style: TextStyle(fontWeight: FontWeight.w800)),
              Text('Try another filter or search.', style: TextStyle(color: p.mu)),
            ]),
          ),
        for (final g in groups.entries) ...[
          Caps(g.key),
          BPCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            child: Column(children: [for (final t in g.value) TxnTile(t, showDate: false, onTap: () => push(context, TxnDetailScreen(id: t.id)))]),
          ),
          gap8,
        ],
      ]),
    );
  }
}

class TxnDetailScreen extends StatelessWidget {
  final String id;
  const TxnDetailScreen({super.key, required this.id});

  @override
  Widget build(BuildContext context) {
    final s = Wallet.of(context);
    final p = Pal.of(context);
    final t = s.txnById(id);
    if (t == null) return const Screen(title: 'Transaction', children: [Text('Not found')]);
    final thumb = t.type == TxType.thumb;
    final steps = thumb
        ? ['Thumb placed on terminal ${t.terminal}', 'Liveness check passed', 'Identity matched with NADRA · 780 ms', 'Wallet debited', 'Merchant credited']
        : ['Payment started', 'Verified', 'Processed', 'Completed'];
    final statusPill = t.status == 'Completed' ? Pill.ok(context, t.status) : t.status == 'Disputed' ? Pill.warn(context, t.status) : Pill.err(context, t.status);
    return Screen(title: 'Transaction', children: [
      Center(
        child: Column(children: [
          IconTile(txIcon(t.type), strong: thumb, size: 60),
          gap12,
          Text(t.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          Amount(signedRs(t.amount), size: 36, color: t.amount > 0 ? p.ok : null),
          gap8,
          statusPill,
        ]),
      ),
      gap16,
      BPCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Column(children: [
          KV('Date', fmtDateTime(t.at)),
          KV('Method', t.method),
          KV('Account', t.account),
          KV('Location', t.city),
          if (t.terminal.isNotEmpty) KV('Terminal', t.terminal),
          if (t.purpose.isNotEmpty) KV('Purpose', t.purpose),
          KV('Details', t.sub),
          KV('Reference', t.ref),
        ]),
      ),
      gap12,
      BPCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Status', style: TextStyle(fontWeight: FontWeight.w800)),
          gap8,
          for (final st in steps)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(children: [
                CircleAvatar(radius: 11, backgroundColor: p.pr, child: Icon(Icons.check, size: 13, color: p.onPr)),
                const SizedBox(width: 12),
                Expanded(child: Text(st, style: const TextStyle(fontWeight: FontWeight.w600))),
              ]),
            ),
        ]),
      ),
      gap16,
      Row(children: [
        Expanded(child: OutlinedButton.icon(onPressed: () => shareReceipt(context, t), icon: const Icon(Icons.ios_share, size: 18), label: const Text('Share receipt'))),
        if (t.amount < 0) ...[
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: p.er),
              onPressed: t.status == 'Disputed' ? null : () => push(context, DisputeScreen(id: t.id)),
              icon: const Icon(Icons.flag_outlined, size: 18),
              label: Text(t.status == 'Disputed' ? 'Reported' : 'Report a problem'),
            ),
          ),
        ],
      ]),
    ]);
  }
}

class DisputeScreen extends StatefulWidget {
  final String id;
  const DisputeScreen({super.key, required this.id});
  @override
  State<DisputeScreen> createState() => _DisputeScreenState();
}

class _DisputeScreenState extends State<DisputeScreen> {
  static const reasons = ["I didn't make this payment", 'I was charged the wrong amount', 'I was charged twice', 'Goods or service not received', 'Something else'];
  String? reason;
  final note = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final s = Wallet.of(context);
    final p = Pal.of(context);
    final t = s.txnById(widget.id)!;
    return Screen(
      title: 'Report a problem',
      bottom: FilledButton(
        onPressed: reason == null
            ? null
            : () {
                final id = s.openDispute(t, reason!, note.text);
                Navigator.pop(context);
                toast(context, 'Case $id opened. We will reply within 2 working days.');
              },
        child: const Text('Submit report'),
      ),
      children: [
        BPCard(
          child: Row(children: [
            IconTile(txIcon(t.type), strong: t.type == TxType.thumb),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(t.title, style: const TextStyle(fontWeight: FontWeight.w700)), Text('${fmtDateTime(t.at)} · ${t.ref}', style: TextStyle(color: p.mu, fontSize: 12.5))])),
            Amount(signedRs(t.amount)),
          ]),
        ),
        gap16,
        const Text('What went wrong?', style: TextStyle(fontWeight: FontWeight.w800)),
        gap8,
        RadioGroup<String>(
          groupValue: reason,
          onChanged: (v) => setState(() => reason = v),
          child: Column(children: [for (final r in reasons) RadioListTile<String>(value: r, title: Text(r), contentPadding: EdgeInsets.zero)]),
        ),
        if (reason == reasons.first)
          BPCard(
            color: p.ers,
            border: p.er,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [Icon(Icons.warning_amber_rounded, color: p.er), const SizedBox(width: 8), Text('Protect your account now', style: TextStyle(color: p.er, fontWeight: FontWeight.w800))]),
              gap8,
              const Text('If you did not make this payment, freeze Thumb Pay immediately so no one can pay with your thumb while we investigate.'),
              gap12,
              s.frozen
                  ? Align(alignment: Alignment.centerLeft, child: Pill.err(context, 'Thumb Pay is frozen'))
                  : FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: p.er, foregroundColor: Colors.white),
                      onPressed: () => askFreeze(context),
                      icon: const Icon(Icons.ac_unit),
                      label: const Text('Freeze Thumb Pay now'),
                    ),
            ]),
          ),
        gap12,
        TextField(controller: note, maxLines: 3, decoration: const InputDecoration(labelText: 'Tell us more (optional)')),
      ],
    );
  }
}

class StatementScreen extends StatefulWidget {
  const StatementScreen({super.key});
  @override
  State<StatementScreen> createState() => _StatementScreenState();
}

class _StatementScreenState extends State<StatementScreen> {
  late DateTime month = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  Widget build(BuildContext context) {
    final s = Wallet.of(context);
    final p = Pal.of(context);
    final months = [for (var i = 2; i >= 0; i--) DateTime(DateTime.now().year, DateTime.now().month - i)];
    final rows = s.txns.where((t) => t.at.year == month.year && t.at.month == month.month && t.type != TxType.pot).toList();
    final inn = rows.where((t) => t.amount > 0).fold(0, (a, t) => a + t.amount);
    final out = rows.where((t) => t.amount < 0).fold(0, (a, t) => a - t.amount);
    return Screen(title: 'Monthly statement', children: [
      Wrap(children: [for (final m in months) ChipButton(monthLabel(m), selected: m == month, onTap: () => setState(() => month = m))]),
      Row(children: [
        Expanded(child: BPCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Money in', style: TextStyle(color: p.mu)), Amount(rs(inn), size: 18, color: p.ok)]))),
        const SizedBox(width: 10),
        Expanded(child: BPCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Money out', style: TextStyle(color: p.mu)), Amount(rs(out), size: 18)]))),
      ]),
      gap12,
      BPCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [Text('BPay', style: TextStyle(fontWeight: FontWeight.w800, color: p.pr, fontSize: 18)), const Spacer(), Text('Statement · ${monthLabel(month)}', style: TextStyle(color: p.mu))]),
          gap8,
          Text('${s.name}\nRaast ID +92 ${s.phone} · CNIC ${s.cnic.substring(0, 5)}-•••••••-${s.cnic.substring(s.cnic.length - 1)}', style: const TextStyle(fontSize: 12.5, height: 1.5)),
          gap12,
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: p.sf2, borderRadius: BorderRadius.circular(12)),
            child: Row(children: [const Text('Net for the month'), const Spacer(), Amount(signedRs(inn - out))]),
          ),
          gap8,
          if (rows.isEmpty) Padding(padding: const EdgeInsets.all(12), child: Text('No transactions in ${monthLabel(month)}.', style: TextStyle(color: p.mu))),
          for (final t in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(children: [
                SizedBox(width: 56, child: Text('${t.at.day} ${monthLabel(t.at).split(' ').first}', style: TextStyle(color: p.mu, fontSize: 12))),
                Expanded(child: Text(t.title, style: const TextStyle(fontSize: 13))),
                Amount(signedRs(t.amount), size: 13, color: t.amount > 0 ? p.ok : null),
              ]),
            ),
        ]),
      ),
      gap12,
      FilledButton.icon(onPressed: () => toast(context, 'Statement for ${monthLabel(month)} saved as PDF'), icon: const Icon(Icons.download), label: const Text('Download PDF')),
    ]);
  }
}

class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = Wallet.of(context);
    final p = Pal.of(context);
    final now = DateTime.now();
    final prev = DateTime(now.year, now.month - 1);
    bool inMonth(Txn t, DateTime m) => t.at.year == m.year && t.at.month == m.month;
    final cats = <String, int>{};
    for (final t in s.txns.where((t) => t.amount < 0 && t.type != TxType.pot && inMonth(t, now))) {
      cats[t.category] = (cats[t.category] ?? 0) - t.amount;
    }
    final total = cats.values.fold(0, (a, b) => a + b);
    final last = s.txns.where((t) => t.amount < 0 && t.type != TxType.pot && inMonth(t, prev)).fold(0, (a, t) => a - t.amount);
    const colors = [Color(0xFF0A6B5C), Color(0xFF2FB89E), Color(0xFFC8A24A), Color(0xFF7C8A85), Color(0xFF5B7FD6), Color(0xFFB7791F)];
    final entries = cats.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final change = last == 0 ? null : ((total - last) / last * 100).round();
    return Screen(title: 'Spending insights', children: [
      BPCard(
        child: Column(children: [
          Row(children: [
            Text('${monthLabel(now)} spending', style: const TextStyle(fontWeight: FontWeight.w800)),
            const Spacer(),
            if (change != null) (change > 0 ? Pill.warn(context, 'Up $change% vs last month') : Pill.ok(context, 'Down ${change.abs()}% vs last month')) else Pill.muted(context, 'No data last month'),
          ]),
          gap16,
          SizedBox(
            width: 200,
            height: 200,
            child: Stack(alignment: Alignment.center, children: [
              CustomPaint(size: const Size(200, 200), painter: _Donut([for (var i = 0; i < entries.length; i++) (entries[i].value / max(total, 1), colors[i % colors.length])], p.sf2)),
              Column(mainAxisSize: MainAxisSize.min, children: [Text('Spent', style: TextStyle(color: p.mu)), Amount(rs(total), size: 20)]),
            ]),
          ),
          gap16,
          for (var i = 0; i < entries.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(children: [
                Container(width: 10, height: 10, decoration: BoxDecoration(color: colors[i % colors.length], borderRadius: BorderRadius.circular(3))),
                const SizedBox(width: 8),
                Expanded(child: Text(entries[i].key)),
                Amount('${rs(entries[i].value)} · ${(entries[i].value / max(total, 1) * 100).round()}%', size: 13),
              ]),
            ),
          if (entries.isEmpty) Text('No spending this month yet.', style: TextStyle(color: p.mu)),
        ]),
      ),
      gap12,
      BPCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Month over month', style: TextStyle(fontWeight: FontWeight.w800)),
          gap12,
          SizedBox(
            height: 120,
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (final m in [(monthLabel(prev).split(' ').first, last), ('${monthLabel(now).split(' ').first} (so far)', total)])
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                      Amount(rs(m.$2), size: 12),
                      const SizedBox(height: 4),
                      Container(height: 80 * (m.$2 / max(max(last, total), 1)) + 4, decoration: BoxDecoration(color: m.$2 == total ? p.pr : p.prs, borderRadius: const BorderRadius.vertical(top: Radius.circular(8)))),
                      const SizedBox(height: 4),
                      Text(m.$1, style: TextStyle(color: p.mu, fontSize: 12)),
                    ]),
                  ),
                ),
            ]),
          ),
        ]),
      ),
    ]);
  }
}

class _Donut extends CustomPainter {
  final List<(double, Color)> parts;
  final Color track;
  _Donut(this.parts, this.track);
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(14, 14, size.width - 28, size.height - 28);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 26;
    canvas.drawArc(rect, 0, pi * 2, false, paint..color = track);
    var start = -pi / 2;
    for (final pt in parts) {
      final sweep = pt.$1 * pi * 2;
      canvas.drawArc(rect, start, max(sweep - .02, 0), false, paint..color = pt.$2);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _Donut old) => true;
}

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = Wallet.of(context);
    final p = Pal.of(context);
    return Screen(
      title: 'Notifications',
      actions: [TextButton(onPressed: s.markAllRead, child: const Text('Mark all read'))],
      children: [
        if (s.notifs.isEmpty) Padding(padding: const EdgeInsets.all(32), child: Text('No notifications.', textAlign: TextAlign.center, style: TextStyle(color: p.mu))),
        for (final n in s.notifs)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: BPCard(
              color: n.unread ? p.prs : null,
              onTap: () {
                s.markRead(n);
                if (n.kind == 'thumb' && !s.frozen && s.thumbActive) {
                  askFreeze(context);
                } else if (n.txnId != null && s.txnById(n.txnId) != null) {
                  push(context, TxnDetailScreen(id: n.txnId!));
                }
              },
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                IconTile(n.kind == 'security' ? Icons.shield_outlined : n.kind == 'thumb' ? Icons.fingerprint : n.kind == 'promo' ? Icons.location_on_outlined : Icons.notifications_none, strong: true, size: 38),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text(n.title, style: const TextStyle(fontWeight: FontWeight.w700))),
                      if (n.unread) Container(width: 8, height: 8, decoration: BoxDecoration(color: p.er, shape: BoxShape.circle)),
                    ]),
                    Text(n.body, style: TextStyle(color: p.mu, fontSize: 13, height: 1.4)),
                    const SizedBox(height: 4),
                    Text('${dayLabel(n.at)}, ${fmtTime(n.at)}', style: TextStyle(color: p.mu, fontSize: 11.5)),
                  ]),
                ),
              ]),
            ),
          ),
      ],
    );
  }
}
