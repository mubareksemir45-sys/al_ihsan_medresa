import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/theme.dart';
import '../db/database.dart';
import '../widgets/common.dart';
import 'progress_screen.dart';
import 'student_form_screen.dart';

class StudentDetailScreen extends StatefulWidget {
  final int studentId;
  const StudentDetailScreen({super.key, required this.studentId});
  @override
  State<StudentDetailScreen> createState() => _StudentDetailScreenState();
}

class _StudentDetailScreenState extends State<StudentDetailScreen> {
  Map<String, Object?>? _s;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await AppDb.instance.raw(
        'SELECT s.*, c.name AS class_name FROM students s '
        'LEFT JOIN classes c ON c.id = s.class_id WHERE s.id = ?',
        [widget.studentId]);
    if (!mounted) return;
    setState(() {
      _s = rows.isEmpty ? null : rows.first;
      _loading = false;
    });
  }

  Future<void> _edit() async {
    await Navigator.push(context,
        MaterialPageRoute(builder: (_) => StudentFormScreen(student: _s)));
    _load();
  }

  Future<void> _delete() async {
    final app = context.appRead;
    final ok = await confirmDialog(context,
        message: app.t('confirm_delete_student'),
        confirmText: app.t('delete'));
    if (!ok) return;
    await AppDb.instance.deleteRow('students', widget.studentId);
    if (!mounted) return;
    snack(context, app.t('deleted_ok'));
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final t = app.t;
    final s = _s;
    return Scaffold(
      appBar: AppBar(title: Text(t('student_details'))),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : s == null
              ? EmptyState(icon: Icons.person_off, text: t('no_data'))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Center(
                      child: CircleAvatar(
                        radius: 40,
                        backgroundColor: kPrimary.withOpacity(0.12),
                        child: Text((s['full_name'] as String).characters.first,
                            style: const TextStyle(
                                fontSize: 36,
                                fontWeight: FontWeight.bold,
                                color: kPrimary)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Center(
                      child: Text(s['full_name'] as String,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 22, fontWeight: FontWeight.bold, height: 1.4)),
                    ),
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            InfoRow(t('student_no'), s['student_no'] as String?),
                            InfoRow(
                                t('gender'),
                                s['gender'] == 'F' ? t('female') : t('male')),
                            InfoRow(t('birth_date'),
                                app.date(s['birth_date'] as String?)),
                            InfoRow(t('phone'), s['phone'] as String?),
                            InfoRow(t('guardian_name'),
                                s['guardian_name'] as String?),
                            InfoRow(t('guardian_phone'),
                                s['guardian_phone'] as String?),
                            InfoRow(t('class_label'), s['class_name'] as String?),
                            InfoRow(t('registration_date'),
                                app.date(s['registration_date'] as String?)),
                            InfoRow(t('address'), s['address'] as String?),
                            InfoRow(t('notes'), s['notes'] as String?),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) =>
                                  ProgressScreen(studentId: widget.studentId))),
                      icon: const Icon(Icons.trending_up),
                      label: Text(t('progress')),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _edit,
                      icon: const Icon(Icons.edit),
                      label: Text(t('edit')),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red.shade700,
                          side: BorderSide(color: Colors.red.shade700)),
                      onPressed: _delete,
                      icon: const Icon(Icons.delete),
                      label: Text(t('delete')),
                    ),
                  ],
                ),
    );
  }
}
