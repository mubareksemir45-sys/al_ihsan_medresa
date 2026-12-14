import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../db/database.dart';
import '../services/stats.dart';
import '../widgets/common.dart';
import '../widgets/student_picker.dart';

/// Per-class assessment criteria for one kind ('nazra' or 'tajweed').
class CriteriaScreen extends StatefulWidget {
  final String kind;
  final int? classId;
  const CriteriaScreen({super.key, required this.kind, this.classId});
  @override
  State<CriteriaScreen> createState() => _CriteriaScreenState();
}

class _CriteriaScreenState extends State<CriteriaScreen> {
  int? _classId;
  List<Map<String, Object?>> _rows = [];

  static const _defaults = {
    'nazra': [
      'ትክክለኛ ንባብ',
      'ቅልጥፍና',
      'የፊደል አወጣጥ (መኻሪጅ)',
      'መቆምና መጀመር (ዋቅፍ)',
    ],
    'tajweed': [
      'ኢዝሃር',
      'ኢድጋም',
      'ኢቅላብ እና ኢክፋእ',
      'መድ (ማስረዘም)',
      'ጐንና (ጉንና)',
      'ተፍኺም እና ተርቂቅ',
    ],
  };

  @override
  void initState() {
    super.initState();
    _classId = widget.classId;
  }

  Future<void> _load() async {
    if (_classId == null) {
      setState(() => _rows = []);
      return;
    }
    final rows = await AppDb.instance.query('criteria',
        where: 'class_id = ? AND kind = ? AND active = 1',
        args: [_classId, widget.kind],
        orderBy: 'sort_order, id');
    if (!mounted) return;
    setState(() => _rows = rows);
  }

  Future<void> _addDefaults() async {
    final list = _defaults[widget.kind] ?? const <String>[];
    var order = _rows.length;
    for (final name in list) {
      await AppDb.instance.insert('criteria', {
        'class_id': _classId,
        'kind': widget.kind,
        'name': name,
        'max_score': 10,
        'sort_order': order++,
      });
    }
    _load();
  }

  Future<void> _edit([Map<String, Object?>? row]) async {
    final result = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (_) => _CriterionDialog(row: row),
    );
    if (result == null || _classId == null) return;
    if (row == null) {
      await AppDb.instance.insert('criteria', {
        ...result,
        'class_id': _classId,
        'kind': widget.kind,
        'sort_order': _rows.length,
      });
    } else {
      await AppDb.instance.update('criteria', result, row['id'] as int);
    }
    _load();
  }

  Future<void> _delete(Map<String, Object?> row) async {
    final app = context.appRead;
    final ok = await confirmDialog(context,
        message: app.t('confirm_delete_criterion'), confirmText: app.t('delete'));
    if (!ok) return;
    await AppDb.instance.deleteRow('criteria', row['id'] as int);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final t = app.t;
    return Scaffold(
      appBar: AppBar(title: Text(t('criteria_title'))),
      floatingActionButton: _classId == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _edit(),
              icon: const Icon(Icons.add),
              label: Text(t('add_criterion')),
            ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: StudentPicker(
              classOnly: true,
              allowAllClasses: false,
              initialClassId: widget.classId,
              onChanged: (c, _) {
                _classId = c;
                _load();
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(t('criteria_hint'),
                style: TextStyle(color: Colors.grey.shade700, height: 1.5)),
          ),
          Expanded(
            child: _classId == null
                ? EmptyState(icon: Icons.class_, text: t('no_classes'))
                : _rows.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(t('no_criteria'),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontSize: 17, height: 1.5)),
                              const SizedBox(height: 14),
                              FilledButton.icon(
                                onPressed: _addDefaults,
                                icon: const Icon(Icons.auto_fix_high),
                                label: Text(t('add_default_criteria')),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 90),
                        itemCount: _rows.length,
                        itemBuilder: (_, i) {
                          final r = _rows[i];
                          return Card(
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            child: ListTile(
                              title: Text(r['name'] as String,
                                  style: const TextStyle(
                                      fontSize: 17, fontWeight: FontWeight.w600)),
                              subtitle: Text(
                                  '${t('max_score')}: ${(r['max_score'] as num).toStringAsFixed(0)}'),
                              onTap: () => _edit(r),
                              trailing: IconButton(
                                icon: Icon(Icons.delete, color: Colors.red.shade700),
                                onPressed: () => _delete(r),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

class _CriterionDialog extends StatefulWidget {
  final Map<String, Object?>? row;
  const _CriterionDialog({this.row});
  @override
  State<_CriterionDialog> createState() => _CriterionDialogState();
}

class _CriterionDialogState extends State<_CriterionDialog> {
  late final TextEditingController _name;
  late final TextEditingController _max;
  final _key = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: (widget.row?['name'] as String?) ?? '');
    final m = (widget.row?['max_score'] as num?) ?? 10;
    _max = TextEditingController(text: m.toStringAsFixed(0));
  }

  @override
  void dispose() {
    _name.dispose();
    _max.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final t = app.t;
    return AlertDialog(
      title: Text(widget.row == null ? t('add_criterion') : t('edit')),
      content: Form(
        key: _key,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _name,
              decoration: InputDecoration(labelText: '${t('criterion_name')} *'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? t('required_field') : null,
            ),
            kGap,
            TextFormField(
              controller: _max,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: '${t('max_score')} *'),
              validator: (v) {
                final n = parseNum(v);
                return (n == null || n <= 0) ? t('invalid_number') : null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(t('cancel'))),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
          onPressed: () {
            if (!_key.currentState!.validate()) return;
            Navigator.pop(context, <String, Object?>{
              'name': _name.text.trim(),
              'max_score': parseNum(_max.text),
            });
          },
          child: Text(t('save')),
        ),
      ],
    );
  }
}
