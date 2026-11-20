import 'package:flutter/material.dart';

import '../store.dart';
import '../theme.dart';
import '../ui.dart';

/// Home tab: the shopkeeper types the amount on a big keypad.
class SaleTab extends StatefulWidget {
  const SaleTab({super.key});
  @override
  State<SaleTab> createState() => _SaleTabState();
}

class _SaleTabState extends State<SaleTab> {
  String digits = '';
  int get amount => int.tryParse(digits) ?? 0;

  void _key(String k) {
    setState(() {
      if (k == 'del') {
        digits = digits.isEmpty ? '' : digits.substring(0, digits.length - 1);
      } else if (k == 'C') {
        digits = '';
      } else if (digits.length < 6 && !(digits.isEmpty && (k == '0' || k == '00'))) {
        digits = (digits + k).substring(0, (digits + k).length.clamp(0, 6));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = Pos.of(context);
    final p = Pal.of(context);
    final rule = amount == 0
        ? 'Up to Rs 5,000: thumb only'
        : amount > thumbPayCap
            ? 'Above Rs 25,000: Thumb Pay not allowed'
            : amount > thumbOnlyMax
                ? 'Rs 5,001 – 25,000: thumb + customer PIN'
                : 'Up to Rs 5,000: thumb only';
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
        child: Column(children: [
          Row(children: [
            const IconTile(Icons.storefront_outlined, strong: true, size: 40),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(s.shop!.name, style: const TextStyle(fontWeight: FontWeight.w800)), Text('${s.shop!.terminal} · online', style: TextStyle(color: p.ok, fontSize: 12.5, fontWeight: FontWeight.w700))])),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [Text('Today', style: TextStyle(color: p.mu, fontSize: 12)), Amount(rs(s.todaySales), size: 14)]),
          ]),
          const Spacer(),
          Text('Amount', style: TextStyle(color: p.mu)),
          FittedBox(child: Amount(rs(amount), size: 56, color: amount > thumbPayCap ? p.er : null)),
          gap8,
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: amount > thumbPayCap ? p.ers : amount > thumbOnlyMax ? p.was : p.prs, borderRadius: BorderRadius.circular(99)),
            child: Text(rule, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: amount > thumbPayCap ? p.er : amount > thumbOnlyMax ? p.wa : p.prt)),
          ),
          const Spacer(),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.1,
            children: [
              for (final k in ['1', '2', '3', '4', '5', '6', '7', '8', '9', 'C', '0', 'del'])
                Material(
                  color: p.sf2,
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _key(k),
                    onLongPress: k == 'del' ? () => _key('C') : null,
                    child: Center(
                      child: k == 'del'
                          ? Icon(Icons.backspace_outlined, semanticLabel: 'Delete', color: p.tx)
                          : Text(k, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: k == 'C' ? p.er : p.tx)),
                    ),
                  ),
                ),
            ],
          ),
          gap12,
          Wrap(alignment: WrapAlignment.center, children: [for (final q in [500, 1000, 2350, 5000]) ChipButton(rs(q), selected: amount == q, onTap: () => setState(() => digits = '$q'))]),
          FilledButton.icon(
            onPressed: amount <= 0 || amount > thumbPayCap
                ? null
                : () async {
                    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ScanScreen(amount: amount)));
                    setState(() => digits = '');
                  },
            icon: const Icon(Icons.fingerprint),
            label: Text(amount > 0 ? 'Charge ${rs(amount)}' : 'Enter amount'),
          ),
        ]),
      ),
    );
  }
}

/// Customer gives their mobile number, then places their thumb on the sensor.
/// The sensor matches the thumb against that BPay account (1:1 check with NADRA).
class ScanScreen extends StatefulWidget {
  final int amount;
  const ScanScreen({super.key, required this.amount});
  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final phone = TextEditingController();
  bool scanning = false;
  String step = '';
  String? err;

  Customer? get found => Pos.read(context).customerByPhone(phone.text);

  /// [duress] is true when the customer holds the sensor (their duress finger).
  Future<void> _scan({bool duress = false}) async {
    final c = found;
    if (c == null) {
      setState(() => err = phone.text.replaceAll(RegExp(r'\D'), '').length < 10 ? 'Enter the customer\'s mobile number first' : 'No BPay account with this number');
      return;
    }
    final s = Pos.read(context);
    setState(() {
      err = null;
      scanning = true;
      step = 'Checking liveness…';
    });
    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    setState(() => step = 'Matching with NADRA…');
    await Future.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;
    String? pin;
    if (s.precheck(c, widget.amount) == null && widget.amount > thumbOnlyMax) {
      setState(() => step = 'Waiting for customer PIN…');
      pin = await enterCustomerPin(context, c.name, widget.amount);
      if (!mounted) return;
    }
    final sale = s.pay(c: c, amount: widget.amount, pin: pin, duress: duress && c.duressFinger.isNotEmpty);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => ResultScreen(saleRef: sale.ref)));
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final c = Pos.of(context).customerByPhone(phone.text);
    return Scaffold(
      appBar: AppBar(title: Text('Charge ${rs(widget.amount)}')),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(20), children: [
          TextField(
            controller: phone,
            enabled: !scanning,
            keyboardType: TextInputType.phone,
            autofocus: true,
            onChanged: (_) => setState(() => err = null),
            decoration: InputDecoration(labelText: 'Customer mobile number', hintText: '0300 1234567', prefixIcon: const Icon(Icons.phone_outlined), errorText: err),
          ),
          if (c != null) ...[
            gap8,
            Row(children: [Icon(Icons.verified_user_outlined, size: 18, color: p.ok), const SizedBox(width: 6), Text('BPay account: ${c.name.split(' ').first} ${c.name.split(' ').last[0]}.', style: TextStyle(color: p.ok, fontWeight: FontWeight.w700))]),
          ],
          gap24,
          Center(
            child: GestureDetector(
              onTap: scanning ? null : () => _scan(),
              onLongPress: scanning ? null : () => _scan(duress: true),
              child: Ripple(
                size: 190,
                color: p.pr,
                child: Container(width: 136, height: 136, decoration: BoxDecoration(color: p.prs, shape: BoxShape.circle, border: Border.all(color: p.pr, width: 2)), child: Icon(Icons.fingerprint, size: 80, color: p.pr)),
              ),
            ),
          ),
          gap16,
          Center(child: Text(scanning ? step : 'Customer places thumb on the sensor', textAlign: TextAlign.center, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800))),
          gap8,
          Center(
            child: Text(widget.amount > thumbOnlyMax ? 'Above Rs 5,000 the customer also enters their BPay PIN.' : 'Up to Rs 5,000, the thumb is enough.',
                textAlign: TextAlign.center, style: TextStyle(color: p.mu)),
          ),
        ]),
      ),
    );
  }
}

class ResultScreen extends StatelessWidget {
  final String saleRef;
  const ResultScreen({super.key, required this.saleRef});

  @override
  Widget build(BuildContext context) {
    final s = Pos.of(context);
    final p = Pal.of(context);
    final sale = s.saleByRef(saleRef)!;
    // A duress payment must look approved to whoever is watching the screen.
    final looksOk = sale.ok || sale.status == 'On hold';
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(20), children: [
          gap24,
          Center(
            child: looksOk
                ? const SuccessCheck(size: 96)
                : Container(width: 96, height: 96, decoration: BoxDecoration(color: p.er, shape: BoxShape.circle), child: const Icon(Icons.close_rounded, color: Colors.white, size: 56)),
          ),
          gap16,
          Center(child: Text(looksOk ? (sale.isPayment ? 'Payment approved' : 'Transaction approved') : 'Declined', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800))),
          Center(child: Amount(rs(sale.amount), size: 40)),
          if (!looksOk) ...[
            gap12,
            BPCard(color: p.ers, border: Colors.transparent, child: Row(children: [Icon(Icons.error_outline, color: p.er), const SizedBox(width: 10), Expanded(child: Text(sale.reason, style: TextStyle(color: p.er, fontWeight: FontWeight.w700)))])),
          ],
          gap16,
          if (looksOk && s.printReceipts) Receipt(sale: sale) else BPCard(child: Column(children: [KV('Customer', sale.customer), KV('Method', saleTypeLabel(sale.type)), KV('Reference', sale.ref), KV('Time', fmtDateTime(sale.at))])),
          gap16,
          FilledButton(onPressed: () => Navigator.pop(context), child: const Text('New sale')),
          if (!looksOk) TextButton(onPressed: () => Navigator.pop(context), child: const Text('Try another payment method')),
        ]),
      ),
    );
  }
}

/// A paper-style receipt.
class Receipt extends StatelessWidget {
  final Sale sale;
  const Receipt({super.key, required this.sale});
  @override
  Widget build(BuildContext context) {
    final s = Pos.of(context);
    const ink = Color(0xFF1A1916);
    const t = TextStyle(color: ink, fontFamily: 'monospace', fontSize: 13, height: 1.5);
    Widget line(String a, String b) => Row(children: [Expanded(child: Text(a, style: t)), Text(b, style: t.copyWith(fontWeight: FontWeight.w700))]);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: const Color(0xFFFFFDF7), borderRadius: BorderRadius.circular(6), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .1), blurRadius: 12)]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('BPay', textAlign: TextAlign.center, style: t.copyWith(fontSize: 20, fontWeight: FontWeight.w800)),
        Text(s.shop!.name, textAlign: TextAlign.center, style: t.copyWith(fontWeight: FontWeight.w700)),
        Text(s.shop!.address, textAlign: TextAlign.center, style: t.copyWith(fontSize: 11)),
        Text('- ' * 18, style: t, maxLines: 1, overflow: TextOverflow.clip),
        line('Date', fmtDateTime(sale.at)),
        line('Terminal', s.shop!.terminal),
        line('Ref', sale.ref),
        line('Method', saleTypeLabel(sale.type)),
        line('Customer', sale.customer.split(' ').first + (sale.customer.contains(' ') ? ' ${sale.customer.split(' ').last[0]}.' : '')),
        Text('- ' * 18, style: t, maxLines: 1, overflow: TextOverflow.clip),
        line('TOTAL', rs(sale.amount)),
        line('Status', sale.status == 'On hold' ? 'Approved' : sale.status),
        const SizedBox(height: 8),
        Text('Verified by thumb · NADRA ${sale.nadraMs} ms', textAlign: TextAlign.center, style: t.copyWith(fontSize: 11)),
        Text('Thank you for paying with BPay', textAlign: TextAlign.center, style: t.copyWith(fontSize: 11)),
      ]),
    );
  }
}
