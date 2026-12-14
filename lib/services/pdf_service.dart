import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../core/app_state.dart';
import '../core/constants.dart';
import '../core/ethiopian_date.dart';
import '../core/quran_data.dart';
import '../db/database.dart';
import 'stats.dart';

/// Builds PDF reports. Text uses Noto Sans Ethiopic (bundled), so Amharic
/// prints correctly. Arabic surah names are printed as "Surah N" because the
/// PDF library cannot join Arabic letters.
class PdfService {
  static Future<pw.Document> _newDoc() async {
    Future<pw.Font> f(String n) async =>
        pw.Font.ttf(await rootBundle.load('assets/fonts/$n'));
    // DejaVu Sans is the base font: it has digits, %, dashes and Latin text.
    // Noto Sans Ethiopic is the per-character fallback for Amharic letters
    // (the Ethiopic font itself has no digits, which made numbers vanish).
    final latin = await f('DejaVuSans-Regular.ttf');
    final latinBold = await f('DejaVuSans-Bold.ttf');
    final ethiopic = await f('NotoSansEthiopic-Regular.ttf');
    return pw.Document(
        theme: pw.ThemeData.withFont(
      base: latin,
      bold: latinBold,
      fontFallback: [ethiopic],
    ));
  }

  /// PDFs always use plain 0-9 digits (never Ge'ez numerals) and never Arabic
  /// script text (the PDF library cannot join Arabic letters).
  static AppState _plain(AppState a) {
    final p = AppState();
    p.lang = a.lang == 'ar' ? 'am' : a.lang;
    p.useGeez = false;
    p.showGregorian = a.showGregorian;
    return p;
  }

  static Future<String> _save(pw.Document doc, String name) async {
    final dir = await getTemporaryDirectory();
    final path = p.join(dir.path, name);
    await File(path).writeAsBytes(await doc.save());
    return path;
  }

  static String _stamp() {
    final e = EthDate.today();
    return '${e.year}-${e.month.toString().padLeft(2, '0')}-${e.day.toString().padLeft(2, '0')}';
  }

  static pw.Widget _title(AppState app, String title) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(app.t('app_name'),
              style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 2),
          pw.Text(title, style: const pw.TextStyle(fontSize: 15)),
          pw.Text(app.date(EthDate.todayIso()),
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
          pw.Divider(thickness: 1.2),
        ],
      );

  static pw.Widget _h(String text) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 14, bottom: 4),
        child: pw.Text(text,
            style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
      );

  static pw.Widget _table(List<String> headers, List<List<String>> data) =>
      pw.TableHelper.fromTextArray(
        headers: headers,
        data: data,
        border: pw.TableBorder.all(color: PdfColors.grey500, width: 0.5),
        headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
        headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
        cellStyle: const pw.TextStyle(fontSize: 10),
        cellPadding: const pw.EdgeInsets.all(4),
      );

  static pw.Widget _kv(String k, String v) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 2),
        child: pw.Row(children: [
          pw.SizedBox(
              width: 130,
              child: pw.Text(k,
                  style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey700))),
          pw.Expanded(child: pw.Text(v.isEmpty ? '—' : v, style: const pw.TextStyle(fontSize: 11))),
        ]),
      );

  // ------------------------------------------------------ student report card
  static Future<String> studentCard(AppState app, int studentId) async {
    app = _plain(app);
    final t = app.t;
    final rows = await AppDb.instance.raw(
        'SELECT s.*, c.name AS class_name FROM students s '
        'LEFT JOIN classes c ON c.id = s.class_id WHERE s.id = ?',
        [studentId]);
    final s = rows.first;
    final st = await StudentStats.load(studentId);
    final doc = await _newDoc();
    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      build: (ctx) => [
        _title(app, t('student_report')),
        _kv(t('full_name'), s['full_name'] as String),
        _kv(t('student_no'), (s['student_no'] as String?) ?? ''),
        _kv(t('class_label'), (s['class_name'] as String?) ?? ''),
        _kv(t('birth_date'), app.date(s['birth_date'] as String?)),
        _kv(t('guardian_name'), (s['guardian_name'] as String?) ?? ''),
        _kv(t('guardian_phone'), (s['guardian_phone'] as String?) ?? ''),
        _h(t('attendance')),
        _table([
          for (final k in kAttendanceStatuses) t('att_$k'),
          t('attendance_rate'),
        ], [
          [
            for (final k in kAttendanceStatuses) app.n(st.attendance[k] ?? 0),
            st.attendanceTotal == 0 ? '—' : '${app.n(pct(st.attendanceRate))}%',
          ]
        ]),
        _h('${t('nazra')} / ${t('tajweed')}'),
        _table([
          t('assessment_kind'),
          t('count'),
          t('average'),
        ], [
          for (final k in ['nazra', 'tajweed'])
            [
              t(k),
              app.n(st.assessCount[k] ?? 0),
              st.assessAvg.containsKey(k) ? '${app.n(pct(st.assessAvg[k]!))}%' : '—',
            ],
        ]),
        if (st.assessments.isNotEmpty) ...[
          _h(t('recent_assessments')),
          _table([
            t('date'),
            t('assessment_kind'),
            t('quran_portion'),
            t('total'),
          ], [
            for (final a in st.assessments)
              [
                app.date(a['assessment_date'] as String?),
                t(a['kind'] as String),
                surahRangePlain(app, a['surah'], a['from_ayah'], a['to_ayah']),
                (a['max_total'] as num? ?? 0) > 0
                    ? '${app.n(pct((a['total_score'] as num) * 100 / (a['max_total'] as num)))}%'
                    : '—',
              ],
          ]),
        ],
        _h(t('quran')),
        pw.Text(
            '${t('lessons_count')}: ${app.n(st.quranCount)}    ${t('pages')}: ${st.quranPages.toStringAsFixed(st.quranPages % 1 == 0 ? 0 : 1)}',
            style: const pw.TextStyle(fontSize: 11)),
        if (st.quran.isNotEmpty) ...[
          pw.SizedBox(height: 4),
          _table([
            t('date'),
            t('lesson_type'),
            t('quran_portion'),
            t('lesson_status'),
          ], [
            for (final q in st.quran)
              [
                app.date(q['date'] as String?),
                t('qt_${q['type']}'),
                surahRangePlain(app, q['surah'], q['from_ayah'], q['to_ayah']),
                q['status'] == null ? '' : t('qs_${q['status']}'),
              ],
          ]),
        ],
        _h(t('homework')),
        _table([
          for (final k in kHomeworkStatuses) t('hw_$k'),
        ], [
          [for (final k in kHomeworkStatuses) app.n(st.homework[k] ?? 0)],
        ]),
        pw.SizedBox(height: 36),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text('${t('teacher_label')}: ______________'),
            pw.Text('${t('guardian_name')}: ______________'),
          ],
        ),
      ],
    ));
    return _save(doc, 'student_report_${studentId}_${_stamp()}.pdf');
  }

  // ------------------------------------------------- class attendance report
  static Future<String> classAttendance(
      AppState app, int classId, String fromIso, String toIso) async {
    app = _plain(app);
    final t = app.t;
    final cls = (await AppDb.instance.query('classes', where: 'id = ?', args: [classId])).first;
    final rows = await AppDb.instance.raw(
        'SELECT s.full_name, '
        "IFNULL(SUM(a.status = 'present'), 0) AS p, "
        "IFNULL(SUM(a.status = 'absent'), 0) AS ab, "
        "IFNULL(SUM(a.status = 'late'), 0) AS l, "
        "IFNULL(SUM(a.status = 'excused'), 0) AS e "
        'FROM students s LEFT JOIN attendance a ON a.student_id = s.id AND a.date BETWEEN ? AND ? '
        'WHERE s.class_id = ? AND s.active = 1 GROUP BY s.id ORDER BY s.full_name COLLATE NOCASE',
        [fromIso, toIso, classId]);
    final doc = await _newDoc();
    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      build: (ctx) => [
        _title(app, t('class_attendance_report')),
        _kv(t('class_label'), cls['name'] as String),
        _kv(t('period'), '${app.date(fromIso)}  →  ${app.date(toIso)}'),
        pw.SizedBox(height: 10),
        _table([
          '#',
          t('full_name'),
          for (final k in kAttendanceStatuses) t('att_$k'),
          t('attendance_rate'),
        ], [
          for (var i = 0; i < rows.length; i++)
            () {
              final r = rows[i];
              final pr = (r['p'] as num).toInt();
              final ab = (r['ab'] as num).toInt();
              final l = (r['l'] as num).toInt();
              final e = (r['e'] as num).toInt();
              final tot = pr + ab + l + e;
              return [
                app.n(i + 1),
                r['full_name'] as String,
                app.n(pr),
                app.n(ab),
                app.n(l),
                app.n(e),
                tot == 0 ? '—' : '${app.n(pct((pr + l) * 100 / tot))}%',
              ];
            }(),
        ]),
      ],
    ));
    return _save(doc, 'class_attendance_${classId}_${_stamp()}.pdf');
  }

  // -------------------------------------------------------------- class roster
  static Future<String> classRoster(AppState app, int classId) async {
    app = _plain(app);
    final t = app.t;
    final cls = (await AppDb.instance.raw(
            'SELECT c.*, te.full_name AS teacher_name FROM classes c '
            'LEFT JOIN teachers te ON te.id = c.teacher_id WHERE c.id = ?',
            [classId]))
        .first;
    final rows = await AppDb.instance.query('students',
        where: 'active = 1 AND class_id = ?',
        args: [classId],
        orderBy: 'full_name COLLATE NOCASE');
    final doc = await _newDoc();
    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      build: (ctx) => [
        _title(app, t('class_roster')),
        _kv(t('class_label'), cls['name'] as String),
        _kv(t('teacher_label'), (cls['teacher_name'] as String?) ?? ''),
        _kv(t('level'), t('level_${cls['level']}')),
        _kv(t('students_count'), app.n(rows.length)),
        pw.SizedBox(height: 10),
        _table([
          '#',
          t('full_name'),
          t('student_no'),
          t('gender'),
          t('guardian_phone'),
        ], [
          for (var i = 0; i < rows.length; i++)
            [
              app.n(i + 1),
              rows[i]['full_name'] as String,
              (rows[i]['student_no'] as String?) ?? '',
              rows[i]['gender'] == 'F' ? t('female') : t('male'),
              (rows[i]['guardian_phone'] as String?) ?? '',
            ],
        ]),
      ],
    ));
    return _save(doc, 'class_roster_${classId}_${_stamp()}.pdf');
  }
}
