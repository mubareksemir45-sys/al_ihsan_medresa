/// Real Ethiopian (Ge'ez) calendar conversion based on Julian Day Numbers.
/// Dates are STORED in the database as Gregorian ISO text (YYYY-MM-DD)
/// and converted only for display / input.
class EthDate {
  final int year;
  final int month; // 1..13
  final int day; // 1..30 (month 13: 5 or 6)

  const EthDate(this.year, this.month, this.day);

  static const int _ethEpoch = 1724221; // JDN of 1 Meskerem, year 1 E.C.

  static const List<String> monthsAm = [
    'መስከረም', 'ጥቅምት', 'ኅዳር', 'ታኅሣሥ', 'ጥር', 'የካቲት', 'መጋቢት',
    'ሚያዝያ', 'ግንቦት', 'ሰኔ', 'ሐምሌ', 'ነሐሴ', 'ጳጉሜ',
  ];
  static const List<String> monthsEn = [
    'Meskerem', 'Tikimt', 'Hidar', 'Tahsas', 'Tir', 'Yekatit', 'Megabit',
    'Miazia', 'Ginbot', 'Sene', 'Hamle', 'Nehase', 'Pagume',
  ];
  /// Monday-first.
  static const List<String> weekdaysAm = [
    'ሰኞ', 'ማክሰኞ', 'ረቡዕ', 'ሐሙስ', 'አርብ', 'ቅዳሜ', 'እሁድ',
  ];
  static const List<String> weekdaysAr = [
    'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد',
  ];
  static const List<String> weekdaysEn = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday',
  ];

  static bool isLeapYear(int y) => y % 4 == 3;

  static int daysInMonth(int y, int m) =>
      m < 13 ? 30 : (isLeapYear(y) ? 6 : 5);

  // ---- Julian Day Number helpers ----
  static int _gregToJdn(int y, int m, int d) {
    final a = (14 - m) ~/ 12;
    final yy = y + 4800 - a;
    final mm = m + 12 * a - 3;
    return d +
        (153 * mm + 2) ~/ 5 +
        365 * yy +
        yy ~/ 4 -
        yy ~/ 100 +
        yy ~/ 400 -
        32045;
  }

  static List<int> _jdnToGreg(int j) {
    final a = j + 32044;
    final b = (4 * a + 3) ~/ 146097;
    final c = a - (146097 * b) ~/ 4;
    final d = (4 * c + 3) ~/ 1461;
    final e = c - (1461 * d) ~/ 4;
    final m = (5 * e + 2) ~/ 153;
    final day = e - (153 * m + 2) ~/ 5 + 1;
    final month = m + 3 - 12 * (m ~/ 10);
    final year = 100 * b + d - 4800 + m ~/ 10;
    return [year, month, day];
  }

  static int _ethToJdn(int y, int m, int d) =>
      _ethEpoch + 365 * (y - 1) + y ~/ 4 + 30 * (m - 1) + d - 1;

  static EthDate _jdnToEth(int j) {
    final days = j - _ethToJdn(1, 1, 1);
    final cycle = days ~/ 1461;
    final r = days % 1461;
    int k;
    int n;
    if (r < 365) {
      k = 0;
      n = r;
    } else if (r < 730) {
      k = 1;
      n = r - 365;
    } else if (r < 1096) {
      k = 2;
      n = r - 730;
    } else {
      k = 3;
      n = r - 1096;
    }
    return EthDate(cycle * 4 + k + 1, n ~/ 30 + 1, n % 30 + 1);
  }

  // ---- Public API ----
  factory EthDate.fromGregorian(DateTime g) =>
      _jdnToEth(_gregToJdn(g.year, g.month, g.day));

  factory EthDate.today() => EthDate.fromGregorian(DateTime.now());

  DateTime toGregorian() {
    final g = _jdnToGreg(_ethToJdn(year, month, day));
    return DateTime(g[0], g[1], g[2]);
  }

  /// Parses 'YYYY-MM-DD' (Gregorian) into an Ethiopian date. Returns null if invalid.
  static EthDate? fromIso(String? iso) {
    if (iso == null || iso.length < 10) return null;
    final p = iso.substring(0, 10).split('-');
    if (p.length != 3) return null;
    final y = int.tryParse(p[0]);
    final m = int.tryParse(p[1]);
    final d = int.tryParse(p[2]);
    if (y == null || m == null || d == null) return null;
    if (m < 1 || m > 12 || d < 1 || d > 31) return null;
    return EthDate.fromGregorian(DateTime(y, m, d));
  }

  /// Gregorian ISO text used for database storage.
  String toIso() => isoOf(toGregorian());

  /// 0 = Monday ... 6 = Sunday.
  int get weekdayMonFirst => _ethToJdn(year, month, day) % 7;

  @override
  bool operator ==(Object other) =>
      other is EthDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  static String isoOf(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  static String todayIso() => isoOf(DateTime.now());
}
