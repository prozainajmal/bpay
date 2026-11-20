import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'theme.dart';

/// Thumb Pay platform rules.
const thumbOnlyMax = 5000;
const thumbPayCap = 25000;

/// The whole wallet state. Every change is saved to local storage
/// (SharedPreferences: localStorage on web, app storage on phones).
class WalletStore extends ChangeNotifier {
  static const _key = 'bpay_wallet_v1';
  final _rnd = Random();
  SharedPreferences? _prefs;
  bool loaded = false;

  // Account
  bool onboarded = true;
  String name = 'Ahmed Raza';
  String phone = '300 1234567';
  String cnic = '35202-1234567-3';
  int level = 2;
  String passcode = '123456';
  String pin = '1234';
  bool bioLogin = true;
  bool dark = false;

  // Money
  int balance = 8500;
  int pot = 22000;
  String goalName = 'Eid shopping';
  int goalTarget = 30000;
  bool hideBalance = false;

  // Thumb Pay
  bool thumbActive = true;
  bool thumbOn = true;
  bool frozen = false;
  int dailyLimit = 25000;
  String payFrom = 'Main Wallet';
  String? duress;
  final registeredFingers = <String>{'L1', 'L2', 'R1', 'R2'};

  List<Txn> txns = [];
  List<Notif> notifs = [];
  List<BankAcct> banks = [];
  List<Map<String, dynamic>> disputes = [];
  List<Map<String, dynamic>> chat = [];
  List<Map<String, dynamic>> devices = [];
  Map<String, bool> notifPrefs = {'pay': true, 'thumb': true, 'recv': true, 'security': true, 'promo': false};

  /// Banner shown at the top of the app for a new alert.
  final banner = ValueNotifier<Notif?>(null);

  // ---------- persistence ----------
  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs!.getString(_key);
    if (raw == null) {
      _seed();
      await _save();
    } else {
      try {
        _fromJson(jsonDecode(raw));
      } catch (_) {
        _seed();
      }
    }
    loaded = true;
    notifyListeners();
  }

  Future<void> _save() async {
    await _prefs?.setString(_key, jsonEncode(_toJson()));
  }

  void _changed() {
    notifyListeners();
    _save();
  }

  Map<String, dynamic> _toJson() => {
        'onboarded': onboarded,
        'name': name,
        'phone': phone,
        'cnic': cnic,
        'level': level,
        'passcode': passcode,
        'pin': pin,
        'bioLogin': bioLogin,
        'dark': dark,
        'balance': balance,
        'pot': pot,
        'goalName': goalName,
        'goalTarget': goalTarget,
        'hideBalance': hideBalance,
        'thumbActive': thumbActive,
        'thumbOn': thumbOn,
        'frozen': frozen,
        'dailyLimit': dailyLimit,
        'payFrom': payFrom,
        'duress': duress,
        'fingers': registeredFingers.toList(),
        'txns': txns.map((t) => t.toJson()).toList(),
        'notifs': notifs.map((n) => n.toJson()).toList(),
        'banks': banks.map((b) => b.toJson()).toList(),
        'disputes': disputes,
        'chat': chat,
        'devices': devices,
        'notifPrefs': notifPrefs,
      };

  void _fromJson(Map<String, dynamic> j) {
    onboarded = j['onboarded'] ?? true;
    name = j['name'];
    phone = j['phone'];
    cnic = j['cnic'];
    level = j['level'];
    passcode = j['passcode'];
    pin = j['pin'];
    bioLogin = j['bioLogin'];
    dark = j['dark'] ?? false;
    balance = j['balance'];
    pot = j['pot'];
    goalName = j['goalName'];
    goalTarget = j['goalTarget'];
    hideBalance = j['hideBalance'] ?? false;
    thumbActive = j['thumbActive'];
    thumbOn = j['thumbOn'];
    frozen = j['frozen'];
    dailyLimit = j['dailyLimit'];
    payFrom = j['payFrom'];
    duress = j['duress'];
    registeredFingers
      ..clear()
      ..addAll(List<String>.from(j['fingers']));
    txns = (j['txns'] as List).map((e) => Txn.fromJson(Map<String, dynamic>.from(e))).toList();
    notifs = (j['notifs'] as List).map((e) => Notif.fromJson(Map<String, dynamic>.from(e))).toList();
    banks = (j['banks'] as List).map((e) => BankAcct.fromJson(Map<String, dynamic>.from(e))).toList();
    disputes = List<Map<String, dynamic>>.from((j['disputes'] as List).map((e) => Map<String, dynamic>.from(e)));
    chat = List<Map<String, dynamic>>.from((j['chat'] as List).map((e) => Map<String, dynamic>.from(e)));
    devices = List<Map<String, dynamic>>.from((j['devices'] as List).map((e) => Map<String, dynamic>.from(e)));
    notifPrefs = Map<String, bool>.from(j['notifPrefs']);
  }

  /// Starting data. Dates are relative to the first launch so "today" stays meaningful.
  void _seed() {
    final keepDark = dark;
    final now = DateTime.now();
    DateTime at(int daysAgo, int h, int m) => DateTime(now.year, now.month, now.day - daysAgo, h, m);
    onboarded = true;
    name = 'Ahmed Raza';
    phone = '300 1234567';
    cnic = '35202-1234567-3';
    level = 2;
    passcode = '123456';
    pin = '1234';
    bioLogin = true;
    balance = 8500;
    pot = 22000;
    goalName = 'Eid shopping';
    goalTarget = 30000;
    hideBalance = false;
    thumbActive = true;
    thumbOn = true;
    frozen = false;
    dailyLimit = 25000;
    payFrom = 'Main Wallet';
    duress = null;
    registeredFingers
      ..clear()
      ..addAll({'L1', 'L2', 'R1', 'R2'});
    txns = [
      Txn(id: 't1', type: TxType.thumb, title: 'Al-Madina General Store', sub: 'Thumb Pay · Gulberg, Lahore', amount: -2350, at: at(0, 14, 32), ref: 'BP2611-48213', method: 'Thumb Pay · right thumb', category: 'Groceries', terminal: 'T-0042'),
      Txn(id: 't2', type: TxType.recv, title: 'Fatima Khan', sub: 'Received · BPay', amount: 3000, at: at(0, 11, 5), ref: 'BP2611-47102', method: 'BPay transfer'),
      Txn(id: 't3', type: TxType.bill, title: 'City Power Co.', sub: 'Electricity bill', amount: -4180, at: at(1, 19, 40), ref: 'BP2611-45530', method: 'Bill payment', category: 'Bills'),
      Txn(id: 't4', type: TxType.topup, title: 'Top up via Raast', sub: 'From Partner Bank', amount: 10000, at: at(1, 9, 12), ref: 'BP2611-44018', method: 'Raast transfer', category: 'Top-ups'),
      Txn(id: 't5', type: TxType.load, title: 'Mobile load', sub: 'Jazz · +92 300 1234567', amount: -500, at: at(2, 20, 15), ref: 'BP2611-41877', method: 'Mobile load', category: 'Bills'),
      Txn(id: 't6', type: TxType.thumb, title: 'Al-Madina General Store', sub: 'Thumb Pay · Gulberg, Lahore', amount: -860, at: at(4, 18, 18), ref: 'BP2611-39264', method: 'Thumb Pay · right thumb', category: 'Groceries', terminal: 'T-0042'),
      Txn(id: 't7', type: TxType.sent, title: 'Usman Ali', sub: 'Sent · BPay', amount: -2000, at: at(4, 13, 20), ref: 'BP2611-38811', method: 'BPay transfer', purpose: 'Bill sharing'),
      Txn(id: 't8', type: TxType.thumb, title: 'Shifa Pharmacy', sub: 'Thumb Pay · G-9, Islamabad', amount: -1240, at: at(6, 17, 2), ref: 'BP2611-36540', method: 'Thumb Pay · right index', category: 'Health', city: 'Islamabad', terminal: 'T-0117'),
      Txn(id: 't9', type: TxType.wd, title: 'Withdraw to Partner Bank', sub: 'PK36 •••• 4821', amount: -5000, at: at(8, 10, 30), ref: 'BP2611-33002', method: 'Raast payout'),
    ];
    notifs = [
      Notif(id: 'n1', title: 'Rs 2,350 paid by thumb', body: 'At Al-Madina General Store. Not you? Tap to freeze.', at: at(0, 14, 32), kind: 'thumb', txnId: 't1'),
      Notif(id: 'n2', title: 'Rs 3,000 received', body: 'From Fatima Khan.', at: at(0, 11, 5), txnId: 't2'),
      Notif(id: 'n3', title: 'Electricity bill paid', body: 'Rs 4,180 to City Power Co.', at: at(1, 19, 40), unread: false, txnId: 't3'),
      Notif(id: 'n4', title: 'Find BPay shops near you', body: '12 shops in Gulberg accept Thumb Pay.', at: at(3, 10, 0), kind: 'promo', unread: false),
    ];
    banks = [
      BankAcct(id: 'b1', bank: 'Partner Bank', iban: 'PK36 •••• •••• •••• 4821', title: 'AHMED RAZA', isDefault: true),
      BankAcct(id: 'b2', bank: 'Any bank via Raast', iban: 'PK19 •••• •••• •••• 0937', title: 'AHMED RAZA'),
    ];
    disputes = [];
    chat = [
      {'me': false, 'text': 'Hi Ahmed, this is Sana from BPay Support. How can I help today?'}
    ];
    devices = [
      {'id': 'd1', 'name': 'This phone', 'meta': 'Lahore · active now', 'current': true},
      {'id': 'd2', 'name': 'Samsung Galaxy A54', 'meta': 'Lahore · 12 Nov 2026, 9:14 PM', 'current': false},
    ];
    notifPrefs = {'pay': true, 'thumb': true, 'recv': true, 'security': true, 'promo': false};
    dark = keepDark;
  }

  Future<void> resetData() async {
    _seed();
    _changed();
  }

  // ---------- derived ----------
  int get usedToday {
    final now = DateTime.now();
    return txns.where((t) => t.type == TxType.thumb && t.status == 'Completed' && sameDay(t.at, now)).fold(0, (a, t) => a - t.amount);
  }

  int get unread => notifs.where((n) => n.unread).length;

  String get thumbState => !thumbActive ? 'Not active' : frozen ? 'Frozen' : thumbOn ? 'On' : 'Off';

  bool get thumbLive => thumbActive && thumbOn && !frozen;

  BankAcct? get defaultBank => banks.where((b) => b.isDefault).firstOrNull ?? banks.firstOrNull;

  Txn? txnById(String? id) => txns.where((t) => t.id == id).firstOrNull;

  // ---------- helpers ----------
  String newRef() => 'BP${DateTime.now().year % 100}${DateTime.now().month.toString().padLeft(2, '0')}-${50000 + _rnd.nextInt(49999)}';

  String _id(String p) => '$p${DateTime.now().microsecondsSinceEpoch}';

  void notify(String title, String body, {String kind = 'money', String? txnId, bool banner = true}) {
    final n = Notif(id: _id('n'), title: title, body: body, at: DateTime.now(), kind: kind, txnId: txnId);
    notifs.insert(0, n);
    if (banner) this.banner.value = n;
  }

  Txn _addTxn(TxType type, String title, String sub, int amount, {String method = '', String category = 'Transfers', String purpose = '', String city = 'Lahore', String terminal = '', String account = 'Main Wallet', String status = 'Completed'}) {
    final t = Txn(id: _id('x'), type: type, title: title, sub: sub, amount: amount, at: DateTime.now(), ref: newRef(), method: method, category: category, purpose: purpose, city: city, terminal: terminal, account: account, status: status);
    txns.insert(0, t);
    return t;
  }

  String? _checkOut(int amount) {
    if (amount <= 0) return 'Enter an amount';
    if (amount > balance) return 'Not enough balance. Available ${rs(balance)}.';
    if (amount > 500000) return 'The most you can move at once is Rs 500,000.';
    return null;
  }

  // ---------- money actions (return an error message, or null when done) ----------
  String? validateOut(int amount) => _checkOut(amount);

  Txn sendMoney({required String to, required String detail, required int amount, required String purpose, bool viaBank = false}) {
    balance -= amount;
    final t = _addTxn(TxType.sent, to, viaBank ? 'Sent · Raast · $detail' : 'Sent · BPay', -amount, method: viaBank ? 'Raast transfer' : 'BPay transfer', purpose: purpose);
    notify('${rs(amount)} sent', 'To $to. New balance ${rs(balance)}.', txnId: t.id, banner: false);
    _changed();
    return t;
  }

  Txn withdraw(BankAcct bank, int amount) {
    balance -= amount;
    final t = _addTxn(TxType.wd, 'Withdraw to ${bank.bank}', bank.iban, -amount, method: 'Raast payout');
    _changed();
    return t;
  }

  Txn topUp({required String method, required String detail, required int amount}) {
    balance += amount;
    final t = _addTxn(TxType.topup, method == 'card' ? 'Top up by debit card' : method == 'cash' ? 'Cash deposit' : 'Top up via Raast', detail, amount,
        method: method == 'card' ? 'Debit card' : method == 'cash' ? 'Cash at BPay shop' : 'Raast transfer', category: 'Top-ups');
    notify('${rs(amount)} added', '$detail. New balance ${rs(balance)}.', txnId: t.id);
    _changed();
    return t;
  }

  Txn payBill(Biller b, String consumer, int amount) {
    balance -= amount;
    final t = _addTxn(TxType.bill, b.name, '${b.category} · $consumer', -amount, method: 'Bill payment', category: 'Bills');
    _changed();
    return t;
  }

  Txn mobileLoad(String number, String network, int amount) {
    balance -= amount;
    final t = _addTxn(TxType.load, 'Mobile load', '$network · $number', -amount, method: 'Mobile load', category: 'Bills');
    _changed();
    return t;
  }

  Txn potAdd(int amount) {
    balance -= amount;
    pot += amount;
    final t = _addTxn(TxType.pot, 'Added to Savings Pot', 'From Main Wallet', -amount, method: 'Internal transfer', category: 'Savings');
    _changed();
    return t;
  }

  String? validatePotMove(int amount) => amount <= 0 ? 'Enter an amount' : amount > pot ? 'Your Savings Pot has ${rs(pot)}.' : null;

  Txn potMove(int amount) {
    pot -= amount;
    balance += amount;
    final t = _addTxn(TxType.pot, 'Moved to Main Wallet', 'From Savings Pot', amount, method: 'Internal transfer', category: 'Savings');
    _changed();
    return t;
  }

  /// A customer receiving money from another BPay user.
  Txn receive(String from, int amount) {
    balance += amount;
    final t = _addTxn(TxType.recv, from, 'Received · BPay', amount, method: 'BPay transfer');
    notify('${rs(amount)} received', 'From $from.', txnId: t.id);
    _changed();
    return t;
  }

  /// A Thumb Pay purchase made at a BPay POS terminal. Applies every rule:
  /// status, the Rs 5,000 / Rs 25,000 thresholds, the daily limit and balance.
  /// [pinEntered] is the PIN typed on the POS for amounts above Rs 5,000.
  ({Txn? txn, String? error}) thumbPurchase(Merchant m, int amount, {String? pinEntered, bool duressFinger = false}) {
    String? err;
    if (!thumbActive) {
      err = 'Thumb Pay is not active yet.';
    } else if (frozen) {
      err = 'Thumb Pay is frozen.';
    } else if (!thumbOn) {
      err = 'Thumb Pay is turned off.';
    } else if (amount <= 0) {
      err = 'Enter an amount.';
    } else if (amount > thumbPayCap) {
      err = 'Above Rs 25,000 Thumb Pay is not allowed.';
    } else if (amount > thumbOnlyMax && pinEntered != pin) {
      err = pinEntered == null ? 'BPay PIN is required above Rs 5,000.' : 'Wrong BPay PIN.';
    } else if (usedToday + amount > dailyLimit) {
      err = 'Over your daily limit of ${rs(dailyLimit)} (used ${rs(usedToday)}).';
    } else if (payFrom == 'Savings Pot' ? amount > pot : amount > balance) {
      err = 'Not enough money in your $payFrom.';
    }
    if (err != null) {
      notify('Thumb payment declined', '${rs(amount)} at ${m.name}: $err', kind: 'security');
      _changed();
      return (txn: null, error: err);
    }
    if (payFrom == 'Savings Pot') {
      pot -= amount;
    } else {
      balance -= amount;
    }
    final t = _addTxn(TxType.thumb, m.name, 'Thumb Pay · ${m.area}, ${m.city}', -amount,
        method: amount > thumbOnlyMax ? 'Thumb Pay + BPay PIN' : 'Thumb Pay · right thumb',
        category: m.category,
        city: m.city,
        terminal: m.terminal,
        account: payFrom,
        status: duressFinger ? 'On hold (duress)' : 'Completed');
    if (duressFinger) {
      notify('Duress alert sent to BPay', 'Your ${rs(amount)} payment at ${m.name} is on hold. BPay will contact you safely.', kind: 'security', txnId: t.id);
    } else {
      notify('${rs(amount)} paid by thumb', 'At ${m.name}. Not you? Tap to freeze.', kind: 'thumb', txnId: t.id);
    }
    _changed();
    return (txn: t, error: null);
  }

  // ---------- Thumb Pay settings ----------
  void freeze() {
    frozen = true;
    notify('Thumb Pay frozen', 'Payments by thumb are stopped at every shop.', kind: 'security', banner: false);
    _changed();
  }

  void unfreeze() {
    frozen = false;
    notify('Thumb Pay unfrozen', 'You can pay by thumb again.', kind: 'security', banner: false);
    _changed();
  }

  void setThumbOn(bool v) {
    thumbOn = v;
    _changed();
  }

  void setThumbActive(bool v) {
    thumbActive = v;
    _changed();
  }

  /// Registering thumbs at a BPay shop.
  void registerAtShop() {
    registeredFingers
      ..clear()
      ..addAll({'L1', 'L2', 'R1', 'R2'});
    thumbActive = true;
    thumbOn = true;
    frozen = false;
    notify('Thumb Pay is active', '4 fingers registered at Al-Madina General Store. Your right thumb is the default.', kind: 'thumb');
    _changed();
  }

  void setLimit(int v) {
    dailyLimit = v;
    _changed();
  }

  void setPayFrom(String v) {
    payFrom = v;
    _changed();
  }

  void setDuress(String? v) {
    duress = v;
    _changed();
  }

  void setPin(String v) {
    pin = v;
    _changed();
  }

  void setPasscode(String v) {
    passcode = v;
    _changed();
  }

  // ---------- misc ----------
  void toggleHide() {
    hideBalance = !hideBalance;
    _changed();
  }

  void setDark(bool v) {
    dark = v;
    _changed();
  }

  void setBio(bool v) {
    bioLogin = v;
    _changed();
  }

  void setNotifPref(String k, bool v) {
    notifPrefs[k] = v;
    _changed();
  }

  void markAllRead() {
    for (final n in notifs) {
      n.unread = false;
    }
    _changed();
  }

  void markRead(Notif n) {
    n.unread = false;
    _changed();
  }

  void addBank(String bank, String rawIban, String title) {
    final x = rawIban.replaceAll(' ', '').toUpperCase();
    banks.add(BankAcct(id: _id('b'), bank: bank, iban: '${x.substring(0, 4)} •••• •••• •••• ${x.substring(x.length - 4)}', title: title, isDefault: banks.isEmpty));
    _changed();
  }

  void removeBank(BankAcct b) {
    banks.remove(b);
    if (banks.isNotEmpty && !banks.any((x) => x.isDefault)) banks.first.isDefault = true;
    _changed();
  }

  void setDefaultBank(BankAcct b) {
    for (final x in banks) {
      x.isDefault = x.id == b.id;
    }
    _changed();
  }

  String openDispute(Txn t, String reason, String note) {
    final id = 'DSP-${t.ref.substring(2, 6)}-${100 + _rnd.nextInt(899)}';
    disputes.insert(0, {'id': id, 'txn': t.id, 'ref': t.ref, 'reason': reason, 'note': note, 'at': DateTime.now().millisecondsSinceEpoch, 'status': 'Under review'});
    t.status = 'Disputed';
    notify('Report $id received', 'We will reply within 2 working days about ${t.ref}.', kind: 'security', banner: false);
    _changed();
    return id;
  }

  void sendChat(String text) {
    chat.add({'me': true, 'text': text});
    _changed();
    Future.delayed(const Duration(milliseconds: 1200), () {
      final last = txns.isNotEmpty ? txns.first : null;
      chat.add({
        'me': false,
        'text': last == null
            ? 'Thanks, $name. A support agent will follow up shortly.'
            : 'Thanks, ${name.split(' ').first}. I can see your latest activity: ${last.title}, ${rs(last.amount.abs())} (${last.status.toLowerCase()}). Anything else I can check?'
      });
      _changed();
    });
  }

  void logoutDevice(String id) {
    devices.removeWhere((d) => d['id'] == id);
    _changed();
  }

  void completeOnboarding({required String phone, required String name, required String cnic, required String passcode}) {
    final keepDark = dark;
    _seed();
    dark = keepDark;
    this.phone = phone;
    this.name = name;
    this.cnic = cnic;
    this.passcode = passcode;
    level = 1;
    // A brand-new account starts empty; use Top Up to add money.
    balance = 0;
    pot = 0;
    txns = [];
    banks = [];
    thumbActive = false;
    registeredFingers.clear();
    notifs = [Notif(id: _id('n'), title: 'Welcome to BPay, ${name.split(' ').first}', body: 'Add money with Raast, then visit any BPay shop to register your thumbs.', at: DateTime.now())];
    _changed();
  }

  void upgrade() {
    level = 2;
    _changed();
  }

  void dismissBanner() => banner.value = null;
}
