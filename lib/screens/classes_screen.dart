import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/constants.dart';
import '../core/theme.dart';
import '../db/database.dart';
import '../widgets/common.dart';

class ClassesScreen extends StatefulWidget {
  const ClassesScreen({super.key});
  @override
  State<ClassesScreen> createState() => _ClassesScreenState();
}

class _ClassesScreenState extends State<ClassesScreen> {
  List<Map<String, Object?>> _rows = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await AppDb.instance.raw(
        'SELECT c.*, t.full_name AS teacher_name, '
        '(SELECT COUNT(*) FROM students s WHERE s.class_id = c.id AND s.active = 1) AS student_count '
        'FROM classes c LEFT JOIN teachers t ON t.id = c.teacher_id '
        'WHERE c.active = 1 ORDER BY c.name COLLATE NOCASE');
    if (!mounted) return;
    setState(() {
      _rows = rows;
      _loading = false;
    });
  }

  Future<void> _open([Map<String, Object?>? cls]) async {
    await Navigator.push(context,
        MaterialPageRoute(builder: (_) => ClassFormScreen(classRow: cls)));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final t = app.t;
    return Scaffold(
      appBar: AppBar(title: Text(t('classes'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(),
        icon: const Icon(Icons.add),
        label: Text(t('new_class')),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _rows.isEmpty
              ? EmptyState(icon: Icons.class_, text: t('no_classes'))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
                  itemCount: _rows.length,
                  itemBuilder: (_, i) {
                    final r = _rows[i];
                    final level = t('level_${r['level']}');
                    final teacher = r['teacher_name'] as String?;
                    final cnt = r['student_count'] as int? ?? 0;
                    final sub = [
                      level,
                      teacher ?? t('no_teacher'),
                      '${app.n(cnt)} ${t('students_count')}',
                    ].join('  •  ');
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 6),
                        leading: CircleAvatar(
                          radius: 24,
                          backgroundColor: kPrimary.withOpacity(0.12),
                          child: const Icon(Icons.class_, color: kPrimary),
                        ),
                        title: Text(r['name'] as String,
                            style: const TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w600)),
                        subtitle: Text(sub),
                        trailing: const Icon(Icons.edit, color: kPrimary),
                        onTap: () => _open(r),
                      ),
                    );
                  },
                ),
    );
  }
}

class ClassFormScreen extends StatefulWidget {
  final Map<String, Object?>? classRow;
  const ClassFormScreen({super.key, this.classRow});
  @override
  State<ClassFormScreen> createState() => _ClassFormScreenState();
}

class _ClassFormScreenState extends State<ClassFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _schedule;
  late final TextEditingController _notes;
  String _level = 'general';
  int? _teacherId;
  List<Map<String, Object?>> _teachers = [];
  bool _saving = false;

  bool get _isEdit => widget.classRow != null;
  String _s(String k) => (widget.classRow?[k] as String?) ?? '';

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: _s('name'));
    _schedule = TextEditingController(text: _s('schedule'));
    _notes = TextEditingController(text: _s('notes'));
    _level = (widget.classRow?['level'] as String?) ?? 'general';
    if (!kLevels.contains(_level)) _level = 'general';
    _teacherId = widget.classRow?['teacher_id'] as int?;
    _loadTeachers();
  }

  @override
  void dispose() {
    _name.dispose();
    _schedule.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _loadTeachers() async {
    final rows = await AppDb.instance.query('teachers',
        where: 'active = 1', orderBy: 'full_name COLLATE NOCASE');
    if (!mounted) return;
    setState(() => _teachers = rows);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final app = context.appRead;
    setState(() => _saving = true);
    String? orNull(TextEditingController c) {
      final v = c.text.trim();
      return v.isEmpty ? null : v;
    }

    final values = <String, Object?>{
      'name': _name.text.trim(),
      'level': _level,
      'teacher_id': _teacherId,
      'schedule': orNull(_schedule),
      'notes': orNull(_notes),
    };
    try {
      final db = AppDb.instance;
      if (_isEdit) {
        await db.update('classes', values, widget.classRow!['id'] as int);
      } else {
        await db.insert('classes', values);
      }
      if (!mounted) return;
      snack(context, app.t('saved_ok'));
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      snack(context, app.t('error_generic'), error: true);
    }
  }

  Future<void> _delete() async {
    final app = context.appRead;
    final ok = await confirmDialog(context,
        message: app.t('confirm_delete_class'), confirmText: app.t('delete'));
    if (!ok) return;
    await AppDb.instance.deleteRow('classes', widget.classRow!['id'] as int);
    if (!mounted) return;
    snack(context, app.t('deleted_ok'));
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final t = app.t;
    return FormScaffold(
      title: _isEdit ? t('edit_class') : t('new_class'),
      formKey: _formKey,
      saving: _saving,
      onSave: _save,
      actions: _isEdit
          ? [IconButton(tooltip: t('delete'), icon: const Icon(Icons.delete), onPressed: _delete)]
          : null,
      children: [
        const SizedBox(height: 12),
        TextFormField(
          controller: _name,
          decoration: InputDecoration(
            labelText: '${t('class_label')} *',
            prefixIcon: const Icon(Icons.class_),
          ),
          validator: (v) =>
              (v == null || v.trim().isEmpty) ? t('required_field') : null,
        ),
        kGap,
        DropdownButtonFormField<String>(
          value: _level,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: t('level'),
            prefixIcon: const Icon(Icons.stairs),
          ),
          items: [
            for (final l in kLevels)
              DropdownMenuItem(value: l, child: Text(t('level_$l'))),
          ],
          onChanged: (v) => setState(() => _level = v ?? _level),
        ),
        kGap,
        DropdownButtonFormField<int?>(
          value: _teachers.any((x) => x['id'] == _teacherId) ? _teacherId : null,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: t('teacher_label'),
            prefixIcon: const Icon(Icons.school),
          ),
          items: [
            DropdownMenuItem<int?>(value: null, child: Text(t('no_teacher'))),
            for (final x in _teachers)
              DropdownMenuItem<int?>(
                  value: x['id'] as int, child: Text(x['full_name'] as String)),
          ],
          onChanged: (v) => setState(() => _teacherId = v),
        ),
        kGap,
        TextFormField(
          controller: _schedule,
          decoration: InputDecoration(
            labelText: t('schedule'),
            prefixIcon: const Icon(Icons.schedule),
          ),
        ),
        kGap,
        TextFormField(
          controller: _notes,
          maxLines: 3,
          decoration: InputDecoration(
            labelText: t('notes'),
            alignLabelWithHint: true,
            prefixIcon: const Icon(Icons.note_alt),
          ),
        ),
      ],
    );
  }
}
