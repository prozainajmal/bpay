import 'package:bpay_pos/screens/sale.dart';
import 'package:bpay_pos/store.dart';
import 'package:bpay_pos/theme.dart';
import 'package:bpay_pos/ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<PosStore> open(WidgetTester t, int amount) async {
    SharedPreferences.setMockInitialValues({});
    final s = PosStore();
    await t.runAsync(s.load);
    s.activate('7K4-29Q');
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 2.75;
    addTearDown(t.view.reset);
    await t.pumpWidget(Pos(
      store: s,
      child: MaterialApp(
        theme: buildTheme(false),
        home: Builder(builder: (c) => Scaffold(body: Center(child: FilledButton(onPressed: () => Navigator.push(c, MaterialPageRoute(builder: (_) => ScanScreen(amount: amount))), child: const Text('go'))))),
      ),
    ));
    await t.tap(find.text('go'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    return s;
  }

  Future<void> wait(WidgetTester t, int ms) async {
    for (var i = 0; i < ms ~/ 50; i++) {
      await t.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets('no mobile number field; amount shown; thumb pays', (t) async {
    await open(t, 2350);
    expect(find.byType(TextField), findsNothing);
    expect(find.textContaining('thumb is enough'), findsNothing);
    expect(find.text('Charge Rs 2,350'), findsOneWidget);
    expect(find.text('Rs 2,350'), findsOneWidget);
    expect(find.text('Customer places thumb on the sensor'), findsOneWidget);

    await t.tap(find.byIcon(Icons.fingerprint));
    await wait(t, 1900);
    expect(find.text('Thumb matched · Ahmed R.'), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    await wait(t, 1200);
    expect(find.text('Payment approved'), findsOneWidget);
  });

  testWidgets('unrecognised thumb shows the failed state, then resets', (t) async {
    await open(t, 2350);
    await t.tap(find.byIcon(Icons.fingerprint));
    await t.pump(const Duration(milliseconds: 50));
    await t.tap(find.byIcon(Icons.fingerprint));
    await wait(t, 1600);
    expect(find.text('Thumb not recognised. Try again.'), findsOneWidget);
    await wait(t, 2600);
    expect(find.text('Customer places thumb on the sensor'), findsOneWidget);
  });
}
