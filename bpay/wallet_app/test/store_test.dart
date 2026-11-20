import 'package:bpay_wallet/models.dart';
import 'package:bpay_wallet/store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late WalletStore s;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    s = WalletStore();
    await s.load();
  });

  test('demo data matches the brief', () {
    expect(s.balance, 8500);
    expect(s.pot, 22000);
    expect(s.dailyLimit, 25000);
    expect(s.usedToday, 2350);
    expect(s.txns.first.ref, 'BP2611-48213');
  });

  test('thumb purchase rules', () {
    final shop = merchants.first;
    // Up to Rs 5,000: thumb only
    expect(s.thumbPurchase(shop, 640).error, isNull);
    expect(s.balance, 8500 - 640);
    // Above Rs 5,000 needs the PIN
    expect(s.thumbPurchase(shop, 6000).error, contains('PIN'));
    expect(s.thumbPurchase(shop, 6000, pinEntered: '9999').error, contains('Wrong'));
    s.topUp(method: 'raast', detail: 'test', amount: 20000);
    expect(s.thumbPurchase(shop, 6000, pinEntered: '1234').error, isNull);
    // Above Rs 25,000 never allowed
    expect(s.thumbPurchase(shop, 26000, pinEntered: '1234').error, contains('not allowed'));
    // Daily limit
    s.setLimit(10000);
    expect(s.thumbPurchase(shop, 2000).error, contains('daily limit'));
    // Frozen
    s.setLimit(25000);
    s.freeze();
    expect(s.thumbPurchase(shop, 100).error, contains('frozen'));
  });

  test('send, withdraw and savings update balances and history', () {
    final n = s.txns.length;
    s.sendMoney(to: 'Fatima Khan', detail: 'BPay', amount: 1000, purpose: 'Gift');
    s.withdraw(s.banks.first, 500);
    s.potAdd(1000);
    s.potMove(3000);
    expect(s.balance, 8500 - 1000 - 500 - 1000 + 3000);
    expect(s.pot, 22000 + 1000 - 3000);
    expect(s.txns.length, n + 4);
    expect(s.validateOut(999999), isNotNull);
  });

  test('changes persist to local storage', () async {
    s.sendMoney(to: 'Usman Ali', detail: 'BPay', amount: 700, purpose: 'Rent');
    await Future<void>.delayed(Duration.zero);
    final again = WalletStore();
    await again.load();
    expect(again.balance, 7800);
    expect(again.txns.first.title, 'Usman Ali');
  });
}
