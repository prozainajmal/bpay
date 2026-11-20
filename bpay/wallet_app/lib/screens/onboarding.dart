import 'dart:async';

import 'package:flutter/material.dart';

import '../theme.dart';
import '../ui.dart';
import 'home.dart';

void _replaceAll(BuildContext c, Widget w) =>
    Navigator.of(c).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => w), (_) => false);

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Timer(const Duration(milliseconds: 1500), _next);
  }

  void _next() {
    if (!mounted) return;
    final s = Wallet.read(context);
    if (!s.loaded) {
      Timer(const Duration(milliseconds: 200), _next);
      return;
    }
    _replaceAll(context, s.onboarded ? const LoginScreen() : const IntroScreen());
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: BP.balanceCard,
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Ripple(size: 110, color: BP.accent, child: Icon(Icons.fingerprint, size: 58, color: BP.accent)),
            const SizedBox(height: 18),
            const Text('BPay', style: TextStyle(color: Colors.white, fontSize: 44, fontWeight: FontWeight.w800, letterSpacing: -1)),
            Text('Your thumb is your wallet', style: TextStyle(color: Colors.white.withValues(alpha: .8))),
          ]),
        ),
      );
}

class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});
  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  final ctrl = PageController();
  int i = 0;
  static const cards = [
    (Icons.fingerprint, 'Pay with your thumb', 'Place your thumb on any BPay terminal. Your identity is checked against NADRA in under a second.'),
    (Icons.storefront_outlined, 'No card, no phone needed at the shop', 'Leave your wallet and phone at home. Your thumb is all you need at the counter.'),
    (Icons.shield_outlined, 'You stay in control', 'Set daily limits, choose a duress finger and freeze Thumb Pay instantly from the app.'),
  ];

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
          child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('BPay', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20, color: p.pr)),
              TextButton(onPressed: () => push(context, const LoginScreen()), child: const Text('Log in')),
            ]),
            Expanded(
              child: PageView(
                controller: ctrl,
                onPageChanged: (v) => setState(() => i = v),
                children: [
                  for (final c in cards)
                    Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Container(
                        width: 220,
                        height: 220,
                        decoration: BoxDecoration(color: p.prs, borderRadius: BorderRadius.circular(64)),
                        child: Icon(c.$1, size: 104, color: p.pr),
                      ),
                      const SizedBox(height: 28),
                      Text(c.$2, textAlign: TextAlign.center, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, height: 1.15)),
                      const SizedBox(height: 12),
                      Text(c.$3, textAlign: TextAlign.center, style: TextStyle(color: p.mu, fontSize: 15, height: 1.5)),
                    ]),
                ],
              ),
            ),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var k = 0; k < 3; k++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.all(3),
                  width: k == i ? 24 : 8,
                  height: 8,
                  decoration: BoxDecoration(color: k == i ? p.pr : p.ln, borderRadius: BorderRadius.circular(99)),
                )
            ]),
            gap24,
            FilledButton(
              onPressed: () => i < 2
                  ? ctrl.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeOut)
                  : push(context, const PhoneScreen()),
              child: Text(i < 2 ? 'Next' : 'Create my account'),
            ),
          ]),
        ),
      ),
    );
  }
}

class _StepScaffold extends StatelessWidget {
  final String title;
  final String step;
  final List<Widget> children;
  final Widget? bottom;
  const _StepScaffold({required this.title, required this.step, required this.children, this.bottom});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title), actions: [
          Padding(padding: const EdgeInsets.only(right: 16), child: Center(child: Text(step, style: TextStyle(color: Pal.of(context).mu))))
        ]),
        body: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: children),
        bottomNavigationBar: bottom == null ? null : SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(20, 8, 20, 12), child: bottom)),
      );
}

/// Data collected during sign-up.
class SignUp {
  String phone = '';
  String name = '';
  String cnic = '';
  String passcode = '';
}

class PhoneScreen extends StatefulWidget {
  const PhoneScreen({super.key});
  @override
  State<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends State<PhoneScreen> {
  final c = TextEditingController();
  String? err;

  void _go() {
    final d = c.text.replaceAll(RegExp(r'\D'), '');
    if (d.length != 10 || !d.startsWith('3')) {
      setState(() => err = 'Enter a 10-digit mobile number starting with 3');
      return;
    }
    final su = SignUp()..phone = '${d.substring(0, 3)} ${d.substring(3)}';
    push(context, OtpScreen(su: su));
  }

  @override
  Widget build(BuildContext context) => _StepScaffold(
        title: 'Create account',
        step: '1 of 6',
        bottom: FilledButton(onPressed: _go, child: const Text('Send code')),
        children: [
          const Text("What's your mobile number?", style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          gap8,
          Text('It becomes your Raast ID. We will send a 6-digit code to verify it.', style: TextStyle(color: Pal.of(context).mu)),
          gap24,
          TextField(
            controller: c,
            keyboardType: TextInputType.phone,
            autofocus: true,
            decoration: InputDecoration(labelText: 'Mobile number', prefixText: '+92  ', hintText: '300 1234567', errorText: err),
            onSubmitted: (_) => _go(),
          ),
        ],
      );
}

class OtpScreen extends StatefulWidget {
  final SignUp su;
  const OtpScreen({super.key, required this.su});
  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  String code = '';
  String? err;
  int left = 30;
  Timer? t;

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    t?.cancel();
    left = 30;
    t = Timer.periodic(const Duration(seconds: 1), (x) {
      if (!mounted) return;
      setState(() => left = left > 0 ? left - 1 : 0);
    });
  }

  @override
  void dispose() {
    t?.cancel();
    super.dispose();
  }

  void _digit(String d) {
    if (code.length >= 6) return;
    setState(() {
      code += d;
      err = null;
    });
    if (code.length == 6) {
      Future.delayed(const Duration(milliseconds: 200), () {
        if (!mounted) return;
        if (code == '000000') {
          push(context, CreatePasscodeScreen(su: widget.su));
          setState(() => code = '');
        } else {
          setState(() {
            code = '';
            err = 'Incorrect code. Try again.';
          });
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return _StepScaffold(title: 'Verify number', step: '2 of 6', children: [
      const Text('Enter the code', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
      gap8,
      Text('Sent by SMS to +92 ${widget.su.phone}.', style: TextStyle(color: p.mu)),
      gap24,
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        for (var i = 0; i < 6; i++)
          Container(
            width: 46,
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: p.sf, borderRadius: BorderRadius.circular(14), border: Border.all(color: i < code.length ? p.pr : p.ln, width: 1.5)),
            child: Text(i < code.length ? code[i] : '', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          )
      ]),
      SizedBox(height: 30, child: Center(child: Text(err ?? '', style: TextStyle(color: p.er, fontWeight: FontWeight.w700)))),
      Center(
        child: TextButton(
          onPressed: left > 0
              ? null
              : () {
                  _start();
                  toast(context, 'New code sent to +92 ${widget.su.phone}');
                },
          child: Text(left > 0 ? 'Resend code in 0:${left.toString().padLeft(2, '0')}' : 'Resend code'),
        ),
      ),
      gap12,
      Keypad(onDigit: _digit, onDelete: () => setState(() => code = code.isEmpty ? '' : code.substring(0, code.length - 1))),
    ]);
  }
}

class CreatePasscodeScreen extends StatefulWidget {
  final SignUp su;
  const CreatePasscodeScreen({super.key, required this.su});
  @override
  State<CreatePasscodeScreen> createState() => _CreatePasscodeScreenState();
}

class _CreatePasscodeScreenState extends State<CreatePasscodeScreen> {
  String code = '';
  String? first;
  String? err;

  void _digit(String d) {
    if (code.length >= 6) return;
    setState(() {
      code += d;
      err = null;
    });
    if (code.length < 6) return;
    Future.delayed(const Duration(milliseconds: 200), () {
      if (!mounted) return;
      if (first == null) {
        if (code == '000000' || code == '111111') {
          setState(() {
            err = 'Too easy to guess. Choose another.';
            code = '';
          });
          return;
        }
        setState(() {
          first = code;
          code = '';
        });
      } else if (code == first) {
        widget.su.passcode = code;
        push(context, BiometricScreen(su: widget.su));
      } else {
        setState(() {
          first = null;
          code = '';
          err = 'Passcodes did not match. Start again.';
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) => _StepScaffold(title: 'App passcode', step: '3 of 6', children: [
        Text(first == null ? 'Create a 6-digit passcode' : 'Enter it again', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
        gap8,
        Text('You will use it to open the app and approve changes. Avoid your birth year.', style: TextStyle(color: Pal.of(context).mu)),
        const SizedBox(height: 32),
        CodeDots(length: 6, filled: code.length),
        SizedBox(height: 40, child: Center(child: Text(err ?? '', style: TextStyle(color: Pal.of(context).er, fontWeight: FontWeight.w700)))),
        Keypad(onDigit: _digit, onDelete: () => setState(() => code = code.isEmpty ? '' : code.substring(0, code.length - 1))),
      ]);
}

class BiometricScreen extends StatelessWidget {
  final SignUp su;
  const BiometricScreen({super.key, required this.su});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return _StepScaffold(
      title: 'Phone login',
      step: '3 of 6',
      bottom: Column(mainAxisSize: MainAxisSize.min, children: [
        FilledButton(onPressed: () => push(context, KycScreen(su: su, bio: true)), child: const Text('Turn on')),
        TextButton(onPressed: () => push(context, KycScreen(su: su, bio: false)), child: const Text('Not now')),
      ]),
      children: [
        const SizedBox(height: 40),
        Align(alignment: Alignment.centerLeft, child: IconTile(Icons.face_retouching_natural, size: 96)),
        gap24,
        const Text('Unlock BPay with Face ID or fingerprint', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
        gap12,
        Text('This only unlocks the app on this phone. It is separate from Thumb Pay, which is registered at a BPay shop and verified with NADRA.',
            style: TextStyle(color: p.mu, height: 1.5)),
      ],
    );
  }
}

class KycScreen extends StatefulWidget {
  final SignUp su;
  final bool bio;
  const KycScreen({super.key, required this.su, required this.bio});
  @override
  State<KycScreen> createState() => _KycScreenState();
}

class _KycScreenState extends State<KycScreen> {
  final name = TextEditingController();
  final cnic = TextEditingController();
  final issue = TextEditingController();
  final dob = TextEditingController();
  final mother = TextEditingController();
  bool tried = false;

  bool get cnicOk => RegExp(r'^\d{5}-\d{7}-\d$').hasMatch(cnic.text);

  void _go() {
    setState(() => tried = true);
    if (name.text.trim().length < 3 || !cnicOk || issue.text.isEmpty || dob.text.isEmpty || mother.text.trim().length < 2) return;
    widget.su
      ..name = name.text.trim()
      ..cnic = cnic.text;
    push(context, VerifyingScreen(su: widget.su));
  }

  @override
  Widget build(BuildContext context) => _StepScaffold(
        title: 'Your identity',
        step: '4 of 6',
        bottom: FilledButton(onPressed: _go, child: const Text('Verify with NADRA')),
        children: [
          Row(children: [
            Expanded(child: Text('Enter details exactly as on your CNIC.', style: TextStyle(color: Pal.of(context).mu))),
          ]),
          gap12,
          TextField(controller: name, decoration: InputDecoration(labelText: 'Full name', errorText: tried && name.text.trim().length < 3 ? 'Enter your full name' : null)),
          gap12,
          TextField(
            controller: cnic,
            keyboardType: TextInputType.number,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'CNIC number',
              hintText: '35202-1234567-3',
              errorText: (tried || cnic.text.length > 14) && !cnicOk ? 'Use the format 12345-1234567-1' : null,
            ),
          ),
          gap12,
          Row(children: [
            Expanded(child: TextField(controller: issue, decoration: InputDecoration(labelText: 'CNIC issue date', hintText: 'DD/MM/YYYY', errorText: tried && issue.text.isEmpty ? 'Required' : null))),
            const SizedBox(width: 12),
            Expanded(child: TextField(controller: dob, decoration: InputDecoration(labelText: 'Date of birth', hintText: 'DD/MM/YYYY', errorText: tried && dob.text.isEmpty ? 'Required' : null))),
          ]),
          gap12,
          TextField(controller: mother, decoration: InputDecoration(labelText: "Mother's name", errorText: tried && mother.text.trim().length < 2 ? 'Required' : null)),
        ],
      );
}

class VerifyingScreen extends StatefulWidget {
  final SignUp su;
  const VerifyingScreen({super.key, required this.su});
  @override
  State<VerifyingScreen> createState() => _VerifyingScreenState();
}

class _VerifyingScreenState extends State<VerifyingScreen> {
  bool done = false;
  @override
  void initState() {
    super.initState();
    Timer(const Duration(milliseconds: 2400), () => mounted ? setState(() => done = true) : null);
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (!done) ...[
              Ripple(size: 110, color: p.pr, child: Icon(Icons.shield_outlined, size: 50, color: p.pr)),
              gap24,
              const Text('Verifying with NADRA…', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              gap8,
              Text("Matching your name, CNIC and mother's name.", style: TextStyle(color: p.mu)),
            ] else ...[
              const SuccessCheck(),
              gap24,
              const Text('Identity verified', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              gap8,
              Text('${widget.su.name} · CNIC ${widget.su.cnic}', style: TextStyle(color: p.mu)),
              gap24,
              FilledButton(onPressed: () => push(context, CaptureScreen(su: widget.su)), child: const Text('Next: photograph your CNIC')),
            ],
          ]),
        ),
      ),
    );
  }
}

/// CNIC front, back and selfie, all on one screen with a step state.
class CaptureScreen extends StatefulWidget {
  final SignUp su;
  const CaptureScreen({super.key, required this.su});
  @override
  State<CaptureScreen> createState() => _CaptureScreenState();
}

class _CaptureScreenState extends State<CaptureScreen> {
  int stage = 0; // 0 front, 1 back, 2 selfie
  String state = 'idle'; // idle, blurry, ok
  bool frontBlurredOnce = false;
  int selfieStep = 0;
  Timer? t;

  @override
  void dispose() {
    t?.cancel();
    super.dispose();
  }

  void _capture() {
    if (stage == 0 && !frontBlurredOnce) {
      setState(() {
        state = 'blurry';
        frontBlurredOnce = true;
      });
      return;
    }
    setState(() => state = 'ok');
  }

  void _next() {
    if (stage < 2) {
      setState(() {
        stage++;
        state = 'idle';
      });
      if (stage == 2) {
        selfieStep = 0;
        t = Timer.periodic(const Duration(milliseconds: 1500), (x) {
          if (!mounted) return;
          setState(() => selfieStep++);
          if (selfieStep >= 3) x.cancel();
        });
      }
    } else {
      push(context, AccountReadyScreen(su: widget.su));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final titles = ['CNIC front', 'CNIC back', 'Selfie check'];
    final prompts = ['Look straight at the camera', 'Blink slowly', 'Turn your head left', 'Liveness confirmed'];
    final selfieDone = stage == 2 && selfieStep >= 3;
    return _StepScaffold(
      title: titles[stage],
      step: stage < 2 ? '5 of 6' : '6 of 6',
      bottom: stage < 2
          ? (state == 'ok' ? FilledButton(onPressed: _next, child: Text(stage == 0 ? 'Continue to back side' : 'Continue to selfie')) : FilledButton.icon(onPressed: _capture, icon: const Icon(Icons.photo_camera_outlined), label: Text(state == 'blurry' ? 'Retake' : 'Capture')))
          : FilledButton(onPressed: selfieDone ? _next : null, child: const Text('Finish')),
      children: [
        Container(
          height: stage == 2 ? 420 : 360,
          decoration: BoxDecoration(color: const Color(0xFF0B0F0E), borderRadius: BorderRadius.circular(24)),
          alignment: Alignment.center,
          child: stage < 2
              ? Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    width: 290,
                    height: 184,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(width: 3, color: state == 'blurry' ? const Color(0xFFF06A5E) : state == 'ok' ? const Color(0xFF4CC98A) : Colors.white70),
                    ),
                    alignment: Alignment.center,
                    child: state == 'idle'
                        ? Text('Place the ${stage == 0 ? 'front' : 'back'} of your CNIC here', style: const TextStyle(color: Colors.white70))
                        : Opacity(
                            opacity: state == 'blurry' ? .35 : 1,
                            child: Container(
                              width: 260,
                              height: 154,
                              decoration: BoxDecoration(color: const Color(0xFF1F4A40), borderRadius: BorderRadius.circular(10)),
                              child: const Icon(Icons.badge_outlined, color: Colors.white54, size: 54),
                            ),
                          ),
                  ),
                  gap12,
                  const Text('Good light, no glare, all four corners visible', style: TextStyle(color: Colors.white70, fontSize: 13)),
                ])
              : Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    width: 230,
                    height: 290,
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.all(Radius.elliptical(115, 145)),
                      border: Border.all(width: 4, color: selfieDone ? const Color(0xFF4CC98A) : Colors.white70),
                    ),
                    child: const Icon(Icons.face, color: Colors.white24, size: 120),
                  ),
                  gap16,
                  Text(prompts[selfieStep.clamp(0, 3)], style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                ]),
        ),
        gap16,
        if (state == 'blurry')
          BPCard(color: p.ers, border: Colors.transparent, child: Row(children: [Icon(Icons.error_outline, color: p.er), const SizedBox(width: 10), Expanded(child: Text('Too blurry, retake. Hold your phone steady.', style: TextStyle(color: p.er, fontWeight: FontWeight.w700)))])),
        if (state == 'ok')
          BPCard(color: p.oks, border: Colors.transparent, child: Row(children: [Icon(Icons.check_circle_outline, color: p.ok), const SizedBox(width: 10), Expanded(child: Text('Clear photo. Details are readable.', style: TextStyle(color: p.ok, fontWeight: FontWeight.w700)))])),
      ],
    );
  }
}

class AccountReadyScreen extends StatelessWidget {
  final SignUp su;
  const AccountReadyScreen({super.key, required this.su});

  void _finish(BuildContext c, bool upgrade) {
    final s = Wallet.read(c);
    s.completeOnboarding(phone: su.phone, name: su.name, cnic: su.cnic, passcode: su.passcode);
    if (upgrade) s.upgrade();
    _replaceAll(c, const HomeShell());
    toast(c, upgrade ? 'Upgraded to Level 2 · Full' : 'Welcome to BPay, ${su.name.split(' ').first}');
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    const rows = [
      ('Daily limit', 'Rs 25,000', 'Rs 500,000'),
      ('Monthly limit', 'Rs 50,000', 'Rs 1,000,000'),
      ('Max balance', 'Rs 200,000', 'No cap'),
      ('Thumb Pay', 'Up to Rs 5,000', 'Up to Rs 25,000'),
      ('Upgrade needs', '—', 'Thumb at a BPay shop'),
    ];
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(20), children: [
          gap24,
          const Align(alignment: Alignment.centerLeft, child: SuccessCheck(size: 76)),
          gap16,
          const Text('Your BPay account is ready', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
          gap8,
          Row(children: [Pill.info(context, 'Level 1 · Basic'), const SizedBox(width: 8), Text('Raast ID +92 ${su.phone}', style: TextStyle(color: p.mu))]),
          gap16,
          BPCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Table(
              columnWidths: const {0: FlexColumnWidth(1.2)},
              children: [
                TableRow(children: [
                  const SizedBox(),
                  Padding(padding: const EdgeInsets.all(8), child: Text('Level 1', style: TextStyle(color: p.mu, fontWeight: FontWeight.w800, fontSize: 12))),
                  Padding(padding: const EdgeInsets.all(8), child: Text('Level 2', style: TextStyle(color: p.mu, fontWeight: FontWeight.w800, fontSize: 12))),
                ]),
                for (final r in rows)
                  TableRow(decoration: BoxDecoration(border: Border(top: BorderSide(color: p.ln))), children: [
                    Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Text(r.$1, style: TextStyle(color: p.mu, fontSize: 13))),
                    Padding(padding: const EdgeInsets.all(8), child: Text(r.$2, style: const TextStyle(fontSize: 13))),
                    Padding(padding: const EdgeInsets.all(8), child: Text(r.$3, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: p.pr))),
                  ]),
              ],
            ),
          ),
          gap24,
          FilledButton(onPressed: () => _finish(context, true), child: const Text('Upgrade to Level 2')),
          TextButton(onPressed: () => _finish(context, false), child: const Text('Go to my wallet')),
        ]),
      ),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  String code = '';
  String? err;

  void _digit(String d) {
    if (code.length >= 6) return;
    setState(() {
      code += d;
      err = null;
    });
    if (code.length == 6) {
      Future.delayed(const Duration(milliseconds: 180), () {
        if (!mounted) return;
        if (code == Wallet.read(context).passcode) {
          _replaceAll(context, const HomeShell());
        } else {
          setState(() {
            code = '';
            err = 'Wrong passcode. Try again.';
          });
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Wallet.of(context);
    final p = Pal.of(context);
    final initials = s.name.split(' ').map((w) => w.isEmpty ? '' : w[0]).take(2).join();
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(24, 40, 24, 24), children: [
          Center(child: Avatar(initials, size: 72)),
          gap16,
          Text('Welcome back, ${s.name.split(' ').first}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          gap8,
          Text('Enter your passcode', textAlign: TextAlign.center, style: TextStyle(color: p.mu)),
          gap24,
          CodeDots(length: 6, filled: code.length),
          SizedBox(height: 40, child: Center(child: Text(err ?? '', style: TextStyle(color: p.er, fontWeight: FontWeight.w700)))),
          Keypad(onDigit: _digit, onDelete: () => setState(() => code = code.isEmpty ? '' : code.substring(0, code.length - 1))),
          gap12,
          if (s.bioLogin) TextButton.icon(onPressed: () => _replaceAll(context, const HomeShell()), icon: const Icon(Icons.face), label: const Text('Use Face ID / fingerprint')),
          TextButton(onPressed: () => _replaceAll(context, const IntroScreen()), child: const Text('Not you? Create a new account')),
        ]),
      ),
    );
  }
}
