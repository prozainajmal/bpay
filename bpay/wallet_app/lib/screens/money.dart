import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models.dart';
import '../theme.dart';
import '../ui.dart';
import 'more.dart';

enum FlowType { send, sendBank, withdraw, card, load, bill, potAdd, potMove }

/// Everything needed to move money; filled in step by step.
class MoneyFlow {
  final FlowType type;
  final String title;
  final String to;
  final String detail;
  final String initials;
  int amount;
  String purpose = 'Family support';
  BankAcct? bank;
  Biller? biller;
  String network = '';
  MoneyFlow({required this.type, required this.title, required this.to, required this.detail, this.initials = '', this.amount = 0});

  bool get isOut => type != FlowType.card && type != FlowType.potMove;
  bool get hasPurpose => type == FlowType.send || type == FlowType.sendBank;
}

// ---------------- Top up ----------------

Future<void> showTopUpSheet(BuildContext context) => showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        Widget opt(IconData i, String t, String sub, Widget page) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: IconTile(i),
              title: Text(t, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(sub),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.pop(ctx);
                push(context, page);
              },
            );
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Add money', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              gap8,
              opt(Icons.account_balance_outlined, 'From any bank app via Raast', 'Free · arrives instantly', const RaastScreen()),
              opt(Icons.credit_card, 'Debit card', 'Any local debit card · OTP secured', const CardTopUpScreen()),
              opt(Icons.payments_outlined, 'Cash at a BPay shop', 'Show a code to the shopkeeper', const CashScreen()),
            ]),
          ),
        );
      },
    );

class RaastScreen extends StatelessWidget {
  const RaastScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = Wallet.of(context);
    final p = Pal.of(context);
    Widget copyRow(String label, String value) => Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: TextStyle(color: p.mu, fontSize: 12.5)),
              Amount(value),
            ]),
          ),
          IconButton.filledTonal(
            tooltip: 'Copy $label',
            onPressed: () {
              Clipboard.setData(ClipboardData(text: value));
              toast(context, '$label copied');
            },
            icon: const Icon(Icons.copy, size: 18),
          ),
        ]);
    final d = s.phone.replaceAll(' ', '');
    return Screen(title: 'Top up via Raast', children: [
      BPCard(
        child: Column(children: [
          copyRow('Your BPay IBAN', 'PK58 BPAY 0003 ${d.substring(0, 4)} ${d.substring(4, 8)} ${d.substring(8)}01'),
          const Divider(height: 24),
          copyRow('Raast ID', '+92 ${s.phone}'),
          const Divider(height: 24),
          KV('Account title', s.name.toUpperCase()),
        ]),
      ),
      gap12,
      BPCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('How to add money', style: TextStyle(fontWeight: FontWeight.w800)),
          for (final st in [
            'Open any bank app and choose Raast or "Send to IBAN".',
            'Paste your Raast ID or BPay IBAN and enter the amount.',
            'Money arrives in seconds. We will notify you.',
          ].indexed)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                CircleAvatar(radius: 12, backgroundColor: p.prs, child: Text('${st.$1 + 1}', style: TextStyle(fontSize: 12, color: p.prt, fontWeight: FontWeight.w800))),
                const SizedBox(width: 10),
                Expanded(child: Text(st.$2)),
              ]),
            ),
        ]),
      ),
    ]);
  }
}

class IncomingTransferDialog extends StatefulWidget {
  const IncomingTransferDialog({super.key});
  @override
  State<IncomingTransferDialog> createState() => _IncomingTransferDialogState();
}

class _IncomingTransferDialogState extends State<IncomingTransferDialog> {
  final amt = TextEditingController(text: '5,000');
  final from = TextEditingController(text: 'Partner Bank');
  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Incoming Raast transfer'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: amt, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Amount (Rs)')),
          gap12,
          TextField(controller: from, decoration: const InputDecoration(labelText: 'From bank')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              final a = parseAmount(amt.text);
              if (a <= 0) return;
              Wallet.read(context).topUp(method: 'raast', detail: 'From ${from.text.trim().isEmpty ? 'a bank' : from.text.trim()}', amount: a);
              Navigator.pop(context);
            },
            child: const Text('Credit wallet'),
          ),
        ],
      );
}

class CardTopUpScreen extends StatefulWidget {
  const CardTopUpScreen({super.key});
  @override
  State<CardTopUpScreen> createState() => _CardTopUpScreenState();
}

class _CardTopUpScreenState extends State<CardTopUpScreen> {
  final card = TextEditingController(text: '4123 4567 8901 2345');
  final exp = TextEditingController(text: '09/28');
  final cvv = TextEditingController();
  final amt = TextEditingController();
  String? err;

  @override
  Widget build(BuildContext context) {
    final s = Wallet.of(context);
    final digits = card.text.replaceAll(RegExp(r'\D'), '');
    final last4 = digits.length >= 4 ? digits.substring(digits.length - 4) : '0000';
    return Screen(
      title: 'Top up by debit card',
      bottom: FilledButton(
        onPressed: () {
          final a = parseAmount(amt.text);
          if (digits.length != 16) return setState(() => err = 'Enter the 16-digit card number');
          if (!RegExp(r'^\d\d/\d\d$').hasMatch(exp.text)) return setState(() => err = 'Expiry must be MM/YY');
          if (cvv.text.length != 3) return setState(() => err = 'Enter the 3-digit CVV');
          if (a < 100) return setState(() => err = 'Minimum top-up is Rs 100');
          if (a > 100000) return setState(() => err = 'Maximum card top-up is Rs 100,000');
          setState(() => err = null);
          push(context, ReviewScreen(flow: MoneyFlow(type: FlowType.card, title: 'Top up by card', to: 'Main Wallet', detail: 'Debit card •••• $last4', amount: a)));
        },
        child: const Text('Continue'),
      ),
      children: [
        Container(
          height: 190,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: const Color(0xFF1F2A27), borderRadius: BorderRadius.circular(22)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Row(children: [Text('Debit card', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)), Spacer(), Icon(Icons.contactless_outlined, color: Colors.white)]),
            const Spacer(),
            Amount('•••• •••• •••• $last4', size: 21, color: Colors.white),
            const Spacer(),
            Row(children: [
              Text(s.name.toUpperCase(), style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
              const Spacer(),
              Text('EXP ${exp.text}', style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
            ]),
          ]),
        ),
        gap16,
        TextField(controller: card, keyboardType: TextInputType.number, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'Card number')),
        gap12,
        Row(children: [
          Expanded(child: TextField(controller: exp, onChanged: (_) => setState(() {}), decoration: const InputDecoration(labelText: 'Expiry', hintText: 'MM/YY'))),
          const SizedBox(width: 12),
          Expanded(child: TextField(controller: cvv, obscureText: true, keyboardType: TextInputType.number, maxLength: 3, decoration: const InputDecoration(labelText: 'CVV', counterText: ''))),
        ]),
        gap12,
        TextField(controller: amt, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Amount (Rs)')),
        if (err != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(err!, style: TextStyle(color: Pal.of(context).er, fontWeight: FontWeight.w700))),
        gap12,
        Text('Your bank will send an OTP to confirm.', style: TextStyle(color: Pal.of(context).mu, fontSize: 12.5)),
      ],
    );
  }
}

class CashScreen extends StatelessWidget {
  const CashScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Screen(title: 'Cash at a BPay shop', children: [
      BPCard(
        color: p.prs,
        border: Colors.transparent,
        child: Column(children: [
          Text('Show this code to the shopkeeper', style: TextStyle(color: p.prt)),
          gap8,
          Amount('482 913', size: 38, color: p.prt),
          gap8,
          Text('Valid for 30 minutes · any amount up to Rs 25,000', style: TextStyle(color: p.prt, fontSize: 12.5)),
        ]),
      ),
      gap12,
      const ShopMap(height: 180),
      gap12,
      const ShopList(),
    ]);
  }
}

class CashDepositDialog extends StatefulWidget {
  const CashDepositDialog({super.key});
  @override
  State<CashDepositDialog> createState() => _CashDepositDialogState();
}

class _CashDepositDialogState extends State<CashDepositDialog> {
  final amt = TextEditingController(text: '2,000');
  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Cash deposit at Al-Madina General Store'),
        content: TextField(controller: amt, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Cash handed over (Rs)')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              final a = parseAmount(amt.text);
              if (a <= 0 || a > 25000) return;
              Wallet.read(context).topUp(method: 'cash', detail: 'Cash at Al-Madina General Store', amount: a);
              Navigator.pop(context);
            },
            child: const Text('Deposit'),
          ),
        ],
      );
}

// ---------------- Send ----------------

class SendScreen extends StatefulWidget {
  const SendScreen({super.key});
  @override
  State<SendScreen> createState() => _SendScreenState();
}

class _SendScreenState extends State<SendScreen> {
  String mode = 'BPay user';
  final q = TextEditingController();
  final iban = TextEditingController();
  String? fetched;
  String? err;

  void _toContact(Contact c) => push(context, AmountScreen(flow: MoneyFlow(type: FlowType.send, title: 'Send money', to: c.name, detail: 'BPay · ${c.phone}', initials: c.initials)));

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final query = q.text.toLowerCase().replaceAll(' ', '');
    final list = contacts.where((c) => query.isEmpty || c.name.toLowerCase().replaceAll(' ', '').contains(query) || c.phone.replaceAll(' ', '').contains(query)).toList();
    final digits = q.text.replaceAll(RegExp(r'\D'), '');
    return Screen(title: 'Send money', children: [
      Seg(options: const ['BPay user', 'Any bank (Raast)'], value: mode, onChanged: (v) => setState(() => mode = v)),
      gap16,
      if (mode == 'BPay user') ...[
        TextField(controller: q, onChanged: (_) => setState(() {}), decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Name or mobile number')),
        gap16,
        const Caps('Recent'),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          for (final c in contacts)
            InkWell(
              onTap: () => _toContact(c),
              child: Column(children: [Avatar(c.initials, size: 54), const SizedBox(height: 6), Text(c.name.split(' ').first, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700))]),
            )
        ]),
        gap16,
        const Caps('BPay contacts'),
        BPCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Column(children: [
            for (final c in list)
              ListTile(contentPadding: EdgeInsets.zero, leading: Avatar(c.initials), title: Text(c.name), subtitle: Text(c.phone), trailing: const Icon(Icons.chevron_right), onTap: () => _toContact(c)),
            if (list.isEmpty && digits.length == 10)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Avatar('+'),
                title: Text('Send to +92 ${digits.substring(0, 3)} ${digits.substring(3)}'),
                subtitle: const Text('BPay user'),
                onTap: () => push(context, AmountScreen(flow: MoneyFlow(type: FlowType.send, title: 'Send money', to: '+92 ${digits.substring(0, 3)} ${digits.substring(3)}', detail: 'BPay · mobile number', initials: '+'))),
              ),
            if (list.isEmpty && digits.length != 10) Padding(padding: const EdgeInsets.all(12), child: Text('No contact found. Type a 10-digit mobile number.', style: TextStyle(color: p.mu))),
          ]),
        ),
      ] else ...[
        TextField(
          controller: iban,
          onChanged: (_) => setState(() => fetched = null),
          decoration: InputDecoration(labelText: 'IBAN or Raast ID', hintText: 'PK.. or 03xx xxxxxxx', errorText: err),
        ),
        gap12,
        if (fetched == null)
          FilledButton(
            onPressed: () {
              final x = iban.text.replaceAll(' ', '').toUpperCase();
              final isIban = RegExp(r'^PK\d{2}[A-Z0-9]{20}$').hasMatch(x);
              final isRaast = RegExp(r'^0?3\d{9}$').hasMatch(x);
              if (!isIban && !isRaast) return setState(() => err = 'Enter a 24-character IBAN or an 11-digit Raast ID');
              setState(() {
                err = null;
                fetched = 'AYESHA SIDDIQUI';
              });
            },
            child: const Text('Fetch account title'),
          )
        else ...[
          BPCard(
            color: p.oks,
            border: Colors.transparent,
            child: Row(children: [
              const Avatar('AS'),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Account title', style: TextStyle(color: p.mu, fontSize: 12.5)), Text(fetched!, style: const TextStyle(fontWeight: FontWeight.w800))])),
              Icon(Icons.check_circle, color: p.ok),
            ]),
          ),
          gap12,
          FilledButton(
            onPressed: () {
              final x = iban.text.replaceAll(' ', '').toUpperCase();
              final masked = x.length > 12 ? '${x.substring(0, 4)} •••• ${x.substring(x.length - 4)}' : x;
              push(context, AmountScreen(flow: MoneyFlow(type: FlowType.sendBank, title: 'Send to bank', to: 'Ayesha Siddiqui', detail: 'Raast · $masked', initials: 'AS')));
            },
            child: const Text('Continue'),
          ),
        ],
        gap12,
        Text('Raast transfers to any bank in Pakistan are free and arrive in seconds.', style: TextStyle(color: p.mu, fontSize: 12.5)),
      ],
    ]);
  }
}

// ---------------- Generic amount → review → receipt ----------------

class AmountScreen extends StatefulWidget {
  final MoneyFlow flow;
  const AmountScreen({super.key, required this.flow});
  @override
  State<AmountScreen> createState() => _AmountScreenState();
}

class _AmountScreenState extends State<AmountScreen> {
  final amt = TextEditingController();
  String? err;
  static const purposes = ['Family support', 'Rent', 'Shopping', 'Bill sharing', 'Business payment', 'Gift', 'Other'];

  void _next() {
    final s = Wallet.read(context);
    final f = widget.flow;
    final a = parseAmount(amt.text);
    final e = f.type == FlowType.potMove ? s.validatePotMove(a) : f.isOut ? s.validateOut(a) : (a <= 0 ? 'Enter an amount' : null);
    if (e != null) return setState(() => err = e);
    f.amount = a;
    push(context, ReviewScreen(flow: f));
  }

  @override
  Widget build(BuildContext context) {
    final s = Wallet.of(context);
    final p = Pal.of(context);
    final f = widget.flow;
    return Screen(
      title: f.title,
      bottom: FilledButton(onPressed: _next, child: const Text('Review')),
      children: [
        BPCard(
          child: Row(children: [
            f.initials.isNotEmpty ? Avatar(f.initials) : IconTile(f.type == FlowType.withdraw ? Icons.account_balance_outlined : Icons.savings_outlined),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(f.to, style: const TextStyle(fontWeight: FontWeight.w700)), Text(f.detail, style: TextStyle(color: p.mu, fontSize: 12.5))])),
          ]),
        ),
        gap24,
        Center(
          child: IntrinsicWidth(
            child: TextField(
              controller: amt,
              autofocus: true,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              onChanged: (_) => setState(() => err = null),
              style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800, fontFeatures: tabular),
              decoration: const InputDecoration(prefixText: 'Rs ', hintText: '0', border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none, filled: false),
            ),
          ),
        ),
        Center(child: Text(f.type == FlowType.potMove ? 'Savings Pot: ${rs(s.pot)}' : 'Available: ${rs(s.balance)}', style: TextStyle(color: p.mu))),
        gap16,
        Wrap(alignment: WrapAlignment.center, children: [
          for (final q in [500, 1000, 2000, 5000]) ChipButton(rs(q), selected: parseAmount(amt.text) == q, onTap: () => setState(() => amt.text = '$q')),
        ]),
        if (f.hasPurpose) ...[
          gap12,
          DropdownButtonFormField<String>(
            initialValue: f.purpose,
            decoration: const InputDecoration(labelText: 'Purpose'),
            items: [for (final x in purposes) DropdownMenuItem(value: x, child: Text(x))],
            onChanged: (v) => f.purpose = v!,
          ),
        ],
        if (err != null) Padding(padding: const EdgeInsets.only(top: 16), child: Text(err!, textAlign: TextAlign.center, style: TextStyle(color: p.er, fontWeight: FontWeight.w700))),
      ],
    );
  }
}

class ReviewScreen extends StatelessWidget {
  final MoneyFlow flow;
  const ReviewScreen({super.key, required this.flow});

  Future<void> _confirm(BuildContext context) async {
    final s = Wallet.read(context);
    final f = flow;
    final check = f.type == FlowType.potMove ? s.validatePotMove(f.amount) : f.isOut ? s.validateOut(f.amount) : null;
    if (check != null) return toast(context, check);
    final ok = await askCode(context, f.type == FlowType.card ? CodeKind.otp : CodeKind.pin);
    if (!ok || !context.mounted) return;
    late final Txn t;
    switch (f.type) {
      case FlowType.send:
        t = s.sendMoney(to: f.to, detail: f.detail, amount: f.amount, purpose: f.purpose);
      case FlowType.sendBank:
        t = s.sendMoney(to: f.to, detail: f.detail, amount: f.amount, purpose: f.purpose, viaBank: true);
      case FlowType.withdraw:
        t = s.withdraw(f.bank!, f.amount);
      case FlowType.card:
        t = s.topUp(method: 'card', detail: f.detail, amount: f.amount);
      case FlowType.load:
        t = s.mobileLoad(f.detail.split(' · ').last, f.network, f.amount);
      case FlowType.bill:
        t = s.payBill(f.biller!, f.detail.split(' · ').last, f.amount);
      case FlowType.potAdd:
        t = s.potAdd(f.amount);
      case FlowType.potMove:
        t = s.potMove(f.amount);
    }
    Navigator.of(context).popUntil((r) => r.isFirst);
    push(context, ReceiptScreen(txnId: t.id, flow: f));
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final f = flow;
    return Screen(
      title: 'Review',
      bottom: FilledButton.icon(
        onPressed: () => _confirm(context),
        icon: const Icon(Icons.lock_outline, size: 18),
        label: Text(f.type == FlowType.card ? 'Confirm with OTP' : 'Confirm with PIN'),
      ),
      children: [
        gap8,
        Center(child: Text(f.title, style: TextStyle(color: p.mu))),
        Center(child: Amount(rs(f.amount), size: 40)),
        gap16,
        BPCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Column(children: [
            KV('To', f.to),
            KV('Details', f.detail),
            KV('From', f.type == FlowType.card ? 'Debit card' : f.type == FlowType.potMove ? 'Savings Pot' : 'Main Wallet'),
            if (f.hasPurpose) KV('Purpose', f.purpose),
            KV('Fee', 'Free', vColor: p.ok),
            KV('Total', rs(f.amount)),
          ]),
        ),
        gap12,
        Text('Check the details. Payments cannot be reversed once sent.', textAlign: TextAlign.center, style: TextStyle(color: p.mu, fontSize: 12.5)),
      ],
    );
  }
}

class ReceiptScreen extends StatelessWidget {
  final String txnId;
  final MoneyFlow flow;
  const ReceiptScreen({super.key, required this.txnId, required this.flow});
  @override
  Widget build(BuildContext context) {
    final s = Wallet.of(context);
    final t = s.txnById(txnId);
    if (t == null) return const Scaffold();
    final title = switch (flow.type) {
      FlowType.card => 'Money added',
      FlowType.bill => 'Bill paid',
      FlowType.load => 'Load sent',
      FlowType.potAdd || FlowType.potMove => 'Transfer complete',
      FlowType.withdraw => 'Withdrawal sent',
      _ => 'Payment sent',
    };
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(20), children: [
          gap24,
          const Center(child: SuccessCheck()),
          gap16,
          Center(child: Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800))),
          Center(child: Amount(rs(t.amount.abs()), size: 38)),
          gap16,
          BPCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Column(children: [
              KV('To', flow.to),
              KV('Details', flow.detail),
              KV('Method', t.method),
              if (t.purpose.isNotEmpty) KV('Purpose', t.purpose),
              KV('Date', fmtDateTime(t.at)),
              KV('Reference', t.ref),
              KV('Wallet balance', rs(s.balance)),
            ]),
          ),
          gap16,
          Row(children: [
            Expanded(child: OutlinedButton.icon(onPressed: () => shareReceipt(context, t), icon: const Icon(Icons.ios_share, size: 18), label: const Text('Share'))),
            const SizedBox(width: 10),
            Expanded(child: OutlinedButton.icon(onPressed: () => toast(context, 'Receipt saved'), icon: const Icon(Icons.download, size: 18), label: const Text('Save'))),
          ]),
          gap12,
          FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Done')),
        ]),
      ),
    );
  }
}

void shareReceipt(BuildContext context, Txn t) {
  Clipboard.setData(ClipboardData(text: 'BPay receipt\n${t.title}\n${rs(t.amount.abs())}\n${fmtDateTime(t.at)}\nRef ${t.ref}\nStatus ${t.status}'));
  toast(context, 'Receipt copied. Paste it into any chat app.');
}

// ---------------- Withdraw, request, banks ----------------

class WithdrawScreen extends StatefulWidget {
  const WithdrawScreen({super.key});
  @override
  State<WithdrawScreen> createState() => _WithdrawScreenState();
}

class _WithdrawScreenState extends State<WithdrawScreen> {
  String? sel;
  @override
  Widget build(BuildContext context) {
    final s = Wallet.of(context);
    final p = Pal.of(context);
    sel ??= s.defaultBank?.id;
    return Screen(
      title: 'Withdraw to bank',
      bottom: FilledButton(
        onPressed: s.banks.isEmpty
            ? null
            : () {
                final b = s.banks.firstWhere((x) => x.id == sel, orElse: () => s.banks.first);
                push(context, AmountScreen(flow: MoneyFlow(type: FlowType.withdraw, title: 'Withdraw to bank', to: b.bank, detail: b.iban)..bank = b));
              },
        child: const Text('Continue'),
      ),
      children: [
        const Caps('Choose account'),
        if (s.banks.isEmpty) Text('No bank linked yet. Add one below.', style: TextStyle(color: p.mu)),
        for (final b in s.banks)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: BPCard(
              border: sel == b.id ? p.pr : null,
              color: sel == b.id ? p.prs : null,
              onTap: () => setState(() => sel = b.id),
              child: Row(children: [
                Icon(sel == b.id ? Icons.radio_button_checked : Icons.radio_button_off, color: p.pr),
                const SizedBox(width: 10),
                const IconTile(Icons.account_balance_outlined),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(b.bank, style: const TextStyle(fontWeight: FontWeight.w700)), Text(b.iban, style: TextStyle(color: p.mu, fontSize: 12.5))])),
                if (b.isDefault) Pill.ok(context, 'Default'),
              ]),
            ),
          ),
        TextButton(onPressed: () => push(context, const BanksScreen()), child: const Text('Manage linked accounts')),
      ],
    );
  }
}

class RequestScreen extends StatefulWidget {
  const RequestScreen({super.key});
  @override
  State<RequestScreen> createState() => _RequestScreenState();
}

class _RequestScreenState extends State<RequestScreen> {
  final amt = TextEditingController(text: '1,500');
  final note = TextEditingController(text: 'Dinner on Saturday');
  String? link;

  @override
  Widget build(BuildContext context) {
    final s = Wallet.of(context);
    final p = Pal.of(context);
    return Screen(title: 'Request money', children: [
      TextField(controller: amt, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Amount (Rs)')),
      gap12,
      TextField(controller: note, decoration: const InputDecoration(labelText: 'Note')),
      gap16,
      if (link == null)
        FilledButton(
          onPressed: () {
            final a = parseAmount(amt.text);
            if (a <= 0) return toast(context, 'Enter an amount');
            setState(() => link = 'bpay.pk/r/${s.name.toLowerCase().replaceAll(' ', '-')}-$a');
          },
          child: const Text('Create request link'),
        )
      else
        BPCard(
          color: p.prs,
          border: Colors.transparent,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Anyone with BPay or any bank app can pay this link', style: TextStyle(color: p.prt, fontSize: 12.5)),
            gap8,
            Row(children: [Amount(rs(parseAmount(amt.text))), const Spacer(), Text(note.text, style: TextStyle(color: p.mu))]),
            gap12,
            Container(
              padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
              decoration: BoxDecoration(color: p.sf, borderRadius: BorderRadius.circular(12)),
              child: Row(children: [
                Expanded(child: Text(link!, style: const TextStyle(fontWeight: FontWeight.w700))),
                IconButton(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: 'https://$link'));
                    toast(context, 'Link copied');
                  },
                  icon: const Icon(Icons.copy, size: 18),
                  tooltip: 'Copy link',
                ),
              ]),
            ),
          ]),
        ),
    ]);
  }
}

class BanksScreen extends StatelessWidget {
  const BanksScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = Wallet.of(context);
    final p = Pal.of(context);
    return Screen(
      title: 'Linked bank accounts',
      bottom: FilledButton.icon(onPressed: () => push(context, const AddBankScreen()), icon: const Icon(Icons.add), label: const Text('Add bank account')),
      children: [
        if (s.banks.isEmpty) Padding(padding: const EdgeInsets.all(20), child: Text('No bank accounts yet.', textAlign: TextAlign.center, style: TextStyle(color: p.mu))),
        for (final b in s.banks)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: BPCard(
              child: Column(children: [
                Row(children: [
                  const IconTile(Icons.account_balance_outlined),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(b.bank, style: const TextStyle(fontWeight: FontWeight.w700)), Text('${b.iban} · ${b.title}', style: TextStyle(color: p.mu, fontSize: 12.5))])),
                  if (b.isDefault) Pill.ok(context, 'Default'),
                ]),
                if (!b.isDefault) ...[
                  gap12,
                  Row(children: [
                    Expanded(child: OutlinedButton(onPressed: () => s.setDefaultBank(b), child: const Text('Set as default'))),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(foregroundColor: p.er),
                        onPressed: () async {
                          if (await confirmSheet(context, title: 'Remove ${b.bank}?', body: 'You can add it again any time.', ok: 'Remove', danger: true)) s.removeBank(b);
                        },
                        child: const Text('Remove'),
                      ),
                    ),
                  ]),
                ],
              ]),
            ),
          ),
      ],
    );
  }
}

class AddBankScreen extends StatefulWidget {
  const AddBankScreen({super.key});
  @override
  State<AddBankScreen> createState() => _AddBankScreenState();
}

class _AddBankScreenState extends State<AddBankScreen> {
  String bank = 'Partner Bank';
  final iban = TextEditingController();
  String? title;
  String? err;
  bool mismatch = false;

  @override
  Widget build(BuildContext context) {
    final s = Wallet.of(context);
    final p = Pal.of(context);
    return Screen(title: 'Add bank account', children: [
      Text('The account must be in your name. We check the title via Raast.', style: TextStyle(color: p.mu)),
      gap16,
      DropdownButtonFormField<String>(
        initialValue: bank,
        decoration: const InputDecoration(labelText: 'Bank'),
        items: [for (final b in ['Partner Bank', 'National Commercial Bank', 'City Islamic Bank', 'Metro Savings Bank']) DropdownMenuItem(value: b, child: Text(b))],
        onChanged: (v) => bank = v!,
      ),
      gap12,
      TextField(
        controller: iban,
        onChanged: (_) => setState(() => title = null),
        decoration: InputDecoration(labelText: 'IBAN', hintText: 'PK36 SCBL 0000 0011 2345 4821', errorText: err),
      ),
      gap16,
      if (title == null)
        FilledButton(
          onPressed: () {
            final x = iban.text.replaceAll(' ', '').toUpperCase();
            if (!RegExp(r'^PK\d{2}[A-Z0-9]{20}$').hasMatch(x)) return setState(() => err = 'IBAN must start with PK and have 24 characters');
            setState(() {
              err = null;
              mismatch = x.endsWith('0000');
              title = mismatch ? 'ALI TRADERS' : s.name.toUpperCase();
            });
          },
          child: const Text('Fetch account title'),
        )
      else ...[
        BPCard(
          color: mismatch ? p.ers : p.oks,
          border: Colors.transparent,
          child: Row(children: [
            Icon(mismatch ? Icons.error_outline : Icons.check_circle, color: mismatch ? p.er : p.ok),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Account title', style: TextStyle(color: p.mu, fontSize: 12.5)),
                Text(title!, style: const TextStyle(fontWeight: FontWeight.w800)),
                Text(mismatch ? 'Does not match your CNIC name' : 'Matches your CNIC name', style: TextStyle(color: mismatch ? p.er : p.ok, fontSize: 12.5)),
              ]),
            ),
          ]),
        ),
        gap16,
        FilledButton(
          onPressed: mismatch
              ? null
              : () async {
                  if (!await askCode(context, CodeKind.otp) || !context.mounted) return;
                  s.addBank(bank, iban.text, title!);
                  Navigator.pop(context);
                  toast(context, 'Bank account added');
                },
          child: const Text('Add account'),
        ),
      ],
    ]);
  }
}
