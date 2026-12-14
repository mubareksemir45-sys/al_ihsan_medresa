import '../db/database.dart';

/// Everything shown on the progress screen and in the student report card.
class StudentStats {
  final Map<String, int> attendance; // status -> count
  final int quranCount;
  final double quranPages;
  final List<Map<String, Object?>> quran; // recent entries
  final Map<String, int> assessCount; // kind -> count
  final Map<String, double> assessAvg; // kind -> average percent
  final List<Map<String, Object?>> assessments; // recent
  final Map<String, int> homework; // status -> count

  StudentStats({
    required this.attendance,
    required this.quranCount,
    required this.quranPages,
    required this.quran,
    required this.assessCount,
    required this.assessAvg,
    required this.assessments,
    required this.homework,
  });

  int get attendanceTotal => attendance.values.fold(0, (a, b) => a + b);

  /// Share of days the student was present or late (0..100).
  double get attendanceRate {
    final tot = attendanceTotal;
    if (tot == 0) return 0;
    return ((attendance['present'] ?? 0) + (attendance['late'] ?? 0)) *
        100.0 /
        tot;
  }

  static Future<StudentStats> load(int studentId) async {
    final db = AppDb.instance;
    final att = <String, int>{};
    for (final r in await db.raw(
        'SELECT status, COUNT(*) AS c FROM attendance WHERE student_id = ? GROUP BY status',
        [studentId])) {
      att[r['status'] as String] = r['c'] as int;
    }
    final q = await db.raw(
        'SELECT COUNT(*) AS c, IFNULL(SUM(pages), 0) AS p FROM quran_progress WHERE student_id = ?',
        [studentId]);
    final quran = await db.raw(
        'SELECT * FROM quran_progress WHERE student_id = ? ORDER BY date DESC, id DESC LIMIT 8',
        [studentId]);
    final cnt = <String, int>{};
    final avg = <String, double>{};
    for (final r in await db.raw(
        'SELECT kind, COUNT(*) AS c, AVG(total_score * 100.0 / max_total) AS a '
        'FROM assessments WHERE student_id = ? AND max_total > 0 GROUP BY kind',
        [studentId])) {
      cnt[r['kind'] as String] = r['c'] as int;
      avg[r['kind'] as String] = (r['a'] as num?)?.toDouble() ?? 0;
    }
    final recent = await db.raw(
        'SELECT * FROM assessments WHERE student_id = ? ORDER BY assessment_date DESC, id DESC LIMIT 8',
        [studentId]);
    final hw = <String, int>{};
    for (final r in await db.raw(
        'SELECT status, COUNT(*) AS c FROM homework_submissions WHERE student_id = ? GROUP BY status',
        [studentId])) {
      hw[r['status'] as String] = r['c'] as int;
    }
    return StudentStats(
      attendance: att,
      quranCount: q.first['c'] as int,
      quranPages: (q.first['p'] as num).toDouble(),
      quran: quran,
      assessCount: cnt,
      assessAvg: avg,
      assessments: recent,
      homework: hw,
    );
  }
}

/// Formats a percentage without decimals, e.g. 86.4 -> 86.
int pct(double v) => v.round();

/// Parses a decimal typed by the user ('7,5' or '7.5').
double? parseNum(String? s) =>
    double.tryParse((s ?? '').trim().replaceAll(',', '.'));
