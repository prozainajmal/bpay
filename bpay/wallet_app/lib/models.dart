import 'package:flutter/material.dart';

/// Transaction kinds used across the wallet.
enum TxType { thumb, recv, sent, topup, bill, load, wd, pot }

TxType txTypeFrom(String s) => TxType.values.firstWhere((e) => e.name == s, orElse: () => TxType.sent);

IconData txIcon(TxType t) {
  switch (t) {
    case TxType.thumb:
      return Icons.fingerprint;
    case TxType.recv:
      return Icons.south_west;
    case TxType.sent:
      return Icons.north_east;
    case TxType.topup:
      return Icons.add;
    case TxType.bill:
      return Icons.receipt_long_outlined;
    case TxType.load:
      return Icons.smartphone_outlined;
    case TxType.wd:
      return Icons.account_balance_outlined;
    case TxType.pot:
      return Icons.savings_outlined;
  }
}

class Txn {
  final String id;
  final TxType type;
  final String title;
  final String sub;
  final int amount; // signed: negative = money out
  final DateTime at;
  final String ref;
  final String method;
  final String account;
  final String city;
  final String category;
  String status;
  final String terminal;
  final String purpose;

  Txn({
    required this.id,
    required this.type,
    required this.title,
    required this.sub,
    required this.amount,
    required this.at,
    required this.ref,
    this.method = '',
    this.account = 'Main Wallet',
    this.city = 'Lahore',
    this.category = 'Transfers',
    this.status = 'Completed',
    this.terminal = '',
    this.purpose = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'title': title,
        'sub': sub,
        'amount': amount,
        'at': at.millisecondsSinceEpoch,
        'ref': ref,
        'method': method,
        'account': account,
        'city': city,
        'category': category,
        'status': status,
        'terminal': terminal,
        'purpose': purpose,
      };

  factory Txn.fromJson(Map<String, dynamic> j) => Txn(
        id: j['id'],
        type: txTypeFrom(j['type']),
        title: j['title'],
        sub: j['sub'],
        amount: j['amount'],
        at: DateTime.fromMillisecondsSinceEpoch(j['at']),
        ref: j['ref'],
        method: j['method'] ?? '',
        account: j['account'] ?? 'Main Wallet',
        city: j['city'] ?? 'Lahore',
        category: j['category'] ?? 'Transfers',
        status: j['status'] ?? 'Completed',
        terminal: j['terminal'] ?? '',
        purpose: j['purpose'] ?? '',
      );
}

class Notif {
  final String id;
  final String title;
  final String body;
  final DateTime at;
  final String kind; // thumb, money, security, promo
  bool unread;
  final String? txnId;

  Notif({required this.id, required this.title, required this.body, required this.at, this.kind = 'money', this.unread = true, this.txnId});

  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'body': body, 'at': at.millisecondsSinceEpoch, 'kind': kind, 'unread': unread, 'txnId': txnId};

  factory Notif.fromJson(Map<String, dynamic> j) => Notif(
        id: j['id'],
        title: j['title'],
        body: j['body'],
        at: DateTime.fromMillisecondsSinceEpoch(j['at']),
        kind: j['kind'] ?? 'money',
        unread: j['unread'] ?? false,
        txnId: j['txnId'],
      );
}

class BankAcct {
  final String id;
  final String bank;
  final String iban; // masked
  final String title;
  bool isDefault;

  BankAcct({required this.id, required this.bank, required this.iban, required this.title, this.isDefault = false});

  Map<String, dynamic> toJson() => {'id': id, 'bank': bank, 'iban': iban, 'title': title, 'isDefault': isDefault};

  factory BankAcct.fromJson(Map<String, dynamic> j) =>
      BankAcct(id: j['id'], bank: j['bank'], iban: j['iban'], title: j['title'], isDefault: j['isDefault'] ?? false);
}

class Contact {
  final String name;
  final String phone;
  const Contact(this.name, this.phone);
  String get initials => name.split(' ').map((w) => w[0]).take(2).join();
}

const contacts = [
  Contact('Fatima Khan', '+92 321 4567890'),
  Contact('Usman Ali', '+92 333 9876543'),
  Contact('Ayesha Siddiqui', '+92 345 1122334'),
  Contact('Bilal Hussain', '+92 301 5566778'),
];

class Merchant {
  final String name;
  final String area;
  final String city;
  final String terminal;
  final String category;
  final String distance;
  const Merchant(this.name, this.area, this.city, this.terminal, this.category, this.distance);
}

const merchants = [
  Merchant('Al-Madina General Store', 'Gulberg', 'Lahore', 'T-0042', 'Groceries', '0.4 km'),
  Merchant('Shifa Pharmacy', 'G-9', 'Islamabad', 'T-0117', 'Health', '—'),
  Merchant('Karachi Bakers', 'Saddar', 'Karachi', 'T-0205', 'Food', '—'),
  Merchant('Faisal Mobile Zone', 'D Ground', 'Faisalabad', 'T-0311', 'Shopping', '—'),
  Merchant('Peshawar Dry Fruits', 'Qissa Khwani', 'Peshawar', 'T-0350', 'Groceries', '—'),
];

class Biller {
  final String category;
  final String name;
  final IconData icon;
  final int amount;
  const Biller(this.category, this.name, this.icon, this.amount);
}

const billers = [
  Biller('Electricity', 'City Power Co.', Icons.bolt_outlined, 6240),
  Biller('Gas', 'Metro Gas Utility', Icons.local_fire_department_outlined, 1960),
  Biller('Water', 'City Water Board', Icons.water_drop_outlined, 850),
  Biller('Internet', 'FiberNet Broadband', Icons.wifi, 3499),
  Biller('Education fees', 'Crescent School System', Icons.menu_book_outlined, 12500),
];

class Shop {
  final String name;
  final String address;
  final String distance;
  final String hours;
  final double x, y; // position on the stylised map (0..1)
  const Shop(this.name, this.address, this.distance, this.hours, this.x, this.y);
}

const shops = [
  Shop('Al-Madina General Store', 'Main Boulevard, Gulberg III, Lahore', '0.4 km', 'Open till 11:00 PM', .58, .46),
  Shop('Liberty Kiryana & Sons', 'Liberty Market, Gulberg, Lahore', '1.1 km', 'Open till 10:00 PM', .30, .62),
  Shop('Gulberg Medicos', 'MM Alam Road, Lahore', '1.6 km', 'Open 24 hours', .72, .72),
  Shop('Model Town Mart', 'Block J, Model Town, Lahore', '3.2 km', 'Open till 9:30 PM', .22, .28),
];
