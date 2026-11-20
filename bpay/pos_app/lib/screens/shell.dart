import 'package:flutter/material.dart';

import '../store.dart';
import '../theme.dart';
import '../ui.dart';
import 'sale.dart';

class TerminalShell extends StatefulWidget {
  const TerminalShell({super.key});
  @override
  State<TerminalShell> createState() => _TerminalShellState();
}

class _TerminalShellState extends State<TerminalShell> {
  int tab = 0;
  @override
  Widget build(BuildContext context) {
    final s = Pos.of(context);
    final items = [
      (Icons.point_of_sale, 'Sale'),
      (Icons.payments_outlined, 'Cash'),
      (Icons.receipt_long_outlined, 'History'),
      (Icons.insights_outlined, 'Today'),
      (Icons.settings_outlined, 'Settings'),
    ];
    return Scaffold(
      body: IndexedStack(index: tab, children: const [SaleTab(), CashTab(), HistoryTab(), TodayTab(), SettingsTab()]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: [
          for (final i in items)
            NavigationDestination(
              icon: i.$2 == 'Cash' && !s.agentServices ? Badge(label: const Text('off'), child: Icon(i.$1)) : Icon(i.$1),
              label: i.$2,
            ),
        ],
      ),
    );
  }
}

// ---------------- Agent services ----------------

class CashTab extends StatefulWidget {
  const CashTab({super.key});
  @override
  State<CashTab> createState() => _CashTabState();
}

class _CashTabState extends State<CashTab> {
  String mode = 'Cash withdrawal';
  final amt = TextEditingController(text: '2,000');
  final phone = TextEditingController();
  String? err;

  Future<void> _run() async {
    final s = Pos.read(context);
    final c = s.customerByPhone(phone.text);
    if (c == null) {
      setState(() => err = 'No BPay account with this number');
      return;
    }
    setState(() => err = null);
    final a = parseAmount(amt.text);
    final pin = await enterCustomerPin(context, c.name, a);
    if (pin == null || !mounted) return;
    final sale = s.cash(c: c, amount: a, withdrawal: mode == 'Cash withdrawal', pin: pin);
    if (!mounted) return;
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => ResultScreen(saleRef: sale.ref)));
  }

  @override
  Widget build(BuildContext context) {
    final s = Pos.of(context);
    final p = Pal.of(context);
    final w = mode == 'Cash withdrawal';
    return SafeArea(
      child: ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 24), children: [
        const Text('Agent services', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        Text('Customers withdraw or deposit cash with their thumb and BPay PIN. You earn Rs $withdrawalCommission per withdrawal and Rs $depositCommission per deposit.', style: TextStyle(color: p.mu, height: 1.45)),
        gap16,
        if (!s.agentServices)
          BPCard(color: p.was, border: Colors.transparent, child: Text('Agent services are off. Turn them on in Settings.', style: TextStyle(color: p.wa, fontWeight: FontWeight.w700)))
        else ...[
          BPCard(
            color: p.prs,
            border: Colors.transparent,
            child: Row(children: [
              Icon(Icons.account_balance_wallet_outlined, color: p.prt),
              const SizedBox(width: 10),
              Expanded(child: Text('Cash in your drawer', style: TextStyle(color: p.prt, fontWeight: FontWeight.w700))),
              Amount(rs(s.cashInDrawer), color: p.prt),
            ]),
          ),
          gap12,
          Seg(options: const ['Cash withdrawal', 'Cash deposit'], value: mode, onChanged: (v) => setState(() => mode = v)),
          gap12,
          TextField(controller: phone, keyboardType: TextInputType.phone, onChanged: (_) => setState(() => err = null), decoration: InputDecoration(labelText: 'Customer mobile number', hintText: '0300 1234567', prefixIcon: const Icon(Icons.phone_outlined), errorText: err)),
          gap12,
          TextField(controller: amt, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: w ? 'Cash to give the customer (Rs)' : 'Cash the customer hands you (Rs)', helperText: 'Rs 100 to Rs 25,000')),
          gap12,
          Text(w ? 'You hand over the cash. BPay takes it from the customer wallet and pays it back to you tonight, plus your commission.' : 'You keep the cash. BPay adds it to the customer wallet and takes it from tonight\'s payout.', style: TextStyle(color: p.mu, fontSize: 12.5)),
          gap16,
          FilledButton.icon(onPressed: _run, icon: const Icon(Icons.fingerprint), label: Text('${w ? 'Withdraw' : 'Deposit'} ${rs(parseAmount(amt.text))}')),
          gap16,
          OutlinedButton.icon(
            onPressed: () async {
              if (await askShopPin(context, title: 'Add cash to drawer') && context.mounted) {
                s.addCashToDrawer(10000);
                toast(context, 'Rs 10,000 added to the drawer count');
              }
            },
            icon: const Icon(Icons.add),
            label: const Text('Add Rs 10,000 to drawer count'),
          ),
        ],
      ]),
    );
  }
}

// ---------------- History ----------------

class HistoryTab extends StatefulWidget {
  const HistoryTab({super.key});
  @override
  State<HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends State<HistoryTab> {
  String f = 'All';
  final q = TextEditingController();
  @override
  Widget build(BuildContext context) {
    final s = Pos.of(context);
    final p = Pal.of(context);
    final query = q.text.toLowerCase();
    final list = s.sales.where((x) {
      final okF = f == 'All' || (f == 'Approved' && x.ok) || (f == 'Declined' && x.status == 'Declined') || (f == 'Refunded' && x.status == 'Refunded') || (f == 'Cash' && !x.isPayment);
      return okF && (query.isEmpty || x.ref.toLowerCase().contains(query) || x.customer.toLowerCase().contains(query));
    }).toList();
    return SafeArea(
      child: ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 24), children: [
        const Text('History', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        gap12,
        TextField(controller: q, onChanged: (_) => setState(() {}), decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Reference or customer')),
        gap12,
        SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [for (final x in ['All', 'Approved', 'Declined', 'Refunded', 'Cash']) ChipButton(x, selected: f == x, onTap: () => setState(() => f = x))])),
        if (list.isEmpty) Padding(padding: const EdgeInsets.all(40), child: Text('No transactions yet. Make a sale on the Sale tab.', textAlign: TextAlign.center, style: TextStyle(color: p.mu))),
        BPCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          child: Column(children: [
            for (final x in list)
              InkWell(
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => SaleDetailScreen(saleRef: x.ref))),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(children: [
                    IconTile(x.isPayment ? Icons.fingerprint : Icons.payments_outlined, strong: x.isPayment && x.ok),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(x.customer, style: const TextStyle(fontWeight: FontWeight.w700)), Text('${dayLabel(x.at)}, ${fmtTime(x.at)} · ${saleTypeLabel(x.type)}', style: TextStyle(color: p.mu, fontSize: 12.5))])),
                    Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Amount(rs(x.amount)), _status(context, x.status)]),
                  ]),
                ),
              ),
          ]),
        ),
      ]),
    );
  }
}

Widget _status(BuildContext c, String st) => switch (st) {
      'Approved' => Pill.ok(c, st),
      'Declined' => Pill.err(c, st),
      'On hold' => Pill.warn(c, 'Held'),
      _ => Pill.muted(c, st),
    };

class SaleDetailScreen extends StatelessWidget {
  final String saleRef;
  const SaleDetailScreen({super.key, required this.saleRef});
  @override
  Widget build(BuildContext context) {
    final s = Pos.of(context);
    final p = Pal.of(context);
    final x = s.saleByRef(saleRef)!;
    return Screen(title: x.ref, children: [
      Center(child: Amount(rs(x.amount), size: 36)),
      Center(child: _status(context, x.status)),
      gap16,
      BPCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Column(children: [
          KV('Customer', x.customer),
          KV('Method', saleTypeLabel(x.type)),
          KV('Time', fmtDateTime(x.at)),
          KV('NADRA match', '${x.nadraMs} ms'),
          if (x.fee > 0) KV('BPay fee ($mdrPercent%)', rs(x.fee)),
          if (x.commission > 0) KV('Your commission', rs(x.commission)),
          if (x.reason.isNotEmpty) KV('Reason', x.reason),
          if (x.note.isNotEmpty) KV('Refund note', x.note),
        ]),
      ),
      gap16,
      if (x.ok) ...[Receipt(sale: x), gap16],
      if (x.ok && x.isPayment)
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(foregroundColor: p.er, minimumSize: const Size.fromHeight(50)),
          onPressed: () async {
            final ok = await confirmSheet(context, title: 'Refund ${rs(x.amount)}?', body: 'The money goes back to ${x.customer}\'s wallet now and is taken from tonight\'s payout. You will need the shop PIN.', ok: 'Continue', danger: true);
            if (!ok || !context.mounted) return;
            if (!await askShopPin(context, title: 'Shop PIN to refund')) return;
            s.refund(x, 'Refunded at counter');
            if (context.mounted) toast(context, '${rs(x.amount)} refunded to ${x.customer}');
          },
          icon: const Icon(Icons.undo),
          label: const Text('Refund'),
        ),
      if (x.ok)
        TextButton.icon(onPressed: () => toast(context, 'Receipt sent to the printer'), icon: const Icon(Icons.print_outlined), label: const Text('Reprint receipt')),
    ]);
  }
}

// ---------------- Today / settlement ----------------

class TodayTab extends StatelessWidget {
  const TodayTab({super.key});
  @override
  Widget build(BuildContext context) {
    final s = Pos.of(context);
    final p = Pal.of(context);
    final today = s.today;
    final pays = today.where((x) => x.isPayment).toList();
    final hours = List.generate(14, (i) => 9 + i);
    final perHour = [for (final h in hours) pays.where((x) => x.ok && x.at.hour == h).fold(0, (a, x) => a + x.amount)];
    final maxH = perHour.fold(1, (a, b) => a > b ? a : b);
    Widget kpi(String l, String v, {Color? c}) => Expanded(child: BPCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(l, style: TextStyle(color: p.mu, fontSize: 12.5)), Amount(v, size: 18, color: c)])));
    return SafeArea(
      child: ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 24), children: [
        const Text('Today', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        Text(fmtDate(DateTime.now()), style: TextStyle(color: p.mu)),
        gap12,
        Row(children: [kpi('Sales', rs(s.todaySales)), const SizedBox(width: 10), kpi('Payments', '${pays.where((x) => x.ok).length}')]),
        gap10,
        Row(children: [kpi('Declined', '${today.where((x) => x.status == 'Declined').length}', c: p.er), const SizedBox(width: 10), kpi('Commission', rs(s.todayCommission), c: p.ok)]),
        gap12,
        BPCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Sales by hour', style: TextStyle(fontWeight: FontWeight.w800)),
            gap12,
            SizedBox(
              height: 110,
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                for (var i = 0; i < hours.length; i++)
                  Expanded(
                    child: Tooltip(
                      message: '${hours[i]}:00 · ${rs(perHour[i])}',
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        height: 4 + 100 * perHour[i] / maxH,
                        decoration: BoxDecoration(color: hours[i] == DateTime.now().hour ? p.pr : p.prs, borderRadius: const BorderRadius.vertical(top: Radius.circular(5))),
                      ),
                    ),
                  ),
              ]),
            ),
            Row(children: [Text('9 AM', style: TextStyle(color: p.mu, fontSize: 11)), const Spacer(), Text('10 PM', style: TextStyle(color: p.mu, fontSize: 11))]),
          ]),
        ),
        gap12,
        BPCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(children: [
            Row(children: [const Expanded(child: Text('Tonight\'s settlement', style: TextStyle(fontWeight: FontWeight.w800))), Pill.info(context, '11:00 PM')]),
            gap8,
            KV('Thumb Pay sales', rs(s.todaySales)),
            KV('Refunded', rs(s.todayRefunds)),
            KV('BPay fee ($mdrPercent% · ${s.shop!.plan})', '− ${rs(s.todayFees)}'),
            KV('Cash given out (withdrawals)', '+ ${rs(s.todayWithdrawals)}'),
            KV('Cash taken in (deposits)', '− ${rs(s.todayDeposits)}'),
            KV('Agent commission', '+ ${rs(s.todayCommission)}'),
            const Divider(),
            KV('Paid to ${s.shop!.iban}', rs(s.tonightPayout), vColor: p.pr),
          ]),
        ),
        gap8,
        Text('Payouts go by Raast to your verified bank account every night.', style: TextStyle(color: p.mu, fontSize: 12.5)),
      ]),
    );
  }
}

const gap10 = SizedBox(height: 10);

// ---------------- Settings ----------------

class SettingsTab extends StatelessWidget {
  const SettingsTab({super.key});
  @override
  Widget build(BuildContext context) {
    final s = Pos.of(context);
    final p = Pal.of(context);
    final shop = s.shop!;
    Future<void> guarded(VoidCallback fn) async {
      if (await askShopPin(context)) fn();
    }

    return SafeArea(
      child: ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 24), children: [
        const Text('Settings', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        gap12,
        BPCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Column(children: [
            KV('Shop', shop.name),
            KV('Merchant ID', shop.id),
            KV('Owner', shop.owner),
            KV('Address', shop.address),
            KV('Plan', shop.plan),
            KV('Settlement account', shop.iban),
          ]),
        ),
        gap12,
        BPCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Column(children: [
            KV('Terminal', shop.terminal),
            KV('App version', s.appVersion),
            KV('Battery', '${s.battery}%'),
            const KV('Network', '4G · strong'),
            KV('Fingerprint sensor', 'OK', vColor: p.ok),
          ]),
        ),
        gap12,
        BPCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Column(children: [
            SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Print receipts'), value: s.printReceipts, onChanged: s.setPrint),
            SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Agent services (cash in/out)'), value: s.agentServices, onChanged: (v) => guarded(() => s.setAgent(v))),
            SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Dark theme'), value: s.dark, onChanged: s.setDark),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.scanner_outlined),
              title: const Text('Run sensor diagnostic'),
              onTap: () async {
                toast(context, 'Testing sensor…');
                await Future.delayed(const Duration(milliseconds: 1200));
                if (context.mounted) toast(context, 'Sensor quality 97% · liveness OK');
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.how_to_reg_outlined),
              title: const Text('Register a customer\'s fingers'),
              subtitle: const Text('For customers who are not enrolled yet'),
              onTap: () => _register(context),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.key_outlined),
              title: const Text('Change shop PIN'),
              onTap: () async {
                if (!await askShopPin(context, title: 'Current shop PIN') || !context.mounted) return;
                final n = await askNewCode(context, length: 4, title: 'New shop PIN');
                if (n != null) {
                  s.setShopPin(n);
                  if (context.mounted) toast(context, 'Shop PIN changed');
                }
              },
            ),
            ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.support_agent), title: const Text('Call BPay merchant support'), subtitle: const Text('021 111 227 729'), onTap: () => toast(context, 'Calling 021 111 227 729')),
          ]),
        ),
        gap12,
        FilledButton.icon(onPressed: () => s.setLocked(true), icon: const Icon(Icons.lock_outline), label: const Text('Lock terminal')),
        gap8,
        OutlinedButton(
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: () async {
            if (await confirmSheet(context, title: 'Clear terminal data?', body: 'Removes every sale stored on this terminal. The terminal goes back to activation.', ok: 'Clear', danger: true) && context.mounted) {
              if (await askShopPin(context)) await s.resetData();
            }
          },
          child: const Text('Clear terminal data'),
        ),
        TextButton(
          onPressed: () async {
            if (await confirmSheet(context, title: 'Deactivate terminal?', body: 'The terminal is unlinked from ${shop.name}. You will need an activation code again.', ok: 'Deactivate', danger: true) && context.mounted) {
              if (await askShopPin(context)) s.deactivate();
            }
          },
          child: Text('Deactivate terminal', style: TextStyle(color: p.er)),
        ),
      ]),
    );
  }

  Future<void> _register(BuildContext context) async {
    final s = Pos.read(context);
    final ctrl = TextEditingController();
    final number = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Register fingers'),
        content: TextField(controller: ctrl, autofocus: true, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Customer mobile number', hintText: '0345 1122334')),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')), TextButton(onPressed: () => Navigator.pop(ctx, ctrl.text), child: const Text('Continue'))],
      ),
    );
    if (number == null || !context.mounted) return;
    final c = s.customerByPhone(number);
    if (c == null) return toast(context, 'No BPay account with this number');
    if (c.thumb == 'Active') return toast(context, '${c.name} is already registered');
    if (c.thumb == 'Frozen') return toast(context, '${c.name} has frozen Thumb Pay. They must unfreeze it in the app first.');
    toast(context, 'Scanning 4 fingers and verifying with NADRA…');
    await Future.delayed(const Duration(milliseconds: 1500));
    s.registerFingers(c);
    if (context.mounted) toast(context, '${c.name} can now pay by thumb (limit ${rs(c.limit)})');
  }
}
