import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/theme.dart';
import '../db/database.dart';
import '../widgets/common.dart';
import 'student_detail_screen.dart';
import 'student_form_screen.dart';

class StudentsScreen extends StatefulWidget {
  final bool autofocusSearch;
  const StudentsScreen({super.key, this.autofocusSearch = false});
  @override
  State<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends State<StudentsScreen> {
  final _search = TextEditingController();
  int? _classId;
  List<Map<String, Object?>> _rows = [];
  List<Map<String, Object?>> _classes = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    _classes = await AppDb.instance
        .query('classes', where: 'active = 1', orderBy: 'name COLLATE NOCASE');
    await _load();
  }

  Future<void> _load() async {
    final q = '%${_search.text.trim()}%';
    final args = <Object?>[q, q, q, q];
    var sql = 'SELECT s.*, c.name AS class_name FROM students s '
        'LEFT JOIN classes c ON c.id = s.class_id '
        'WHERE s.active = 1 AND (s.full_name LIKE ? OR s.student_no LIKE ? '
        'OR s.phone LIKE ? OR s.guardian_phone LIKE ?)';
    if (_classId != null) {
      sql += ' AND s.class_id = ?';
      args.add(_classId);
    }
    sql += ' ORDER BY s.full_name COLLATE NOCASE';
    final rows = await AppDb.instance.raw(sql, args);
    if (!mounted) return;
    setState(() {
      _rows = rows;
      _loading = false;
    });
  }

  Future<void> _openForm([Map<String, Object?>? student]) async {
    await Navigator.push(context,
        MaterialPageRoute(builder: (_) => StudentFormScreen(student: student)));
    _load();
  }

  Future<void> _openDetail(int id) async {
    await Navigator.push(context,
        MaterialPageRoute(builder: (_) => StudentDetailScreen(studentId: id)));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final t = app.t;
    final filtering = _search.text.trim().isNotEmpty || _classId != null;

    return Scaffold(
      appBar: AppBar(title: Text(widget.autofocusSearch ? t('search_student') : t('students'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.person_add),
        label: Text(t('register_student')),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
            child: TextField(
              controller: _search,
              autofocus: widget.autofocusSearch,
              onChanged: (_) => _load(),
              decoration: InputDecoration(
                hintText: t('search_hint'),
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _search.clear();
                          _load();
                        },
                      ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
            child: DropdownButtonFormField<int?>(
              value: _classId,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: t('class_label'),
                prefixIcon: const Icon(Icons.class_),
              ),
              items: [
                DropdownMenuItem<int?>(value: null, child: Text(t('all_classes'))),
                for (final c in _classes)
                  DropdownMenuItem<int?>(
                      value: c['id'] as int, child: Text(c['name'] as String)),
              ],
              onChanged: (v) {
                setState(() => _classId = v);
                _load();
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text('${app.n(_rows.length)} ${t('students_count')}',
                  style: TextStyle(color: Colors.grey.shade700, fontSize: 15)),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _rows.isEmpty
                    ? EmptyState(
                        icon: filtering ? Icons.search_off : Icons.groups,
                        text: filtering ? t('no_results') : t('no_students'))
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 90),
                        itemCount: _rows.length,
                        itemBuilder: (_, i) => _tile(app, _rows[i]),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _tile(AppState app, Map<String, Object?> s) {
    final name = s['full_name'] as String;
    final cls = s['class_name'] as String?;
    final phone = (s['guardian_phone'] as String?)?.isNotEmpty == true
        ? s['guardian_phone'] as String
        : (s['phone'] as String?);
    final sub = [
      if (cls != null) cls,
      if (phone != null && phone.isNotEmpty) phone,
    ].join('  •  ');
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: CircleAvatar(
          radius: 24,
          backgroundColor: kPrimary.withOpacity(0.12),
          child: Text(name.characters.first,
              style: const TextStyle(
                  fontSize: 20, fontWeight: FontWeight.bold, color: kPrimary)),
        ),
        title: Text(name,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
        subtitle: sub.isEmpty ? null : Text(sub),
        trailing: IconButton(
          tooltip: app.t('edit'),
          icon: const Icon(Icons.edit, color: kPrimary),
          onPressed: () => _openForm(s),
        ),
        onTap: () => _openDetail(s['id'] as int),
      ),
    );
  }
}
