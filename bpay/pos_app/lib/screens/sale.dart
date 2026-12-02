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

/// The customer places their thumb on the sensor. The sensor identifies their BPay
/// account from the thumb alone (1:N match with NADRA), so no mobile number is needed.
/// Demo stand-ins: tap = thumb, long-press = duress finger, double-tap = thumb not recognised.
class ScanScreen extends StatefulWidget {
  final int amount;
  const ScanScreen({super.key, required this.amount});
  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  ScanState state = ScanState.ready;
  String step = '';
  int attempt = 0;

  bool get _locked => state == ScanState.busy || state == ScanState.success;

  /// [duress] is true when the customer holds the sensor (their duress finger).
  /// [unknown] simulates a thumb that no BPay account matches.
  Future<void> _scan({bool duress = false, bool unknown = false}) async {
    if (_locked) return;
    final s = Pos.read(context);
    final run = ++attempt;
    setState(() {
      state = ScanState.busy;
      step = 'Checking liveness…';
    });
    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    setState(() => step = 'Matching with NADRA…');
    await Future.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;

    final c = unknown ? null : s.identifyThumb(duress: duress);
    if (c == null) {
      setState(() => state = ScanState.failed);
      await Future.delayed(const Duration(milliseconds: 2200));
      if (mounted && run == attempt && state == ScanState.failed) setState(() => state = ScanState.ready);
      return;
    }

    setState(() {
      state = ScanState.success;
      step = 'Thumb matched · ${c.name.split(' ').first} ${c.name.split(' ').last[0]}.';
    });
    await Future.delayed(const Duration(milliseconds: 750));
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
    final failed = state == ScanState.failed;
    final prompt = switch (state) {
      ScanState.ready => 'Customer places thumb on the sensor',
      ScanState.failed => 'Thumb not recognised. Try again.',
      _ => step,
    };
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        leadingWidth: 64,
        titleSpacing: 0,
        centerTitle: false,
        leading: Center(child: IconButton(icon: const Icon(Icons.arrow_back_rounded), tooltip: 'Back', onPressed: _locked ? null : () => Navigator.maybePop(context))),
        title: Text('Charge ${rs(widget.amount)}'),
        actions: const [SizedBox(width: 24)],
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: box.maxWidth - 48, minHeight: (box.maxHeight - 40).clamp(0, double.infinity)),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                // The amount, clearly confirmed before the customer touches the sensor.
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                  decoration: BoxDecoration(
                    color: p.sf,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: p.ln),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .05), blurRadius: 16, offset: const Offset(0, 6))],
                  ),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text('Amount to pay', style: TextStyle(color: p.mu, fontSize: 13, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Amount(rs(widget.amount), size: 34),
                    if (widget.amount > thumbOnlyMax) ...[
                      const SizedBox(height: 4),
                      Text('Thumb + customer PIN', style: TextStyle(color: p.wa, fontSize: 12.5, fontWeight: FontWeight.w700)),
                    ],
                  ]),
                ),
                const SizedBox(height: 36),
                Semantics(
                  button: true,
                  label: 'Fingerprint sensor',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _locked ? null : () => _scan(),
                    onDoubleTap: _locked ? null : () => _scan(unknown: true),
                    onLongPress: _locked ? null : () => _scan(duress: true),
                    child: ThumbScanner(state: state),
                  ),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: 280,
                  height: 56,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: Text(
                      prompt,
                      key: ValueKey(prompt),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, height: 1.25, color: failed ? p.er : p.tx),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ),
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
