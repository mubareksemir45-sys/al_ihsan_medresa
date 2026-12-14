import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/ethiopian_date.dart';
import '../core/quran_data.dart';
import '../core/theme.dart';
import '../db/database.dart';
import '../services/stats.dart';
import '../widgets/common.dart';
import '../widgets/eth_date_picker.dart';
import '../widgets/student_picker.dart';
import '../widgets/surah_range.dart';
import 'criteria_screen.dart';

/// List of Nazra or Tajweed assessments. kind = 'nazra' | 'tajweed'.
class AssessmentScreen extends StatefulWidget {
  final String kind;
  const AssessmentScreen({super.key, required this.kind});
  @override
  State<AssessmentScreen> createState() => _AssessmentScreenState();
}

class _AssessmentScreenState extends State<AssessmentScreen> {
  List<Map<String, Object?>> _rows = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await AppDb.instance.raw(
        'SELECT a.*, s.full_name AS student_name, c.name AS class_name '
        'FROM assessments a JOIN students s ON s.id = a.student_id '
        'LEFT JOIN classes c ON c.id = a.class_id WHERE a.kind = ? '
        'ORDER BY a.assessment_date DESC, a.id DESC LIMIT 300',
        [widget.kind]);
    if (!mounted) return;
    setState(() {
      _rows = rows;
      _loading = false;
    });
  }

  Future<void> _new() async {
    await Navigator.push(context,
        MaterialPageRoute(builder: (_) => AssessmentFormScreen(kind: widget.kind)));
    _load();
  }

  Future<void> _criteria() async {
    await Navigator.push(context,
        MaterialPageRoute(builder: (_) => CriteriaScreen(kind: widget.kind)));
  }

  Future<void> _details(Map<String, Object?> a) async {
    final app = context.appRead;
    final scores = await AppDb.instance.query('assessment_scores',
        where: 'assessment_id = ?', args: [a['id']], orderBy: 'id');
    if (!mounted) return;
    final total = (a['total_score'] as num?)?.toDouble() ?? 0;
    final max = (a['max_total'] as num?)?.toDouble() ?? 0;
    final deleted = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(a['student_name'] as String),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(app.date(a['assessment_date'] as String?)),
              if (surahRangeText(app, a['surah'], a['from_ayah'], a['to_ayah']).isNotEmpty)
                Text(surahRangeText(app, a['surah'], a['from_ayah'], a['to_ayah'])),
              const Divider(),
              for (final s in scores)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Expanded(child: Text(s['criterion_name'] as String)),
                      Text(
                          '${(s['score'] as num).toStringAsFixed(0)} / ${(s['max_score'] as num).toStringAsFixed(0)}',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              const Divider(),
              Text(
                  '${app.t('total')}: ${total.toStringAsFixed(1)} / ${max.toStringAsFixed(0)}'
                  '${max > 0 ? '  (${app.n(pct(total * 100 / max))}%)' : ''}',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              if ((a['notes'] as String?)?.isNotEmpty == true) ...[
                const SizedBox(height: 8),
                Text(a['notes'] as String),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(app.t('back')),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Colors.red.shade700),
            onPressed: () async {
              final ok = await confirmDialog(ctx,
                  message: app.t('confirm_delete_msg'),
                  confirmText: app.t('delete'));
              if (ok && ctx.mounted) Navigator.pop(ctx, true);
            },
            child: Text(app.t('delete')),
          ),
        ],
      ),
    );
    if (deleted == true) {
      await AppDb.instance.deleteRow('assessments', a['id'] as int);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final t = app.t;
    final title = widget.kind == 'nazra' ? t('nazra') : t('tajweed');
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            tooltip: t('criteria_title'),
            icon: const Icon(Icons.tune),
            onPressed: _criteria,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _new,
        icon: const Icon(Icons.add),
        label: Text(t('new_assessment')),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _rows.isEmpty
              ? EmptyState(icon: Icons.assignment_turned_in, text: t('no_assessments'))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
                  itemCount: _rows.length,
                  itemBuilder: (_, i) {
                    final a = _rows[i];
                    final total = (a['total_score'] as num?)?.toDouble() ?? 0;
                    final max = (a['max_total'] as num?)?.toDouble() ?? 0;
                    final p = max > 0 ? pct(total * 100 / max) : 0;
                    final surah = surahRangeText(
                        app, a['surah'], a['from_ayah'], a['to_ayah']);
                    final sub = [
                      app.date(a['assessment_date'] as String?),
                      if (a['class_name'] != null) a['class_name'] as String,
                      if (surah.isNotEmpty) surah,
                    ].join('\n');
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 6),
                        title: Text(a['student_name'] as String,
                            style: const TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w600)),
                        subtitle: Text(sub),
                        isThreeLine: surah.isNotEmpty,
                        trailing: CircleAvatar(
                          radius: 26,
                          backgroundColor: (p >= 50 ? kPrimary : Colors.red.shade700)
                              .withOpacity(0.14),
                          child: Text('${app.n(p)}%',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: p >= 50 ? kPrimary : Colors.red.shade700)),
                        ),
                        onTap: () => _details(a),
                      ),
                    );
                  },
                ),
    );
  }
}

class AssessmentFormScreen extends StatefulWidget {
  final String kind;
  const AssessmentFormScreen({super.key, required this.kind});
  @override
  State<AssessmentFormScreen> createState() => _AssessmentFormScreenState();
}

class _AssessmentFormScreenState extends State<AssessmentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  int? _classId;
  int? _studentId;
  int? _critClassId;
  String _date = EthDate.todayIso();
  int? _surah;
  final _from = TextEditingController();
  final _to = TextEditingController();
  final _notes = TextEditingController();
  List<Map<String, Object?>> _criteria = [];
  final Map<int, TextEditingController> _scores = {};
  bool _saving = false;

  @override
  void dispose() {
    _from.dispose();
    _to.dispose();
    _notes.dispose();
    for (final c in _scores.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadCriteria() async {
    int? cid = _classId;
    if (cid == null && _studentId != null) {
      final r = await AppDb.instance
          .query('students', where: 'id = ?', args: [_studentId]);
      if (r.isNotEmpty) cid = r.first['class_id'] as int?;
    }
    List<Map<String, Object?>> rows = [];
    if (cid != null) {
      rows = await AppDb.instance.query('criteria',
          where: 'class_id = ? AND kind = ? AND active = 1',
          args: [cid, widget.kind],
          orderBy: 'sort_order, id');
    }
    if (!mounted) return;
    setState(() {
      _critClassId = cid;
      _criteria = rows;
      for (final c in _scores.values) {
        c.dispose();
      }
      _scores.clear();
      for (final r in rows) {
        _scores[r['id'] as int] = TextEditingController();
      }
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final app = context.appRead;
    if (_criteria.isEmpty) {
      snack(context, app.t('no_criteria'), error: true);
      return;
    }
    setState(() => _saving = true);
    try {
      var total = 0.0;
      var maxTotal = 0.0;
      for (final c in _criteria) {
        total += parseNum(_scores[c['id'] as int]!.text) ?? 0;
        maxTotal += (c['max_score'] as num).toDouble();
      }
      int? teacherId;
      if (_critClassId != null) {
        final cr = await AppDb.instance
            .query('classes', where: 'id = ?', args: [_critClassId]);
        if (cr.isNotEmpty) teacherId = cr.first['teacher_id'] as int?;
      }
      final d = await AppDb.instance.db;
      await d.transaction((txn) async {
        final id = await txn.insert('assessments', {
          'student_id': _studentId,
          'class_id': _critClassId,
          'teacher_id': teacherId,
          'kind': widget.kind,
          'assessment_date': _date,
          'surah': _surah?.toString(),
          'from_ayah': int.tryParse(_from.text.trim()),
          'to_ayah': int.tryParse(_to.text.trim()),
          'total_score': total,
          'max_total': maxTotal,
          'notes': _notes.text.trim().isEmpty ? null : _notes.text.trim(),
        });
        for (final c in _criteria) {
          await txn.insert('assessment_scores', {
            'assessment_id': id,
            'criterion_id': c['id'],
            'criterion_name': c['name'],
            'score': parseNum(_scores[c['id'] as int]!.text) ?? 0,
            'max_score': c['max_score'],
          });
        }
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
    final title = widget.kind == 'nazra' ? t('nazra') : t('tajweed');
    return FormScaffold(
      title: title,
      formKey: _formKey,
      saving: _saving,
      onSave: _save,
      children: [
        const SizedBox(height: 12),
        StudentPicker(
          onChanged: (c, s) {
            _classId = c;
            _studentId = s;
            _loadCriteria();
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
        SectionTitle(t('quran_portion')),
        SurahRangeFields(
          surah: _surah,
          onSurah: (v) => setState(() => _surah = v),
          from: _from,
          to: _to,
        ),
        SectionTitle(t('scores')),
        if (_studentId == null)
          Text(t('choose_student_first'))
        else if (_criteria.isEmpty)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t('no_criteria'), style: const TextStyle(height: 1.5)),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () async {
                  await Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => CriteriaScreen(
                              kind: widget.kind, classId: _critClassId)));
                  _loadCriteria();
                },
                icon: const Icon(Icons.tune),
                label: Text(t('criteria_title')),
              ),
            ],
          )
        else
          for (final c in _criteria) ...[
            TextFormField(
              controller: _scores[c['id'] as int],
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText:
                    '${c['name']}  (0 – ${(c['max_score'] as num).toStringAsFixed(0)})',
              ),
              validator: (v) {
                final n = parseNum(v);
                if (n == null) return t('invalid_number');
                if (n < 0 || n > (c['max_score'] as num)) {
                  return '0 – ${(c['max_score'] as num).toStringAsFixed(0)}';
                }
                return null;
              },
            ),
            kGap,
          ],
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
