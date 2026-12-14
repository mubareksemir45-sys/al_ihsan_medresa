import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/ethiopian_date.dart';
import '../core/quran_data.dart';
import '../db/database.dart';
import '../services/stats.dart';
import '../widgets/common.dart';
import '../widgets/eth_date_picker.dart';
import '../widgets/student_picker.dart';
import '../widgets/surah_range.dart';

const List<String> kQuranTypes = ['new', 'revision', 'hifz', 'nazra'];
const List<String> kQuranStatuses = ['completed', 'partial', 'repeat'];

class QuranScreen extends StatefulWidget {
  const QuranScreen({super.key});
  @override
  State<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends State<QuranScreen> {
  List<Map<String, Object?>> _rows = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await AppDb.instance.raw(
        'SELECT q.*, s.full_name AS student_name FROM quran_progress q '
        'JOIN students s ON s.id = q.student_id '
        'ORDER BY q.date DESC, q.id DESC LIMIT 300');
    if (!mounted) return;
    setState(() {
      _rows = rows;
      _loading = false;
    });
  }

  Future<void> _new() async {
    await Navigator.push(
        context, MaterialPageRoute(builder: (_) => const QuranFormScreen()));
    _load();
  }

  Future<void> _delete(Map<String, Object?> r) async {
    final app = context.appRead;
    final ok = await confirmDialog(context,
        message: app.t('confirm_delete_msg'), confirmText: app.t('delete'));
    if (!ok) return;
    await AppDb.instance.deleteRow('quran_progress', r['id'] as int);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final t = app.t;
    return Scaffold(
      appBar: AppBar(title: Text(t('quran'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _new,
        icon: const Icon(Icons.add),
        label: Text(t('new_lesson')),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _rows.isEmpty
              ? EmptyState(icon: Icons.menu_book, text: t('no_lessons'))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
                  itemCount: _rows.length,
                  itemBuilder: (_, i) {
                    final r = _rows[i];
                    final surah =
                        surahRangeText(app, r['surah'], r['from_ayah'], r['to_ayah']);
                    final status = r['status'] as String?;
                    final sub = [
                      app.date(r['date'] as String?),
                      t('qt_${r['type']}'),
                      if (status != null) t('qs_$status'),
                      if (surah.isNotEmpty) surah,
                    ].join('  •  ');
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 6),
                        title: Text(r['student_name'] as String,
                            style: const TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w600)),
                        subtitle: Text(sub),
                        trailing: IconButton(
                          icon: Icon(Icons.delete, color: Colors.red.shade700),
                          onPressed: () => _delete(r),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}

class QuranFormScreen extends StatefulWidget {
  final int? studentId;
  const QuranFormScreen({super.key, this.studentId});
  @override
  State<QuranFormScreen> createState() => _QuranFormScreenState();
}

class _QuranFormScreenState extends State<QuranFormScreen> {
  final _formKey = GlobalKey<FormState>();
  int? _classId;
  int? _studentId;
  String _date = EthDate.todayIso();
  String _type = 'new';
  String _status = 'completed';
  int? _surah;
  final _from = TextEditingController();
  final _to = TextEditingController();
  final _pages = TextEditingController();
  final _notes = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _from.dispose();
    _to.dispose();
    _pages.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final app = context.appRead;
    setState(() => _saving = true);
    try {
      int? teacherId;
      if (_classId != null) {
        final cr = await AppDb.instance
            .query('classes', where: 'id = ?', args: [_classId]);
        if (cr.isNotEmpty) teacherId = cr.first['teacher_id'] as int?;
      }
      await AppDb.instance.insert('quran_progress', {
        'student_id': _studentId,
        'teacher_id': teacherId,
        'date': _date,
        'type': _type,
        'surah': _surah?.toString(),
        'from_ayah': int.tryParse(_from.text.trim()),
        'to_ayah': int.tryParse(_to.text.trim()),
        'pages': parseNum(_pages.text),
        'status': _status,
        'notes': _notes.text.trim().isEmpty ? null : _notes.text.trim(),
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
    final app = context.app;
    final t = app.t;
    return FormScaffold(
      title: t('new_lesson'),
      formKey: _formKey,
      saving: _saving,
      onSave: _save,
      children: [
        const SizedBox(height: 12),
        StudentPicker(
          initialStudentId: widget.studentId,
          onChanged: (c, s) {
            _classId = c;
            _studentId = s;
          },
        ),
        kGap,
        EthDateField(
          label: t('date'),
          hint: t('hint_date'),
          initialIso: _date,
          isRequired: true,
          requiredMessage: t('required_field'),
          onChanged: (v) {
            if (v != null) _date = v;
          },
        ),
        kGap,
        DropdownButtonFormField<String>(
          value: _type,
          isExpanded: true,
          decoration: InputDecoration(labelText: t('lesson_type')),
          items: [
            for (final k in kQuranTypes)
              DropdownMenuItem(value: k, child: Text(t('qt_$k'))),
          ],
          onChanged: (v) => setState(() => _type = v ?? _type),
        ),
        SectionTitle(t('quran_portion')),
        SurahRangeFields(
          surah: _surah,
          onSurah: (v) => setState(() => _surah = v),
          from: _from,
          to: _to,
        ),
        kGap,
        TextFormField(
          controller: _pages,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: t('pages')),
          validator: (v) {
            if ((v ?? '').trim().isEmpty) return null;
            final n = parseNum(v);
            return (n == null || n < 0) ? t('invalid_number') : null;
          },
        ),
        kGap,
        DropdownButtonFormField<String>(
          value: _status,
          isExpanded: true,
          decoration: InputDecoration(labelText: t('lesson_status')),
          items: [
            for (final k in kQuranStatuses)
              DropdownMenuItem(value: k, child: Text(t('qs_$k'))),
          ],
          onChanged: (v) => setState(() => _status = v ?? _status),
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
