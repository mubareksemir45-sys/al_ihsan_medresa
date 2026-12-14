import 'package:flutter_test/flutter_test.dart';
import 'package:al_ihsan_madrasa/core/ethiopian_date.dart';
import 'package:al_ihsan_madrasa/core/geez_numbers.dart';

void main() {
  test('Gregorian -> Ethiopian known dates', () {
    final cases = <List<int>>[
      [2023, 9, 12, 2016, 1, 1],
      [2024, 1, 1, 2016, 4, 22],
      [2026, 12, 14, 2019, 4, 5],
      [2024, 9, 11, 2017, 1, 1],
      [2023, 9, 11, 2015, 13, 6],
      [2026, 9, 11, 2019, 1, 1],
      [2000, 1, 1, 1992, 4, 22],
    ];
    for (final c in cases) {
      final e = EthDate.fromGregorian(DateTime(c[0], c[1], c[2]));
      expect(e, EthDate(c[3], c[4], c[5]), reason: '${c[0]}-${c[1]}-${c[2]}');
      final g = EthDate(c[3], c[4], c[5]).toGregorian();
      expect([g.year, g.month, g.day], [c[0], c[1], c[2]]);
    }
  });

  test('60-year round trip and Pagume length', () {
    var d = DateTime(1970, 1, 1);
    for (var i = 0; i < 365 * 60; i++) {
      final e = EthDate.fromGregorian(d);
      final back = e.toGregorian();
      expect([back.year, back.month, back.day], [d.year, d.month, d.day]);
      expect(e.day <= EthDate.daysInMonth(e.year, e.month), true);
      d = DateTime(d.year, d.month, d.day + 1);
    }
  });

  test('weekday: Monday 14 Dec 2026 is index 0', () {
    final e = EthDate.fromGregorian(DateTime(2026, 12, 14));
    expect(e.weekdayMonFirst, 0);
  });

  test('Ge\'ez numerals', () {
    expect(toGeez(1), '፩');
    expect(toGeez(10), '፲');
    expect(toGeez(19), '፲፱');
    expect(toGeez(100), '፻');
    expect(toGeez(2019), '፳፻፲፱');
    expect(toGeez(10000), '፼');
  });
}
