import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';

import '../core/app_state.dart';
import '../core/constants.dart';
import '../core/ethiopian_date.dart';
import '../core/theme.dart';
import '../db/database.dart';
import '../widgets/common.dart';
import '../widgets/eth_date_picker.dart';
import '../widgets/student_picker.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});
  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  int? _classId;
  String _date = EthDate.todayIso();
  List<Map<String, Object?>> _students = [];
  final Map<int, String> _status = {};
  bool _saving = false;

  static const _colors = {
    'present': Color(0xFF2E7D32),
    'absent': Color(0xFFC62828),
    'late': Color(0xFFEF6C00),
    'excused': Color(0xFF1565C0),
  };

  Future<void> _loadStudents() async {
    final cid = _classId;
    if (cid == null) {
      setState(() {
        _students = [];
        _status.clear();
      });
      return;
    }
    final db = AppDb.instance;
    final students = await db.query('students',
        where: 'active = 1 AND class_id = ?',
        args: [cid],
        orderBy: 'full_name COLLATE NOCASE');
    final saved = await db.raw(
        'SELECT student_id, status FROM attendance WHERE date = ? AND student_id IN '
        '(SELECT id FROM students WHERE class_id = ?)',
        [_date, cid]);
    final map = {for (final r in saved) r['student_id'] as int: r['status'] as String};
    if (!mounted) return;
    setState(() {
      _students = students;
      _status.clear();
      for (final s in students) {
        final id = s['id'] as int;
        _status[id] = map[id] ?? 'present';
      }
    });
  }

  Future<void> _save() async {
    final app = context.appRead;
    if (_classId == null || _students.isEmpty) return;
    setState(() => _saving = true);
    try {
      final d = await AppDb.instance.db;
      final batch = d.batch();
      for (final s in _students) {
        final id = s['id'] as int;
        batch.insert(
            'attendance',
            {
              'student_id': id,
              'class_id': _classId,
              'date': _date,
              'status': _status[id] ?? 'present',
            },
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await batch.commit(noResult: true);
      if (!mounted) return;
      snack(context, app.t('saved_ok'));
    } catch (e) {
      if (!mounted) return;
      snack(context, app.t('error_generic'), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final t = app.t;
    final counts = {for (final k in kAttendanceStatuses) k: 0};
    for (final v in _status.values) {
      counts[v] = (counts[v] ?? 0) + 1;
    }
    return Scaffold(
      appBar: AppBar(title: Text(t('attendance'))),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: Column(
              children: [
                StudentPicker(
                  classOnly: true,
                  allowAllClasses: false,
                  onChanged: (c, _) {
                    _classId = c;
                    _loadStudents();
                  },
                ),
                const SizedBox(height: 12),
                EthDateField(
                  label: t('date'),
                  hint: t('hint_date'),
                  initialIso: _date,
                  isRequired: true,
                  requiredMessage: t('required_field'),
                  onChanged: (v) {
                    if (v != null) {
                      _date = v;
                      _loadStudents();
                    }
                  },
                ),
              ],
            ),
          ),
          if (_students.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 10,
                      children: [
                        for (final k in kAttendanceStatuses)
                          Text('${t('att_$k')}: ${app.n(counts[k] ?? 0)}',
                              style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: _colors[k])),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() {
                      for (final s in _students) {
                        _status[s['id'] as int] = 'present';
                      }
                    }),
                    child: Text(t('mark_all_present')),
                  ),
                ],
              ),
            ),
          Expanded(
            child: _classId == null
                ? EmptyState(icon: Icons.class_, text: t('no_classes'))
                : _students.isEmpty
                    ? EmptyState(icon: Icons.groups, text: t('no_students_in_class'))
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                        itemCount: _students.length,
                        itemBuilder: (_, i) {
                          final s = _students[i];
                          final id = s['id'] as int;
                          return Card(
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            child: Padding(
                              padding: const EdgeInsets.all(10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('${app.n(i + 1)}. ${s['full_name']}',
                                      style: const TextStyle(
                                          fontSize: 17, fontWeight: FontWeight.w600)),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 8,
                                    children: [
                                      for (final k in kAttendanceStatuses)
                                        ChoiceChip(
                                          label: Text(t('att_$k')),
                                          selected: _status[id] == k,
                                          selectedColor: _colors[k]!.withOpacity(0.25),
                                          onSelected: (_) =>
                                              setState(() => _status[id] = k),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
          if (_students.isNotEmpty)
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
                child: FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: const Icon(Icons.check_circle),
                  label: Text(t('save')),
                  style: FilledButton.styleFrom(
                      minimumSize: const Size(double.infinity, 54),
                      backgroundColor: kPrimary),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
