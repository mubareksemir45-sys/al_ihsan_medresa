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

class HomeworkScreen extends StatefulWidget {
  const HomeworkScreen({super.key});
  @override
  State<HomeworkScreen> createState() => _HomeworkScreenState();
}

class _HomeworkScreenState extends State<HomeworkScreen> {
  List<Map<String, Object?>> _rows = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await AppDb.instance.raw(
        'SELECT h.*, c.name AS class_name, '
        '(SELECT COUNT(*) FROM students s WHERE s.class_id = h.class_id AND s.active = 1) AS total, '
        "(SELECT COUNT(*) FROM homework_submissions x WHERE x.homework_id = h.id AND x.status IN ('done','late')) AS done "
        'FROM homework h LEFT JOIN classes c ON c.id = h.class_id '
        'ORDER BY h.assigned_date DESC, h.id DESC');
    if (!mounted) return;
    setState(() {
      _rows = rows;
      _loading = false;
    });
  }

  Future<void> _new() async {
    await Navigator.push(
        context, MaterialPageRoute(builder: (_) => const HomeworkFormScreen()));
    _load();
  }

  Future<void> _open(Map<String, Object?> h) async {
    await Navigator.push(context,
        MaterialPageRoute(builder: (_) => HomeworkDetailScreen(homework: h)));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final t = app.t;
    return Scaffold(
      appBar: AppBar(title: Text(t('homework'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _new,
        icon: const Icon(Icons.add),
        label: Text(t('new_homework')),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _rows.isEmpty
              ? EmptyState(icon: Icons.assignment, text: t('no_homework'))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
                  itemCount: _rows.length,
                  itemBuilder: (_, i) {
                    final h = _rows[i];
                    final due = h['due_date'] as String?;
                    final sub = [
                      h['class_name'] as String? ?? '',
                      if (due != null) '${t('due_date')}: ${app.date(due)}',
                      '${t('hw_done')}: ${app.n(h['done'] as int)}/${app.n(h['total'] as int)}',
                    ].where((e) => e.isNotEmpty).join('\n');
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 6),
                        leading: const CircleAvatar(
                            backgroundColor: Color(0x221B6B4A),
                            child: Icon(Icons.assignment, color: kPrimary)),
                        title: Text(h['title'] as String,
                            style: const TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w600)),
                        subtitle: Text(sub),
                        isThreeLine: true,
                        onTap: () => _open(h),
                      ),
                    );
                  },
                ),
    );
  }
}

class HomeworkFormScreen extends StatefulWidget {
  const HomeworkFormScreen({super.key});
  @override
  State<HomeworkFormScreen> createState() => _HomeworkFormScreenState();
}

class _HomeworkFormScreenState extends State<HomeworkFormScreen> {
  final _formKey = GlobalKey<FormState>();
  int? _classId;
  final _title = TextEditingController();
  final _desc = TextEditingController();
  String _assigned = EthDate.todayIso();
  String? _due;
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final app = context.appRead;
    if (_classId == null) {
      snack(context, app.t('no_classes'), error: true);
      return;
    }
    setState(() => _saving = true);
    try {
      int? teacherId;
      final cr = await AppDb.instance
          .query('classes', where: 'id = ?', args: [_classId]);
      if (cr.isNotEmpty) teacherId = cr.first['teacher_id'] as int?;
      await AppDb.instance.insert('homework', {
        'class_id': _classId,
        'teacher_id': teacherId,
        'title': _title.text.trim(),
        'description': _desc.text.trim().isEmpty ? null : _desc.text.trim(),
        'assigned_date': _assigned,
        'due_date': _due,
      });
      if (!mounted) return;
      snack(context, app.t('saved_ok'));
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      snack(context, app.t('error_generic'), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.app.t;
    return FormScaffold(
      title: t('new_homework'),
      formKey: _formKey,
      saving: _saving,
      onSave: _save,
      children: [
        const SizedBox(height: 12),
        StudentPicker(
          classOnly: true,
          allowAllClasses: false,
          onChanged: (c, _) => _classId = c,
        ),
        kGap,
        TextFormField(
          controller: _title,
          decoration: InputDecoration(
              labelText: '${t('homework_title')} *',
              prefixIcon: const Icon(Icons.title)),
          validator: (v) =>
              (v == null || v.trim().isEmpty) ? t('required_field') : null,
        ),
        kGap,
        TextFormField(
          controller: _desc,
          maxLines: 4,
          decoration: InputDecoration(
              labelText: t('description'), alignLabelWithHint: true),
        ),
        kGap,
        EthDateField(
          label: t('assigned_date'),
          hint: t('hint_date'),
          initialIso: _assigned,
          isRequired: true,
          requiredMessage: t('required_field'),
          onChanged: (v) {
            if (v != null) _assigned = v;
          },
        ),
        kGap,
        EthDateField(
          label: t('due_date'),
          hint: t('hint_date'),
          initialIso: _due,
          onChanged: (v) => _due = v,
        ),
      ],
    );
  }
}

class HomeworkDetailScreen extends StatefulWidget {
  final Map<String, Object?> homework;
  const HomeworkDetailScreen({super.key, required this.homework});
  @override
  State<HomeworkDetailScreen> createState() => _HomeworkDetailScreenState();
}

class _HomeworkDetailScreenState extends State<HomeworkDetailScreen> {
  List<Map<String, Object?>> _students = [];
  final Map<int, String> _status = {};

  int get _hid => widget.homework['id'] as int;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final db = AppDb.instance;
    final students = await db.query('students',
        where: 'active = 1 AND class_id = ?',
        args: [widget.homework['class_id']],
        orderBy: 'full_name COLLATE NOCASE');
    final subs = await db.query('homework_submissions',
        where: 'homework_id = ?', args: [_hid]);
    if (!mounted) return;
    setState(() {
      _students = students;
      _status
        ..clear()
        ..addAll({
          for (final r in subs) r['student_id'] as int: r['status'] as String
        });
    });
  }

  Future<void> _set(int studentId, String status) async {
    setState(() => _status[studentId] = status);
    final d = await AppDb.instance.db;
    await d.insert(
        'homework_submissions',
        {
          'homework_id': _hid,
          'student_id': studentId,
          'status': status,
          'submitted_date':
              (status == 'done' || status == 'late') ? EthDate.todayIso() : null,
        },
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> _delete() async {
    final app = context.appRead;
    final ok = await confirmDialog(context,
        message: app.t('confirm_delete_msg'), confirmText: app.t('delete'));
    if (!ok) return;
    await AppDb.instance.deleteRow('homework', _hid);
    if (!mounted) return;
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final t = app.t;
    final h = widget.homework;
    return Scaffold(
      appBar: AppBar(
        title: Text(h['title'] as String),
        actions: [
          IconButton(
              tooltip: t('delete'), icon: const Icon(Icons.delete), onPressed: _delete),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          if ((h['description'] as String?)?.isNotEmpty == true)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(h['description'] as String,
                    style: const TextStyle(fontSize: 16, height: 1.5)),
              ),
            ),
          if (_students.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 30),
              child: EmptyState(icon: Icons.groups, text: t('no_students_in_class')),
            ),
          for (final s in _students)
            Card(
              margin: const EdgeInsets.symmetric(vertical: 4),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s['full_name'] as String,
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final k in kHomeworkStatuses)
                          ChoiceChip(
                            label: Text(t('hw_$k')),
                            selected: (_status[s['id'] as int] ?? 'pending') == k,
                            onSelected: (_) => _set(s['id'] as int, k),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
