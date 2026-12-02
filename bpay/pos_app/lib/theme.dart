
import 'package:flutter/material.dart';

/// BPay design tokens (match the shared style guide).
class BP {
  static const primary = Color(0xFF0A6B5C);
  static const primaryDark = Color(0xFF2FB89E);
  static const primaryInk = Color(0xFF064A40);
  static const primarySoft = Color(0xFFE2F1EC);
  static const primarySoftDark = Color(0xFF16332C);
  static const scanner = Color(0xFF05584A); // richer, deeper green for the thumb sensor
  static const scannerDark = Color(0xFF3CCBAA);
  static const accent = Color(0xFFC8F25C);
  static const accentInk = Color(0xFF1F2A05);
  static const balanceCard = Color(0xFF0A5A4D);
  static const ground = Color(0xFFF6F4EF);
  static const groundDark = Color(0xFF0D1311);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceDark = Color(0xFF151D1A);
  static const surface2 = Color(0xFFEFECE5);
  static const surface2Dark = Color(0xFF1C2622);
  static const line = Color(0xFFE4DFD5);
  static const lineDark = Color(0xFF2A3631);
  static const ink = Color(0xFF1A1916);
  static const inkDark = Color(0xFFECF1EE);
  static const muted = Color(0xFF615C53);
  static const mutedDark = Color(0xFF9CABA4);
  static const success = Color(0xFF17804A);
  static const warning = Color(0xFF9A5305);
  static const error = Color(0xFFC0362C);
  static const info = Color(0xFF2459C9);
}

/// Theme-aware colour lookups.
class Pal {
  final bool dark;
  const Pal(this.dark);
  static Pal of(BuildContext c) => Pal(Theme.of(c).brightness == Brightness.dark);
  Color get bg => dark ? BP.groundDark : BP.ground;
  Color get sf => dark ? BP.surfaceDark : BP.surface;
  Color get sf2 => dark ? BP.surface2Dark : BP.surface2;
  Color get ln => dark ? BP.lineDark : BP.line;
  Color get tx => dark ? BP.inkDark : BP.ink;
  Color get mu => dark ? BP.mutedDark : BP.muted;
  Color get pr => dark ? BP.primaryDark : BP.primary;
  Color get onPr => dark ? const Color(0xFF04201A) : Colors.white;
  Color get prs => dark ? BP.primarySoftDark : BP.primarySoft;
  Color get deep => dark ? BP.scannerDark : BP.scanner;
  Color get prt => dark ? const Color(0xFF9FE6D5) : BP.primaryInk;
  Color get ok => dark ? const Color(0xFF4CC98A) : BP.success;
  Color get oks => dark ? const Color(0xFF153225) : const Color(0xFFE3F4EA);
  Color get wa => dark ? const Color(0xFFF0A646) : BP.warning;
  Color get was => dark ? const Color(0xFF3A2A12) : const Color(0xFFFBEFD9);
  Color get er => dark ? const Color(0xFFF06A5E) : BP.error;
  Color get ers => dark ? const Color(0xFF3B1A17) : const Color(0xFFFBE6E3);
  Color get inf => dark ? const Color(0xFF7DA5F5) : BP.info;
  Color get infs => dark ? const Color(0xFF172440) : const Color(0xFFE5EDFC);
}

ThemeData buildTheme(bool dark) {
  final p = Pal(dark);
  final scheme = ColorScheme.fromSeed(
    seedColor: BP.primary,
    brightness: dark ? Brightness.dark : Brightness.light,
  ).copyWith(
    primary: p.pr,
    onPrimary: p.onPr,
    surface: p.sf,
    onSurface: p.tx,
    error: p.er,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, brightness: dark ? Brightness.dark : Brightness.light);
  return base.copyWith(
    scaffoldBackgroundColor: p.bg,
    appBarTheme: AppBarTheme(
      backgroundColor: p.bg,
      foregroundColor: p.tx,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(color: p.tx, fontSize: 19, fontWeight: FontWeight.w800),
    ),
    textTheme: base.textTheme.apply(bodyColor: p.tx, displayColor: p.tx),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.sf,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.ln, width: 1.5)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.ln, width: 1.5)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.pr, width: 2)),
      errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.er, width: 1.5)),
      labelStyle: TextStyle(color: p.mu),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: p.pr,
        foregroundColor: p.onPr,
        minimumSize: const Size.fromHeight(52),
        textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: p.tx,
      contentTextStyle: TextStyle(color: p.bg, fontWeight: FontWeight.w700),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    dividerColor: p.ln,
  );
}

const tabular = [FontFeature.tabularFigures()];

String _commas(int n) {
  final s = n.abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}

/// Rs 2,350
String rs(int n) => 'Rs ${_commas(n)}';

/// + Rs 3,000 / − Rs 2,350
String signedRs(int n) => '${n < 0 ? '−' : '+'} ${rs(n)}';

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

String fmtTime(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  return '$h:$m ${d.hour >= 12 ? 'PM' : 'AM'}';
}

/// 18 Nov 2026
String fmtDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

/// 18 Nov 2026, 2:32 PM
String fmtDateTime(DateTime d) => '${fmtDate(d)}, ${fmtTime(d)}';

String monthLabel(DateTime d) => '${_months[d.month - 1]} ${d.year}';

bool sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

String dayLabel(DateTime d) {
  final now = DateTime.now();
  if (sameDay(d, now)) return 'Today';
  if (sameDay(d, now.subtract(const Duration(days: 1)))) return 'Yesterday';
  return fmtDate(d);
}

int parseAmount(String s) => int.tryParse(s.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
