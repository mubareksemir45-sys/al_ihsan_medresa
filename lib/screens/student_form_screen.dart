import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/ethiopian_date.dart';
import '../db/database.dart';
import '../widgets/common.dart';
import '../widgets/eth_date_picker.dart';

class StudentFormScreen extends StatefulWidget {
  final Map<String, Object?>? student; // null = new student
  const StudentFormScreen({super.key, this.student});
  @override
  State<StudentFormScreen> createState() => _StudentFormScreenState();
}

class _StudentFormScreenState extends State<StudentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _gName;
  late final TextEditingController _gPhone;
  late final TextEditingController _address;
  late final TextEditingController _notes;
  String _gender = 'M';
  String? _birth;
  String? _regDate;
  int? _classId;
  List<Map<String, Object?>> _classes = [];
  bool _saving = false;

  bool get _isEdit => widget.student != null;

  String _s(String key) => (widget.student?[key] as String?) ?? '';

  @override
  void initState() {
    super.initState();
    final s = widget.student;
    _name = TextEditingController(text: _s('full_name'));
    _phone = TextEditingController(text: _s('phone'));
    _gName = TextEditingController(text: _s('guardian_name'));
    _gPhone = TextEditingController(text: _s('guardian_phone'));
    _address = TextEditingController(text: _s('address'));
    _notes = TextEditingController(text: _s('notes'));
    _gender = (s?['gender'] as String?) ?? 'M';
    _birth = s?['birth_date'] as String?;
    _regDate = (s?['registration_date'] as String?) ?? EthDate.todayIso();
    _classId = s?['class_id'] as int?;
    _loadClasses();
  }

  @override
  void dispose() {
    for (final c in [_name, _phone, _gName, _gPhone, _address, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadClasses() async {
    final rows = await AppDb.instance
        .query('classes', where: 'active = 1', orderBy: 'name COLLATE NOCASE');
    if (!mounted) return;
    setState(() => _classes = rows);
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
      'gender': _gender,
      'birth_date': _birth,
      'phone': orNull(_phone),
      'guardian_name': orNull(_gName),
      'guardian_phone': orNull(_gPhone),
      'address': orNull(_address),
      'class_id': _classId,
      'registration_date': _regDate,
      'notes': orNull(_notes),
    };
    try {
      final db = AppDb.instance;
      if (_isEdit) {
        await db.update('students', values, widget.student!['id'] as int);
      } else {
        final id = await db.insert('students', values);
        final no = '${EthDate.today().year}-${id.toString().padLeft(4, '0')}';
        await db.update('students', {'student_no': no}, id);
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

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final t = app.t;
    return FormScaffold(
      title: _isEdit ? t('edit_student') : t('new_student'),
      formKey: _formKey,
      saving: _saving,
      onSave: _save,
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
        Text(t('gender'), style: const TextStyle(fontSize: 15)),
        const SizedBox(height: 6),
        SegmentedButton<String>(
          segments: [
            ButtonSegment(
                value: 'M', label: Text(t('male')), icon: const Icon(Icons.male)),
            ButtonSegment(
                value: 'F',
                label: Text(t('female')),
                icon: const Icon(Icons.female)),
          ],
          selected: {_gender},
          onSelectionChanged: (s) => setState(() => _gender = s.first),
        ),
        kGap,
        EthDateField(
          label: t('birth_date'),
          hint: t('hint_date'),
          initialIso: _birth,
          onChanged: (v) => _birth = v,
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
        SectionTitle(t('section_guardian')),
        TextFormField(
          controller: _gName,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            labelText: t('guardian_name'),
            prefixIcon: const Icon(Icons.family_restroom),
          ),
        ),
        kGap,
        TextFormField(
          controller: _gPhone,
          keyboardType: TextInputType.phone,
          decoration: InputDecoration(
            labelText: t('guardian_phone'),
            hintText: t('hint_phone'),
            prefixIcon: const Icon(Icons.phone_in_talk),
          ),
          validator: (v) => phoneValidator(v, app),
        ),
        SectionTitle(t('section_class')),
        DropdownButtonFormField<int?>(
          value: _classes.any((c) => c['id'] == _classId) ? _classId : null,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: t('class_label'),
            prefixIcon: const Icon(Icons.class_),
          ),
          items: [
            DropdownMenuItem<int?>(value: null, child: Text(t('no_class'))),
            for (final c in _classes)
              DropdownMenuItem<int?>(
                  value: c['id'] as int, child: Text(c['name'] as String)),
          ],
          onChanged: (v) => setState(() => _classId = v),
        ),
        kGap,
        EthDateField(
          label: t('registration_date'),
          hint: t('hint_date'),
          initialIso: _regDate,
          isRequired: true,
          requiredMessage: t('required_field'),
          onChanged: (v) => _regDate = v,
        ),
        SectionTitle(t('section_more')),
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
