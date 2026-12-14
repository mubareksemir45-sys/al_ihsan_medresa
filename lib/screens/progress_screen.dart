import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/constants.dart';
import '../core/quran_data.dart';
import '../core/theme.dart';
import '../services/stats.dart';
import '../widgets/common.dart';
import '../widgets/student_picker.dart';
import 'quran_screen.dart';

class ProgressScreen extends StatefulWidget {
  final int? studentId;
  const ProgressScreen({super.key, this.studentId});
  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  int? _studentId;
  StudentStats? _stats;

  @override
  void initState() {
    super.initState();
    _studentId = widget.studentId;
  }

  Future<void> _load() async {
    final id = _studentId;
    if (id == null) {
      setState(() => _stats = null);
      return;
    }
    final s = await StudentStats.load(id);
    if (!mounted) return;
    setState(() => _stats = s);
  }

  Widget _card(String title, IconData icon, List<Widget> children) => Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Icon(icon, color: kPrimary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(title,
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold, color: kPrimary)),
                ),
              ]),
              const Divider(),
              ...children,
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final t = app.t;
    final s = _stats;
    return Scaffold(
      appBar: AppBar(title: Text(t('progress'))),
      floatingActionButton: _studentId == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () async {
                await Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => QuranFormScreen(studentId: _studentId)));
                _load();
              },
              icon: const Icon(Icons.add),
              label: Text(t('new_lesson')),
            ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
        children: [
          StudentPicker(
            initialStudentId: widget.studentId,
            onChanged: (c, st) {
              _studentId = st;
              _load();
            },
          ),
          const SizedBox(height: 12),
          if (s == null)
            Padding(
              padding: const EdgeInsets.only(top: 40),
              child: EmptyState(icon: Icons.trending_up, text: t('choose_student_first')),
            )
          else ...[
            _card(t('attendance'), Icons.fact_check, [
              if (s.attendanceTotal == 0)
                Text(t('no_data'))
              else ...[
                Text('${t('attendance_rate')}: ${app.n(pct(s.attendanceRate))}%',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Wrap(spacing: 14, children: [
                  for (final k in kAttendanceStatuses)
                    Text('${t('att_$k')}: ${app.n(s.attendance[k] ?? 0)}'),
                ]),
              ],
            ]),
            _card(t('quran'), Icons.menu_book, [
              Text('${t('lessons_count')}: ${app.n(s.quranCount)}   •   ${t('pages')}: ${s.quranPages.toStringAsFixed(s.quranPages % 1 == 0 ? 0 : 1)}'),
              const SizedBox(height: 6),
              if (s.quran.isEmpty) Text(t('no_data')),
              for (final r in s.quran)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Text(
                      '• ${app.date(r['date'] as String?)} — ${t('qt_${r['type']}')} ${surahRangeText(app, r['surah'], r['from_ayah'], r['to_ayah'])}'),
                ),
            ]),
            _card('${t('nazra')} / ${t('tajweed')}', Icons.assignment_turned_in, [
              for (final k in ['nazra', 'tajweed'])
                Text(
                    '${t(k)}: ${s.assessAvg.containsKey(k) ? '${app.n(pct(s.assessAvg[k]!))}%  (${app.n(s.assessCount[k] ?? 0)})' : '—'}',
                    style: const TextStyle(fontSize: 16, height: 1.7)),
            ]),
            _card(t('homework'), Icons.assignment, [
              if (s.homework.isEmpty)
                Text(t('no_data'))
              else
                Wrap(spacing: 14, children: [
                  for (final k in kHomeworkStatuses)
                    Text('${t('hw_$k')}: ${app.n(s.homework[k] ?? 0)}'),
                ]),
            ]),
          ],
        ],
      ),
    );
  }
}
