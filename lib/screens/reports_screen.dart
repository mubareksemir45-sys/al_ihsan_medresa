import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../core/app_state.dart';
import '../core/ethiopian_date.dart';
import '../core/theme.dart';
import '../services/pdf_service.dart';
import '../widgets/common.dart';
import '../widgets/eth_date_picker.dart';
import '../widgets/student_picker.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.app.t;
    Widget item(IconData icon, String title, String sub, Widget screen) => Card(
          margin: const EdgeInsets.symmetric(vertical: 6),
          child: ListTile(
            contentPadding: const EdgeInsets.all(14),
            leading: const CircleAvatar(
                radius: 26,
                backgroundColor: Color(0x22C62828),
                child: Icon(Icons.picture_as_pdf, color: Color(0xFFC62828))),
            title: Text(title,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
            subtitle: Text(sub),
            trailing: Icon(icon, color: kPrimary),
            onTap: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => screen)),
          ),
        );
    return Scaffold(
      appBar: AppBar(title: Text(t('reports'))),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          item(Icons.person, t('student_report'), t('student_report_hint'),
              const _ReportPage(kind: _Kind.student)),
          item(Icons.fact_check, t('class_attendance_report'),
              t('class_attendance_hint'), const _ReportPage(kind: _Kind.attendance)),
          item(Icons.list_alt, t('class_roster'), t('class_roster_hint'),
              const _ReportPage(kind: _Kind.roster)),
        ],
      ),
    );
  }
}

enum _Kind { student, attendance, roster }

class _ReportPage extends StatefulWidget {
  final _Kind kind;
  const _ReportPage({required this.kind});
  @override
  State<_ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<_ReportPage> {
  final _formKey = GlobalKey<FormState>();
  int? _classId;
  int? _studentId;
  String _from = _monthStart();
  String _to = EthDate.todayIso();
  bool _busy = false;

  /// First day of the current Ethiopian month (stored as Gregorian ISO).
  static String _monthStart() {
    final e = EthDate.today();
    return EthDate(e.year, e.month, 1).toIso();
  }

  Future<void> _make() async {
    if (!_formKey.currentState!.validate()) return;
    final app = context.appRead;
    if (widget.kind != _Kind.student && _classId == null) {
      snack(context, app.t('no_classes'), error: true);
      return;
    }
    if (widget.kind == _Kind.attendance && _from.compareTo(_to) > 0) {
      snack(context, app.t('date_order'), error: true);
      return;
    }
    setState(() => _busy = true);
    try {
      String path;
      switch (widget.kind) {
        case _Kind.student:
          path = await PdfService.studentCard(app, _studentId!);
          break;
        case _Kind.attendance:
          path = await PdfService.classAttendance(app, _classId!, _from, _to);
          break;
        case _Kind.roster:
          path = await PdfService.classRoster(app, _classId!);
          break;
      }
      if (!mounted) return;
      await Share.shareXFiles([XFile(path, mimeType: 'application/pdf')]);
    } catch (e) {
      if (!mounted) return;
      snack(context, '${app.t('error_generic')}\n$e', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.app.t;
    final title = switch (widget.kind) {
      _Kind.student => t('student_report'),
      _Kind.attendance => t('class_attendance_report'),
      _Kind.roster => t('class_roster'),
    };
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            StudentPicker(
              classOnly: widget.kind != _Kind.student,
              allowAllClasses: widget.kind == _Kind.student,
              onChanged: (c, s) {
                _classId = c;
                _studentId = s;
              },
            ),
            if (widget.kind == _Kind.attendance) ...[
              kGap,
              EthDateField(
                label: t('from_date'),
                hint: t('hint_date'),
                initialIso: _from,
                isRequired: true,
                requiredMessage: t('required_field'),
                onChanged: (v) {
                  if (v != null) _from = v;
                },
              ),
              kGap,
              EthDateField(
                label: t('to_date'),
                hint: t('hint_date'),
                initialIso: _to,
                isRequired: true,
                requiredMessage: t('required_field'),
                onChanged: (v) {
                  if (v != null) _to = v;
                },
              ),
            ],
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _busy ? null : _make,
              icon: _busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.picture_as_pdf),
              label: Text(t('make_pdf')),
            ),
            const SizedBox(height: 12),
            Text(t('pdf_share_hint'),
                style: TextStyle(color: Colors.grey.shade700, height: 1.5)),
          ],
        ),
      ),
    );
  }
}
