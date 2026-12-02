import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'theme.dart';

/// Platform rules (same as the wallet and Admin).
const thumbOnlyMax = 5000;
const thumbPayCap = 25000;
const mdrPercent = 1.0;
const withdrawalCommission = 20;
const depositCommission = 10;

/// A BPay customer the fingerprint sensor can match.
class Customer {
  final String id;
  final String name;
  final String phone;
  final String city;
  String thumb; // Active, Frozen, Not enrolled
  int balance;
  int limit;
  final String pin;
  final String duressFinger; // '' when none
  Customer({required this.id, required this.name, required this.phone, required this.city, required this.thumb, required this.balance, required this.limit, this.pin = '1234', this.duressFinger = ''});

  String get initials => name.split(' ').map((w) => w[0]).take(2).join();

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'phone': phone, 'city': city, 'thumb': thumb, 'balance': balance, 'limit': limit, 'pin': pin, 'duress': duressFinger};
  factory Customer.fromJson(Map<String, dynamic> j) => Customer(id: j['id'], name: j['name'], phone: j['phone'], city: j['city'], thumb: j['thumb'], balance: j['balance'], limit: j['limit'], pin: j['pin'], duressFinger: j['duress'] ?? '');
}

enum SaleType { thumb, thumbPin, withdrawal, deposit }

String saleTypeLabel(SaleType t) => switch (t) {
      SaleType.thumb => 'Thumb Pay',
      SaleType.thumbPin => 'Thumb + PIN',
      SaleType.withdrawal => 'Cash withdrawal',
      SaleType.deposit => 'Cash deposit',
    };

class Sale {
  final String ref;
  final DateTime at;
  final SaleType type;
  final int amount;
  final String customerId;
  final String customer;
  String status; // Approved, Declined, Refunded, On hold
  final String reason;
  final int nadraMs;
  final String note;

  Sale({required this.ref, required this.at, required this.type, required this.amount, required this.customerId, required this.customer, required this.status, this.reason = '', this.nadraMs = 0, this.note = ''});

  bool get ok => status == 'Approved';
  bool get isPayment => type == SaleType.thumb || type == SaleType.thumbPin;
  int get fee => isPayment && ok ? (amount * mdrPercent / 100).round() : 0;
  int get commission => !ok ? 0 : type == SaleType.withdrawal ? withdrawalCommission : type == SaleType.deposit ? depositCommission : 0;

  Map<String, dynamic> toJson() => {'ref': ref, 'at': at.millisecondsSinceEpoch, 'type': type.name, 'amount': amount, 'cid': customerId, 'customer': customer, 'status': status, 'reason': reason, 'nadra': nadraMs, 'note': note};
  factory Sale.fromJson(Map<String, dynamic> j) => Sale(
        ref: j['ref'],
        at: DateTime.fromMillisecondsSinceEpoch(j['at']),
        type: SaleType.values.byName(j['type']),
        amount: j['amount'],
        customerId: j['cid'],
        customer: j['customer'],
        status: j['status'],
        reason: j['reason'] ?? '',
        nadraMs: j['nadra'] ?? 0,
        note: j['note'] ?? '',
      );
}

/// Shops a terminal can be activated for.
class ShopProfile {
  final String code;
  final String name;
  final String id;
  final String terminal;
  final String address;
  final String owner;
  final String plan;
  final String iban;
  const ShopProfile(this.code, this.name, this.id, this.terminal, this.address, this.owner, this.plan, this.iban);
}

const shopProfiles = [
  ShopProfile('7K4-29Q', 'Hassan Medical Store', 'BP-KHI-00507', 'T-0401', 'Shop 14, Tariq Road, PECHS, Karachi', 'Hassan Javed', 'Standard', 'PK62 •••• •••• •••• 1873'),
  ShopProfile('AMG-042', 'Al-Madina General Store', 'BP-LHR-00418', 'T-0042', 'Main Boulevard, Gulberg III, Lahore', 'Muhammad Saleem', 'Kiryana Lite', 'PK36 •••• •••• •••• 0418'),
];

class PosStore extends ChangeNotifier {
  static const _key = 'bpay_pos_v1';
  final _rnd = Random();
  SharedPreferences? _prefs;
  bool loaded = false;

  // Terminal
  ShopProfile? shop;
  String shopPin = '0000'; // owner PIN for refunds, settings and unlocking
  bool locked = false;
  bool dark = false;
  bool printReceipts = true;
  bool agentServices = true;
  int counter = 60000;
  int cashInDrawer = 50000; // cash the shop keeps for agent withdrawals
  int battery = 86;
  String appVersion = '3.2.1';

  List<Customer> customers = [];
  List<Sale> sales = [];

  // ---------- persistence ----------
  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs!.getString(_key);
    if (raw == null) {
      _seed();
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

  void _changed() {
    notifyListeners();
    _prefs?.setString(_key, jsonEncode(_toJson()));
  }

  Map<String, dynamic> _toJson() => {
        'shop': shop?.code,
        'shopPin': shopPin,
        'locked': locked,
        'dark': dark,
        'print': printReceipts,
        'agent': agentServices,
        'counter': counter,
        'cash': cashInDrawer,
        'customers': customers.map((c) => c.toJson()).toList(),
        'sales': sales.map((s) => s.toJson()).toList(),
      };

  void _fromJson(Map<String, dynamic> j) {
    final code = j['shop'] as String?;
    shop = code == null ? null : shopProfiles.where((p) => p.code == code).firstOrNull;
    shopPin = j['shopPin'];
    locked = j['locked'] ?? false;
    dark = j['dark'] ?? false;
    printReceipts = j['print'] ?? true;
    agentServices = j['agent'] ?? true;
    counter = j['counter'];
    cashInDrawer = j['cash'];
    customers = (j['customers'] as List).map((e) => Customer.fromJson(Map<String, dynamic>.from(e))).toList();
    sales = (j['sales'] as List).map((e) => Sale.fromJson(Map<String, dynamic>.from(e))).toList();
  }

  void _seed() {
    shop = null;
    shopPin = '0000';
    locked = false;
    printReceipts = true;
    agentServices = true;
    counter = 60000;
    cashInDrawer = 50000;
    customers = [
      Customer(id: 'C-100231', name: 'Ahmed Raza', phone: '+92 300 1234567', city: 'Lahore', thumb: 'Active', balance: 8500, limit: 25000),
      Customer(id: 'C-100298', name: 'Fatima Khan', phone: '+92 321 4567890', city: 'Rawalpindi', thumb: 'Active', balance: 12740, limit: 15000, duressFinger: 'Left index'),
      Customer(id: 'C-100344', name: 'Usman Ali', phone: '+92 333 9876543', city: 'Karachi', thumb: 'Active', balance: 3150, limit: 10000),
      Customer(id: 'C-100412', name: 'Ayesha Siddiqui', phone: '+92 345 1122334', city: 'Islamabad', thumb: 'Not enrolled', balance: 1980, limit: 0),
      Customer(id: 'C-100457', name: 'Bilal Hussain', phone: '+92 301 5566778', city: 'Faisalabad', thumb: 'Frozen', balance: 640, limit: 25000),
    ];
    sales = [];
  }

  Future<void> resetData() async {
    final keepDark = dark;
    _seed();
    dark = keepDark;
    _changed();
  }

  // ---------- terminal ----------
  /// Returns an error message or null when the code activates the terminal.
  String? activate(String code) {
    final c = code.trim().toUpperCase();
    final p = shopProfiles.where((x) => x.code == c).firstOrNull;
    if (p == null) return 'That code is not valid. Check the SMS from BPay or call 021 111 227 729.';
    shop = p;
    sales = [];
    if (p.code == 'AMG-042') _seedShopHistory();
    _changed();
    return null;
  }

  /// A few earlier sales so the Al-Madina terminal has history.
  void _seedShopHistory() {
    final now = DateTime.now();
    DateTime at(int h, int m) => DateTime(now.year, now.month, now.day, h, m);
    sales = [
      Sale(ref: 'BP2611-48213', at: at(14, 32), type: SaleType.thumb, amount: 2350, customerId: 'C-100231', customer: 'Ahmed Raza', status: 'Approved', nadraMs: 780),
      Sale(ref: 'BP2611-48172', at: at(14, 20), type: SaleType.thumb, amount: 540, customerId: 'C-100871', customer: 'Kashif Mehmood', status: 'Approved', nadraMs: 742),
      Sale(ref: 'BP2611-48140', at: at(14, 10), type: SaleType.thumb, amount: 960, customerId: 'C-100902', customer: 'Sadia Noor', status: 'Refunded', nadraMs: 801, note: 'Wrong item'),
      Sale(ref: 'BP2611-47988', at: at(12, 5), type: SaleType.withdrawal, amount: 3000, customerId: 'C-100344', customer: 'Usman Ali', status: 'Approved', nadraMs: 765),
    ];
    // Ahmed's Rs 2,350 is already reflected in his Rs 8,500 balance.
  }

  void deactivate() {
    shop = null;
    sales = [];
    _changed();
  }

  void setLocked(bool v) {
    locked = v;
    _changed();
  }

  void setDark(bool v) {
    dark = v;
    _changed();
  }

  void setPrint(bool v) {
    printReceipts = v;
    _changed();
  }

  void setAgent(bool v) {
    agentServices = v;
    _changed();
  }

  void setShopPin(String v) {
    shopPin = v;
    _changed();
  }

  void addCashToDrawer(int amount) {
    cashInDrawer += amount;
    _changed();
  }

  // ---------- derived ----------
  List<Sale> get today {
    final now = DateTime.now();
    return sales.where((s) => sameDay(s.at, now)).toList();
  }

  int get todaySales => today.where((s) => s.isPayment && s.ok).fold(0, (a, s) => a + s.amount);
  int get todayRefunds => today.where((s) => s.isPayment && s.status == 'Refunded').fold(0, (a, s) => a + s.amount);
  int get todayFees => today.fold(0, (a, s) => a + s.fee);
  int get todayCommission => today.fold(0, (a, s) => a + s.commission);
  int get todayWithdrawals => today.where((s) => s.type == SaleType.withdrawal && s.ok).fold(0, (a, s) => a + s.amount);
  int get todayDeposits => today.where((s) => s.type == SaleType.deposit && s.ok).fold(0, (a, s) => a + s.amount);

  /// What BPay pays the shop tonight: sales − fees + commission + cash given out − cash taken in.
  int get tonightPayout => todaySales - todayFees + todayCommission + todayWithdrawals - todayDeposits;

  int usedToday(String customerId) {
    final now = DateTime.now();
    return sales.where((s) => s.customerId == customerId && s.isPayment && s.ok && sameDay(s.at, now)).fold(0, (a, s) => a + s.amount);
  }

  Customer? customerById(String id) => customers.where((c) => c.id == id).firstOrNull;

  /// Finds a customer by mobile number (any format: 0300…, +92 300…, 300…).
  Customer? customerByPhone(String input) {
    final d = input.replaceAll(RegExp(r'\D'), '');
    if (d.length < 10) return null;
    final last = d.substring(d.length - 10);
    return customers.where((c) => c.phone.replaceAll(RegExp(r'\D'), '').endsWith(last)).firstOrNull;
  }
  /// The sensor identifies the customer from the thumb alone (1:N match with NADRA).
  /// Demo stand-in: a normal touch matches the default test customer; [duress] matches
  /// the customer who has a duress finger registered.
  Customer? identifyThumb({bool duress = false}) {
    if (duress) return customers.where((c) => c.duressFinger.isNotEmpty).firstOrNull;
    return customerById('C-100231') ?? customers.where((c) => c.thumb == 'Active').firstOrNull;
  }

  Sale? saleByRef(String ref) => sales.where((s) => s.ref == ref).firstOrNull;

  String _ref() {
    counter++;
    final n = DateTime.now();
    return 'BP${n.year % 100}${n.month.toString().padLeft(2, '0')}-$counter';
  }

  // ---------- payments ----------
  /// Checks a thumb payment before the PIN step. Returns an error, or null if it can continue.
  String? precheck(Customer c, int amount) {
    if (amount <= 0) return 'Enter an amount';
    if (amount > thumbPayCap) return 'Above Rs 25,000 Thumb Pay is not allowed';
    if (c.thumb == 'Frozen') return 'Customer has frozen Thumb Pay';
    if (c.thumb == 'Not enrolled') return 'Fingers not registered. Offer to register them at this shop.';
    if (usedToday(c.id) + amount > c.limit) return 'Over the customer\'s daily limit of ${rs(c.limit)}';
    if (amount > c.balance) return 'Insufficient balance in the customer\'s wallet';
    return null;
  }

  /// Runs a thumb payment. [pin] is required above Rs 5,000. Always records the attempt.
  Sale pay({required Customer c, required int amount, String? pin, bool duress = false}) {
    String? err = precheck(c, amount);
    if (err == null && amount > thumbOnlyMax && pin != c.pin) err = pin == null ? 'BPay PIN required' : 'Wrong BPay PIN';
    final type = amount > thumbOnlyMax ? SaleType.thumbPin : SaleType.thumb;
    final status = err != null ? 'Declined' : duress ? 'On hold' : 'Approved';
    if (err == null) c.balance -= amount;
    final s = Sale(ref: _ref(), at: DateTime.now(), type: type, amount: amount, customerId: c.id, customer: c.name, status: status, reason: err ?? (duress ? 'Held for review' : ''), nadraMs: 690 + _rnd.nextInt(220));
    sales.insert(0, s);
    _changed();
    return s;
  }

  /// A walk-in customer with no BPay test profile (always approved under the cap).
  Sale payWalkIn(int amount) {
    final err = amount <= 0 ? 'Enter an amount' : amount > thumbPayCap ? 'Above Rs 25,000 Thumb Pay is not allowed' : null;
    final s = Sale(ref: _ref(), at: DateTime.now(), type: amount > thumbOnlyMax ? SaleType.thumbPin : SaleType.thumb, amount: amount, customerId: 'W', customer: 'Walk-in customer', status: err == null ? 'Approved' : 'Declined', reason: err ?? '', nadraMs: 690 + _rnd.nextInt(220));
    sales.insert(0, s);
    _changed();
    return s;
  }

  /// Agent services: the customer takes cash out of (or puts cash into) their wallet at the counter.
  Sale cash({required Customer c, required int amount, required bool withdrawal, String? pin}) {
    String? err;
    if (!agentServices) err = 'Agent services are turned off on this terminal';
    if (err == null && amount < 100) err = 'Minimum is Rs 100';
    if (err == null && amount > 25000) err = 'Maximum is Rs 25,000 per transaction';
    if (err == null && c.thumb != 'Active') err = 'Customer Thumb Pay is ${c.thumb.toLowerCase()}';
    if (err == null && pin != c.pin) err = 'Wrong BPay PIN';
    if (err == null && withdrawal && amount > c.balance) err = 'Insufficient balance in the customer\'s wallet';
    if (err == null && withdrawal && amount > cashInDrawer) err = 'Not enough cash in your drawer (${rs(cashInDrawer)})';
    if (err == null) {
      if (withdrawal) {
        c.balance -= amount;
        cashInDrawer -= amount;
      } else {
        c.balance += amount;
        cashInDrawer += amount;
      }
    }
    final s = Sale(ref: _ref(), at: DateTime.now(), type: withdrawal ? SaleType.withdrawal : SaleType.deposit, amount: amount, customerId: c.id, customer: c.name, status: err == null ? 'Approved' : 'Declined', reason: err ?? '', nadraMs: 690 + _rnd.nextInt(220));
    sales.insert(0, s);
    _changed();
    return s;
  }

  /// Refunds an approved thumb payment back to the customer's wallet.
  void refund(Sale s, String reason) {
    if (!s.ok || !s.isPayment) return;
    s.status = 'Refunded';
    final c = customerById(s.customerId);
    if (c != null) c.balance += s.amount;
    sales[sales.indexOf(s)] = Sale(ref: s.ref, at: s.at, type: s.type, amount: s.amount, customerId: s.customerId, customer: s.customer, status: 'Refunded', reason: s.reason, nadraMs: s.nadraMs, note: reason);
    _changed();
  }

  /// Registers a customer's fingers at this shop (they must not be frozen).
  void registerFingers(Customer c) {
    c.thumb = 'Active';
    if (c.limit == 0) c.limit = 10000;
    _changed();
  }
}
