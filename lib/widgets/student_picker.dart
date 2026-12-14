import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../db/database.dart';

/// Class dropdown (+ optional student dropdown). Reports changes via [onChanged].
class StudentPicker extends StatefulWidget {
  final int? initialClassId;
  final int? initialStudentId;
  final bool classOnly;
  final bool allowAllClasses;
  final void Function(int? classId, int? studentId) onChanged;

  const StudentPicker({
    super.key,
    this.initialClassId,
    this.initialStudentId,
    this.classOnly = false,
    this.allowAllClasses = true,
    required this.onChanged,
  });

  @override
  State<StudentPicker> createState() => _StudentPickerState();
}

class _StudentPickerState extends State<StudentPicker> {
  List<Map<String, Object?>> _classes = [];
  List<Map<String, Object?>> _students = [];
  int? _classId;
  int? _studentId;

  @override
  void initState() {
    super.initState();
    _classId = widget.initialClassId;
    _studentId = widget.initialStudentId;
    _init();
  }

  Future<void> _init() async {
    final db = AppDb.instance;
    final classes = await db.query('classes',
        where: 'active = 1', orderBy: 'name COLLATE NOCASE');
    if (_studentId != null && _classId == null) {
      final r = await db.query('students', where: 'id = ?', args: [_studentId]);
      if (r.isNotEmpty) _classId = r.first['class_id'] as int?;
    }
    if (!mounted) return;
    _classes = classes;
    if (!widget.allowAllClasses &&
        _classId == null &&
        _classes.isNotEmpty) {
      _classId = _classes.first['id'] as int;
    }
    if (_classId != null && !_classes.any((c) => c['id'] == _classId)) {
      _classId = null;
    }
    await _loadStudents();
  }

  Future<void> _loadStudents() async {
    List<Map<String, Object?>> rows = [];
    if (!widget.classOnly) {
      final db = AppDb.instance;
      rows = _classId == null
          ? await db.query('students',
              where: 'active = 1', orderBy: 'full_name COLLATE NOCASE')
          : await db.query('students',
              where: 'active = 1 AND class_id = ?',
              args: [_classId],
              orderBy: 'full_name COLLATE NOCASE');
    }
    if (!mounted) return;
    setState(() {
      _students = rows;
      if (!_students.any((s) => s['id'] == _studentId)) _studentId = null;
    });
    widget.onChanged(_classId, _studentId);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.app.t;
    return Column(
      children: [
        DropdownButtonFormField<int?>(
          value: _classId,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: t('class_label'),
            prefixIcon: const Icon(Icons.class_),
          ),
          items: [
            if (widget.allowAllClasses)
              DropdownMenuItem<int?>(value: null, child: Text(t('all_classes'))),
            for (final c in _classes)
              DropdownMenuItem<int?>(
                  value: c['id'] as int, child: Text(c['name'] as String)),
          ],
          onChanged: (v) {
            setState(() {
              _classId = v;
              _studentId = null;
            });
            _loadStudents();
          },
        ),
        if (!widget.classOnly) ...[
          const SizedBox(height: 14),
          DropdownButtonFormField<int?>(
            value: _studentId,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: '${t('student')} *',
              prefixIcon: const Icon(Icons.person),
            ),
            items: [
              for (final s in _students)
                DropdownMenuItem<int?>(
                    value: s['id'] as int, child: Text(s['full_name'] as String)),
            ],
            validator: (v) => v == null ? t('required_field') : null,
            onChanged: (v) {
              setState(() => _studentId = v);
              widget.onChanged(_classId, _studentId);
            },
          ),
        ],
      ],
    );
  }
}
