import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/theme.dart';
import '../db/database.dart';
import '../widgets/common.dart';
import '../widgets/eth_date_picker.dart';

class TeachersScreen extends StatefulWidget {
  const TeachersScreen({super.key});
  @override
  State<TeachersScreen> createState() => _TeachersScreenState();
}

class _TeachersScreenState extends State<TeachersScreen> {
  List<Map<String, Object?>> _rows = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await AppDb.instance.raw(
        'SELECT t.*, (SELECT COUNT(*) FROM classes c WHERE c.teacher_id = t.id AND c.active = 1) AS class_count '
        'FROM teachers t WHERE t.active = 1 ORDER BY t.full_name COLLATE NOCASE');
    if (!mounted) return;
    setState(() {
      _rows = rows;
      _loading = false;
    });
  }

  Future<void> _open([Map<String, Object?>? teacher]) async {
    await Navigator.push(context,
        MaterialPageRoute(builder: (_) => TeacherFormScreen(teacher: teacher)));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final t = app.t;
    return Scaffold(
      appBar: AppBar(title: Text(t('teachers'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(),
        icon: const Icon(Icons.person_add),
        label: Text(t('new_teacher')),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _rows.isEmpty
              ? EmptyState(icon: Icons.school, text: t('no_teachers'))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
                  itemCount: _rows.length,
                  itemBuilder: (_, i) {
                    final r = _rows[i];
                    final name = r['full_name'] as String;
                    final phone = r['phone'] as String?;
                    final cc = r['class_count'] as int? ?? 0;
                    final sub = [
                      if (phone != null && phone.isNotEmpty) phone,
                      '${t('classes')}: ${app.n(cc)}',
                    ].join('  •  ');
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 6),
                        leading: CircleAvatar(
                          radius: 24,
                          backgroundColor: kPrimary.withOpacity(0.12),
                          child: const Icon(Icons.school, color: kPrimary),
                        ),
                        title: Text(name,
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

class TeacherFormScreen extends StatefulWidget {
  final Map<String, Object?>? teacher;
  const TeacherFormScreen({super.key, this.teacher});
  @override
  State<TeacherFormScreen> createState() => _TeacherFormScreenState();
}

class _TeacherFormScreenState extends State<TeacherFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _qual;
  late final TextEditingController _address;
  late final TextEditingController _notes;
  String? _hire;
  bool _saving = false;

  bool get _isEdit => widget.teacher != null;
  String _s(String k) => (widget.teacher?[k] as String?) ?? '';

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: _s('full_name'));
    _phone = TextEditingController(text: _s('phone'));
    _qual = TextEditingController(text: _s('qualification'));
    _address = TextEditingController(text: _s('address'));
    _notes = TextEditingController(text: _s('notes'));
    _hire = widget.teacher?['hire_date'] as String?;
  }

  @override
  void dispose() {
    for (final c in [_name, _phone, _qual, _address, _notes]) {
      c.dispose();
    }
    super.dispose();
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
      'full_name': _name.text.trim(),
      'phone': orNull(_phone),
      'qualification': orNull(_qual),
      'address': orNull(_address),
      'hire_date': _hire,
      'notes': orNull(_notes),
    };
    try {
      final db = AppDb.instance;
      if (_isEdit) {
        await db.update('teachers', values, widget.teacher!['id'] as int);
      } else {
        await db.insert('teachers', values);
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
        message: app.t('confirm_delete_teacher'), confirmText: app.t('delete'));
    if (!ok) return;
    await AppDb.instance.deleteRow('teachers', widget.teacher!['id'] as int);
    if (!mounted) return;
    snack(context, app.t('deleted_ok'));
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final t = app.t;
    return FormScaffold(
      title: _isEdit ? t('edit_teacher') : t('new_teacher'),
      formKey: _formKey,
      saving: _saving,
      onSave: _save,
      actions: _isEdit
          ? [IconButton(tooltip: t('delete'), icon: const Icon(Icons.delete), onPressed: _delete)]
          : null,
      children: [
        SectionTitle(t('section_basic')),
        TextFormField(
          controller: _name,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            labelText: '${t('full_name')} *',
            hintText: t('hint_full_name'),
            prefixIcon: const Icon(Icons.person),
          ),
          validator: (v) =>
              (v == null || v.trim().isEmpty) ? t('required_field') : null,
        ),
        kGap,
        TextFormField(
          controller: _phone,
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(
            labelText: t('phone'),
            hintText: t('hint_phone'),
            prefixIcon: const Icon(Icons.phone),
          ),
          validator: (v) => phoneValidator(v, app),
        ),
        kGap,
        TextFormField(
          controller: _qual,
          decoration: InputDecoration(
            labelText: t('qualification'),
            prefixIcon: const Icon(Icons.workspace_premium),
          ),
        ),
        kGap,
        EthDateField(
          label: t('hire_date'),
          hint: t('hint_date'),
          initialIso: _hire,
          onChanged: (v) => _hire = v,
        ),
        kGap,
        TextFormField(
          controller: _address,
          decoration: InputDecoration(
            labelText: t('address'),
            prefixIcon: const Icon(Icons.home),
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
