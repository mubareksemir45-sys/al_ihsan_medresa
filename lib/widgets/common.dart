import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../core/theme.dart';

void snack(BuildContext context, String msg, {bool error = false}) {
  final m = ScaffoldMessenger.of(context);
  m.hideCurrentSnackBar();
  m.showSnackBar(SnackBar(
    content: Text(msg, style: const TextStyle(fontSize: 16, height: 1.4)),
    backgroundColor: error ? Colors.red.shade700 : Colors.green.shade800,
    behavior: SnackBarBehavior.floating,
    duration: Duration(seconds: error ? 4 : 2),
  ));
}

Future<bool> confirmDialog(
  BuildContext context, {
  required String message,
  String? title,
  String? confirmText,
  bool danger = true,
}) async {
  final app = context.read<AppState>();
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title ?? app.t('confirm_delete_title')),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(app.t('cancel')),
        ),
        FilledButton(
          style: danger
              ? FilledButton.styleFrom(backgroundColor: Colors.red.shade700)
              : null,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmText ?? app.t('yes')),
        ),
      ],
    ),
  );
  return r == true;
}

class SectionTitle extends StatelessWidget {
  final String text;
  const SectionTitle(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 18, 2, 8),
        child: Text(text,
            style: const TextStyle(
                fontSize: 18, fontWeight: FontWeight.bold, color: kPrimary)),
      );
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String text;
  const EmptyState({super.key, required this.icon, required this.text});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 72, color: Colors.grey.shade400),
              const SizedBox(height: 14),
              Text(text,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 17, height: 1.5, color: Colors.grey.shade700)),
            ],
          ),
        ),
      );
}

class InfoRow extends StatelessWidget {
  final String label;
  final String? value;
  const InfoRow(this.label, this.value, {super.key});
  @override
  Widget build(BuildContext context) {
    final v = (value == null || value!.trim().isEmpty) ? '—' : value!;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(label,
                style: TextStyle(
                    fontSize: 15, height: 1.4, color: Colors.grey.shade700)),
          ),
          Expanded(
            flex: 6,
            child: Text(v,
                style: const TextStyle(
                    fontSize: 17, height: 1.4, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

/// Wraps a form body with comfortable padding and a large bottom Save button.
class FormScaffold extends StatelessWidget {
  final String title;
  final GlobalKey<FormState> formKey;
  final List<Widget> children;
  final VoidCallback? onSave;
  final bool saving;
  final List<Widget>? actions;
  const FormScaffold({
    super.key,
    required this.title,
    required this.formKey,
    required this.children,
    required this.onSave,
    this.saving = false,
    this.actions,
  });

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    return Scaffold(
      appBar: AppBar(title: Text(title), actions: actions),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            ...children,
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: saving ? null : onSave,
              icon: saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.check_circle),
              label: Text(app.t('save')),
            ),
          ],
        ),
      ),
    );
  }
}

/// Spacing helper between form fields.
const SizedBox kGap = SizedBox(height: 14);

/// Validator for phone numbers (optional field).
String? phoneValidator(String? v, AppState app) {
  final s = (v ?? '').trim();
  if (s.isEmpty) return null;
  if (!RegExp(r'^\+?[0-9 ]{9,15}$').hasMatch(s)) return app.t('invalid_phone');
  return null;
}
