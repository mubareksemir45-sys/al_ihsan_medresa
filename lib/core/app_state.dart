import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../db/database.dart';
import 'ethiopian_date.dart';
import 'geez_numbers.dart';
import 'strings.dart';

/// Holds user settings and provides translation, number and date formatting.
class AppState extends ChangeNotifier {
  String lang = 'am'; // am | en  (ar is added in a later stage)
  bool useGeez = false;
  bool showGregorian = false;

  Future<void> load() async {
    final db = AppDb.instance;
    lang = await db.getSetting('lang') ?? 'am';
    if (lang != 'am' && lang != 'en' && lang != 'ar') lang = 'am';
    useGeez = (await db.getSetting('use_geez')) == '1';
    showGregorian = (await db.getSetting('show_gregorian')) == '1';
  }

  /// Re-reads settings (used after restoring a backup).
  Future<void> reload() async {
    await load();
    notifyListeners();
  }

  Future<void> setLang(String v) async {
    lang = v;
    await AppDb.instance.setSetting('lang', v);
    notifyListeners();
  }

  Future<void> setUseGeez(bool v) async {
    useGeez = v;
    await AppDb.instance.setSetting('use_geez', v ? '1' : '0');
    notifyListeners();
  }

  Future<void> setShowGregorian(bool v) async {
    showGregorian = v;
    await AppDb.instance.setSetting('show_gregorian', v ? '1' : '0');
    notifyListeners();
  }

  /// Translate a key.
  String t(String key) => Strings.get(lang, key);

  /// Format a number (Arabic or Ethiopic numerals, per settings).
  String n(int value) => useGeez ? toGeez(value) : value.toString();

  List<String> get monthNames =>
      lang == 'am' ? EthDate.monthsAm : EthDate.monthsEn;

  String weekdayName(DateTime d) {
    final list = lang == 'en'
        ? EthDate.weekdaysEn
        : (lang == 'ar' ? EthDate.weekdaysAr : EthDate.weekdaysAm);
    return list[d.weekday - 1]; // DateTime.weekday: 1 = Monday
  }

  String formatEth(EthDate e) {
    final month = monthNames[e.month - 1];
    if (lang == 'en') {
      return '$month ${n(e.day)}, ${n(e.year)} E.C.';
    }
    if (lang == 'ar') {
      return '${n(e.day)} $month ${n(e.year)} E.C.';
    }
    return '$month ${n(e.day)} ቀን ${n(e.year)} ዓ.ም';
  }

  /// Format a stored ISO (Gregorian) date as an Ethiopian date for display.
  String date(String? iso) {
    final e = EthDate.fromIso(iso);
    if (e == null) return '';
    var s = formatEth(e);
    if (showGregorian) {
      final g = e.toGregorian();
      s += ' (${g.day.toString().padLeft(2, '0')}/'
          '${g.month.toString().padLeft(2, '0')}/${g.year})';
    }
    return s;
  }
}

extension AppContext on BuildContext {
  AppState get app => watch<AppState>();
  AppState get appRead => read<AppState>();
}
