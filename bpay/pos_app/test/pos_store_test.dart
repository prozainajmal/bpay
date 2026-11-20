import 'package:bpay_pos/store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late PosStore s;
  Customer c(String name) => s.customers.firstWhere((x) => x.name == name);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    s = PosStore();
    await s.load();
  });

  test('activation codes', () {
    expect(s.activate('WRONG'), isNotNull);
    expect(s.activate('7k4-29q'), isNull);
    expect(s.shop!.name, 'Hassan Medical Store');
  });

  test('thumb payment rules', () {
    s.activate('7K4-29Q');
    final ahmed = c('Ahmed Raza');
    expect(s.pay(c: ahmed, amount: 1180).status, 'Approved');
    expect(ahmed.balance, 8500 - 1180);
    expect(s.pay(c: ahmed, amount: 6000).reason, 'BPay PIN required');
    expect(s.pay(c: ahmed, amount: 6000, pin: '9999').reason, 'Wrong BPay PIN');
    expect(s.pay(c: ahmed, amount: 30000, pin: '1234').reason, contains('not allowed'));
    expect(s.pay(c: c('Bilal Hussain'), amount: 100).reason, contains('frozen'));
    expect(s.pay(c: c('Ayesha Siddiqui'), amount: 100).reason, contains('not registered'));
    expect(s.pay(c: c('Usman Ali'), amount: 5000).reason, contains('Insufficient'));
    // Duress finger: approved on screen, held by BPay
    expect(s.pay(c: c('Fatima Khan'), amount: 500, duress: true).status, 'On hold');
    expect(s.todaySales, 1180);
  });

  test('refund, cash agent and settlement', () {
    s.activate('7K4-29Q');
    final ahmed = c('Ahmed Raza');
    final sale = s.pay(c: ahmed, amount: 2000);
    s.refund(s.saleByRef(sale.ref)!, 'Wrong item');
    expect(ahmed.balance, 8500);
    expect(s.todaySales, 0);

    s.pay(c: ahmed, amount: 1000);
    expect(s.cash(c: ahmed, amount: 3000, withdrawal: true, pin: '1234').status, 'Approved');
    expect(s.cash(c: ahmed, amount: 500, withdrawal: false, pin: '1234').status, 'Approved');
    expect(s.cashInDrawer, 50000 - 3000 + 500);
    // 1000 sale − 10 fee + 20 + 10 commission + 3000 out − 500 in
    expect(s.tonightPayout, 1000 - 10 + 30 + 3000 - 500);
  });

  test('saved to local storage', () async {
    s.activate('AMG-042');
    s.pay(c: c('Ahmed Raza'), amount: 700);
    await Future<void>.delayed(Duration.zero);
    final again = PosStore();
    await again.load();
    expect(again.shop!.terminal, 'T-0042');
    expect(again.sales.first.amount, 700);
  });
}
