import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'store.dart';
import 'theme.dart';

/// Gives every widget access to the store and rebuilds on changes.
class Pos extends InheritedNotifier<PosStore> {
  const Pos({super.key, required PosStore store, required super.child}) : super(notifier: store);
  static PosStore of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<Pos>()!.notifier!;
  static PosStore read(BuildContext c) => c.getInheritedWidgetOfExactType<Pos>()!.notifier!;
}

void toast(BuildContext c, String msg) {
  ScaffoldMessenger.of(c)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg), duration: const Duration(milliseconds: 2600)));
}

Future<T?> push<T>(BuildContext c, Widget page) => Navigator.of(c).push<T>(MaterialPageRoute(builder: (_) => page));

class BPCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  final Color? border;
  final VoidCallback? onTap;
  const BPCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.color, this.border, this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final box = Container(
      padding: padding,
      decoration: BoxDecoration(color: color ?? p.sf, borderRadius: BorderRadius.circular(20), border: Border.all(color: border ?? p.ln)),
      child: child,
    );
    if (onTap == null) return box;
    return Material(color: Colors.transparent, child: InkWell(borderRadius: BorderRadius.circular(20), onTap: onTap, child: box));
  }
}

class Pill extends StatelessWidget {
  final String text;
  final Color fg;
  final Color bg;
  const Pill(this.text, {super.key, required this.fg, required this.bg});

  factory Pill.ok(BuildContext c, String t) => Pill(t, fg: Pal.of(c).ok, bg: Pal.of(c).oks);
  factory Pill.warn(BuildContext c, String t) => Pill(t, fg: Pal.of(c).wa, bg: Pal.of(c).was);
  factory Pill.err(BuildContext c, String t) => Pill(t, fg: Pal.of(c).er, bg: Pal.of(c).ers);
  factory Pill.muted(BuildContext c, String t) => Pill(t, fg: Pal.of(c).mu, bg: Pal.of(c).sf2);
  factory Pill.info(BuildContext c, String t) => Pill(t, fg: Pal.of(c).inf, bg: Pal.of(c).infs);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
        child: Text(text, style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w800)),
      );
}

class Caps extends StatelessWidget {
  final String text;
  const Caps(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 8),
        child: Text(text.toUpperCase(), style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, letterSpacing: .5, color: Pal.of(context).mu)),
      );
}

class Amount extends StatelessWidget {
  final String text;
  final double size;
  final Color? color;
  const Amount(this.text, {super.key, this.size = 15, this.color});
  @override
  Widget build(BuildContext context) =>
      Text(text, style: TextStyle(fontSize: size, fontWeight: FontWeight.w800, fontFeatures: tabular, color: color, letterSpacing: size > 24 ? -0.5 : 0));
}

class KV extends StatelessWidget {
  final String k;
  final String v;
  final Color? vColor;
  const KV(this.k, this.v, {super.key, this.vColor});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(k, style: TextStyle(color: Pal.of(context).mu, fontSize: 13.5)),
          const SizedBox(width: 16),
          Expanded(child: Text(v, textAlign: TextAlign.right, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, fontFeatures: tabular, color: vColor))),
        ]),
      );
}

class IconTile extends StatelessWidget {
  final IconData icon;
  final bool strong;
  final Color? bg;
  final Color? fg;
  final double size;
  const IconTile(this.icon, {super.key, this.strong = false, this.bg, this.fg, this.size = 42});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: bg ?? (strong ? p.pr : p.sf2), borderRadius: BorderRadius.circular(size * .33)),
      child: Icon(icon, size: size * .5, color: fg ?? (strong ? BP.accent : p.pr)),
    );
  }
}

class Avatar extends StatelessWidget {
  final String initials;
  final double size;
  const Avatar(this.initials, {super.key, this.size = 42});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return CircleAvatar(radius: size / 2, backgroundColor: p.prs, child: Text(initials, style: TextStyle(color: p.prt, fontWeight: FontWeight.w800, fontSize: size * .34)));
  }
}

class SuccessCheck extends StatelessWidget {
  final double size;
  const SuccessCheck({super.key, this.size = 84});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 550),
        curve: Curves.elasticOut,
        builder: (_, v, _) => Transform.scale(
          scale: v,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(color: Pal.of(context).ok, shape: BoxShape.circle),
            child: Icon(Icons.check_rounded, color: Colors.white, size: size * .55),
          ),
        ),
      );
}

/// Fingerprint scan ripple.
class Ripple extends StatefulWidget {
  final double size;
  final Color color;
  final Widget child;
  const Ripple({super.key, required this.size, required this.color, required this.child});
  @override
  State<Ripple> createState() => _RippleState();
}

class _RippleState extends State<Ripple> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..repeat();
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: c,
          builder: (_, child) => Stack(alignment: Alignment.center, children: [
            for (final off in [0.0, .5])
              Builder(builder: (_) {
                final v = (c.value + off) % 1;
                return Transform.scale(
                  scale: .8 + v * .65,
                  child: Container(decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: widget.color.withValues(alpha: (1 - v) * .8), width: 2))),
                );
              }),
            child!,
          ]),
          child: widget.child,
        ),
      );
}

enum ScanState { ready, busy, success, failed }

/// The thumb sensor on the payment screen: two crisp concentric rings that breathe,
/// ripples that pulse outward while it is ready, a glowing deep-green core that turns
/// solid green with a check on success, and a red outer ring plus a shake on failure.
class ThumbScanner extends StatefulWidget {
  final ScanState state;
  final double size;
  const ThumbScanner({super.key, required this.state, this.size = 260});
  @override
  State<ThumbScanner> createState() => _ThumbScannerState();
}

class _ThumbScannerState extends State<ThumbScanner> with TickerProviderStateMixin {
  late final AnimationController pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600));
  late final AnimationController shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 520));

  bool get _pulsing => widget.state == ScanState.ready || widget.state == ScanState.busy;

  void _syncPulse() {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_pulsing && !still) {
      if (!pulse.isAnimating) pulse.repeat();
    } else {
      pulse.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncPulse();
  }

  @override
  void didUpdateWidget(ThumbScanner old) {
    super.didUpdateWidget(old);
    if (widget.state == ScanState.failed && old.state != ScanState.failed) shake.forward(from: 0);
    _syncPulse();
  }

  @override
  void dispose() {
    pulse.dispose();
    shake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final s = widget.size;
    final core = s * .54;
    final inner = s * .77;
    final done = widget.state == ScanState.success;
    final failed = widget.state == ScanState.failed;
    final tone = done ? p.ok : p.deep;
    const fade = Duration(milliseconds: 320);

    return AnimatedBuilder(
      animation: Listenable.merge([pulse, shake]),
      builder: (_, _) {
        // Gentle breathing of the rings, plus a damped horizontal shake on failure.
        final breathe = 1 + .02 * math.sin(pulse.value * 2 * math.pi);
        final dx = math.sin(shake.value * math.pi * 6) * 9 * (1 - shake.value);
        return Transform.translate(
          offset: Offset(dx, 0),
          child: SizedBox(
            width: s,
            height: s,
            child: Stack(alignment: Alignment.center, children: [
              // Ripples travel from the core out past the outer ring and fade.
              for (final off in [0.0, .5])
                Builder(builder: (_) {
                  final v = (pulse.value + off) % 1;
                  final d = core + (s - core) * Curves.easeOut.transform(v);
                  return Container(
                    width: d,
                    height: d,
                    decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: tone.withValues(alpha: _pulsing ? (1 - v) * .55 : 0), width: 2)),
                  );
                }),
              // Outer ring: sharp, clearly visible, turns soft red when a scan fails.
              Transform.scale(
                scale: breathe,
                child: AnimatedContainer(
                  duration: fade,
                  width: s * .97,
                  height: s * .97,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: failed ? p.ers : tone.withValues(alpha: .04),
                    border: Border.all(color: failed ? p.er : tone.withValues(alpha: .5), width: failed ? 3 : 2),
                  ),
                ),
              ),
              // Inner ring.
              Transform.scale(
                scale: 1 + (breathe - 1) * .6,
                child: AnimatedContainer(
                  duration: fade,
                  width: inner,
                  height: inner,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: tone.withValues(alpha: .07), border: Border.all(color: tone.withValues(alpha: .75), width: 2)),
                ),
              ),
              // Core: the tactile sensor button with a soft green glow.
              AnimatedContainer(
                duration: fade,
                curve: Curves.easeOut,
                width: core,
                height: core,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: done ? p.ok : p.prs,
                  border: Border.all(color: tone, width: 3),
                  boxShadow: [
                    BoxShadow(color: tone.withValues(alpha: .38), blurRadius: 30, spreadRadius: 2),
                    BoxShadow(color: Colors.black.withValues(alpha: .10), blurRadius: 8, offset: const Offset(0, 4)),
                  ],
                ),
                child: AnimatedSwitcher(
                  duration: fade,
                  transitionBuilder: (c, a) => ScaleTransition(scale: a, child: FadeTransition(opacity: a, child: c)),
                  child: done
                      ? Icon(Icons.check_rounded, key: const ValueKey('ok'), size: core * .56, color: Colors.white)
                      : Icon(Icons.fingerprint, key: const ValueKey('fp'), size: core * .6, color: p.deep),
                ),
              ),
            ]),
          ),
        );
      },
    );
  }
}

// ---------- Keypad and code entry ----------

class CodeDots extends StatelessWidget {
  final int length;
  final int filled;
  const CodeDots({super.key, required this.length, required this.filled});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      for (var i = 0; i < length; i++)
        AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          margin: const EdgeInsets.symmetric(horizontal: 8),
          width: 14,
          height: 14,
          decoration: BoxDecoration(shape: BoxShape.circle, color: i < filled ? p.pr : Colors.transparent, border: Border.all(color: p.pr, width: 2)),
        )
    ]);
  }
}

class Keypad extends StatelessWidget {
  final void Function(String digit) onDigit;
  final VoidCallback onDelete;
  const Keypad({super.key, required this.onDigit, required this.onDelete});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    Widget key(String k) {
      if (k.isEmpty) return const SizedBox();
      return Material(
        color: p.sf2,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => k == 'del' ? onDelete() : onDigit(k),
          child: Center(
            child: k == 'del'
                ? Icon(Icons.backspace_outlined, color: p.tx, semanticLabel: 'Delete')
                : Text(k, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          ),
        ),
      );
    }

    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 2,
      children: [for (final k in ['1', '2', '3', '4', '5', '6', '7', '8', '9', '', '0', 'del']) key(k)],
    );
  }
}

/// Asks for the shop owner PIN (refunds, settings, unlock). True when correct.
Future<bool> askShopPin(BuildContext context, {String title = 'Enter shop PIN'}) async {
  final expect = Pos.read(context).shopPin;
  final ok = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _CodeSheet(title: title, hint: 'Owner PIN', length: 4, check: (c) => c == expect),
  );
  return ok == true;
}

/// Lets the customer type their 4-digit BPay PIN on the terminal. Returns what was typed.
Future<String?> enterCustomerPin(BuildContext context, String name, int amount) => showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      isDismissible: false,
      builder: (_) => _CodeSheet(title: 'Customer: enter BPay PIN', hint: '$name · ${rs(amount)}', length: 4, check: (_) => true, returnCode: true),
    );

/// Asks for a new code twice. Returns the code, or null if cancelled.
Future<String?> askNewCode(BuildContext context, {required int length, required String title}) async {
  String? first;
  final res = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => StatefulBuilder(builder: (ctx, set) {
      return _CodeSheet(
        key: ValueKey(first),
        title: first == null ? title : 'Enter it again',
        hint: first == null ? 'Choose $length digits you will remember' : 'Confirm your new code',
        length: length,
        check: (c) {
          if (first == null) {
            set(() => first = c);
            return null;
          }
          return c == first;
        },
        returnCode: true,
      );
    }),
  );
  return res;
}

class _CodeSheet extends StatefulWidget {
  final String title;
  final String hint;
  final int length;
  final bool? Function(String code) check;
  final bool returnCode;
  const _CodeSheet({super.key, required this.title, required this.hint, required this.length, required this.check, this.returnCode = false});
  @override
  State<_CodeSheet> createState() => _CodeSheetState();
}

class _CodeSheetState extends State<_CodeSheet> {
  String code = '';
  String? error;

  void _digit(String d) {
    if (code.length >= widget.length) return;
    setState(() {
      code += d;
      error = null;
    });
    if (code.length == widget.length) {
      Future.delayed(const Duration(milliseconds: 180), () {
        if (!mounted) return;
        final r = widget.check(code);
        if (r == null) {
          setState(() => code = '');
        } else if (r) {
          Navigator.pop(context, widget.returnCode ? code : true);
        } else {
          setState(() {
            code = '';
            error = widget.returnCode ? 'Codes did not match. Try again.' : 'That does not match. ${widget.hint}.';
          });
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 24 + MediaQuery.of(context).viewPadding.bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(widget.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text(widget.hint, style: TextStyle(color: p.mu)),
        const SizedBox(height: 22),
        CodeDots(length: widget.length, filled: code.length),
        SizedBox(
          height: 34,
          child: Center(child: Text(error ?? '', textAlign: TextAlign.center, style: TextStyle(color: p.er, fontWeight: FontWeight.w700, fontSize: 12.5))),
        ),
        Keypad(onDigit: _digit, onDelete: () => setState(() => code = code.isEmpty ? '' : code.substring(0, code.length - 1))),
      ]),
    );
  }
}

/// A confirmation bottom sheet.
Future<bool> confirmSheet(BuildContext context, {required String title, required String body, required String ok, bool danger = false, IconData? icon, Widget? extra}) async {
  final p = Pal.of(context);
  final r = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 24 + MediaQuery.of(ctx).viewPadding.bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (icon != null) ...[
          Align(alignment: Alignment.centerLeft, child: IconTile(icon, size: 56, bg: danger ? p.ers : p.prs, fg: danger ? p.er : p.pr)),
          const SizedBox(height: 14),
        ],
        Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Text(body, style: TextStyle(color: p.mu, height: 1.5)),
        if (extra != null) ...[const SizedBox(height: 14), extra],
        const SizedBox(height: 18),
        FilledButton(
          style: danger ? FilledButton.styleFrom(backgroundColor: p.er, foregroundColor: Colors.white) : null,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(ok),
        ),
        const SizedBox(height: 8),
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
      ]),
    ),
  );
  return r == true;
}

class Seg extends StatelessWidget {
  final List<String> options;
  final String value;
  final ValueChanged<String> onChanged;
  const Seg({super.key, required this.options, required this.value, required this.onChanged});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: p.sf2, borderRadius: BorderRadius.circular(14)),
      child: Row(children: [
        for (final o in options)
          Expanded(
            child: GestureDetector(
              onTap: () => onChanged(o),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: o == value ? p.sf : Colors.transparent,
                  borderRadius: BorderRadius.circular(11),
                  boxShadow: o == value ? [BoxShadow(color: Colors.black.withValues(alpha: .08), blurRadius: 3)] : null,
                ),
                child: Text(o, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: o == value ? p.tx : p.mu)),
              ),
            ),
          )
      ]),
    );
  }
}

class ChipButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const ChipButton(this.label, {super.key, required this.selected, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Padding(
      padding: const EdgeInsets.only(right: 8, bottom: 8),
      child: Material(
        color: selected ? p.pr : p.sf,
        shape: StadiumBorder(side: BorderSide(color: selected ? p.pr : p.ln, width: 1.5)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Text(label, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: selected ? p.onPr : p.tx)),
          ),
        ),
      ),
    );
  }
}

/// Screen scaffold with consistent padding.
class Screen extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final List<Widget>? actions;
  final Widget? bottom;
  const Screen({super.key, required this.title, required this.children, this.actions, this.bottom});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title), actions: actions),
        body: SafeArea(
          top: false,
          child: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 28), children: children),
        ),
        bottomNavigationBar: bottom == null
            ? null
            : SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 12), child: bottom)),
      );
}

const gap8 = SizedBox(height: 8);
const gap12 = SizedBox(height: 12);
const gap16 = SizedBox(height: 16);
const gap24 = SizedBox(height: 24);
