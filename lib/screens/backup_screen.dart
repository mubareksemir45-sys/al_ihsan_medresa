import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../core/app_state.dart';
import '../core/ethiopian_date.dart';
import '../db/database.dart';
import '../widgets/common.dart';

class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});
  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  String? _last;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _loadLast();
  }

  Future<void> _loadLast() async {
    final v = await AppDb.instance.getSetting('last_backup');
    if (!mounted) return;
    setState(() => _last = v);
  }

  String _stamp() {
    final n = DateTime.now();
    String two(int x) => x.toString().padLeft(2, '0');
    final e = EthDate.fromGregorian(n);
    return '${e.year}-${two(e.month)}-${two(e.day)}_${two(n.hour)}${two(n.minute)}';
  }

  Future<void> _create() async {
    final app = context.appRead;
    setState(() => _busy = true);
    try {
      final dir = await getApplicationDocumentsDirectory();
      final path = p.join(dir.path, 'backups', 'AlIhsan_backup_${_stamp()}.db');
      await AppDb.instance.backupTo(path);
      await AppDb.instance.setSetting('last_backup', DateTime.now().toIso8601String());
      await _loadLast();
      if (!mounted) return;
      snack(context, app.t('backup_done'));
      await Share.shareXFiles([XFile(path)], text: app.t('backup_share_text'));
    } catch (e) {
      if (!mounted) return;
      snack(context, app.t('error_generic'), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restore() async {
    final app = context.appRead;
    final res = await FilePicker.platform.pickFiles(type: FileType.any);
    if (res == null || res.files.isEmpty || res.files.first.path == null) return;
    if (!mounted) return;
    final ok = await confirmDialog(context,
        title: app.t('restore_backup'),
        message: app.t('restore_warning'),
        confirmText: app.t('yes'));
    if (!ok) return;
    setState(() => _busy = true);
    try {
      final done = await AppDb.instance.restoreFrom(res.files.first.path!);
      if (!mounted) return;
      if (done) {
        await app.reload();
        if (!mounted) return;
        snack(context, app.t('restore_done'));
        Navigator.of(context).popUntil((r) => r.isFirst);
      } else {
        snack(context, app.t('restore_fail'), error: true);
      }
    } catch (e) {
      if (!mounted) return;
      snack(context, app.t('error_generic'), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final t = app.t;
    String lastText = t('never');
    final l = _last == null ? null : DateTime.tryParse(_last!);
    if (l != null) {
      lastText = app.date(EthDate.isoOf(l));
    }
    return Scaffold(
      appBar: AppBar(title: Text(t('backup_title'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.history),
              title: Text(t('last_backup')),
              subtitle: Text(lastText, style: const TextStyle(fontSize: 17)),
            ),
          ),
          const SizedBox(height: 16),
          Text(t('create_backup_hint'), style: const TextStyle(height: 1.5)),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: _busy ? null : _create,
            icon: const Icon(Icons.backup),
            label: Text(t('create_backup')),
          ),
          const SizedBox(height: 28),
          Text(t('restore_backup_hint'), style: const TextStyle(height: 1.5)),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _busy ? null : _restore,
            icon: const Icon(Icons.restore),
            label: Text(t('restore_backup')),
          ),
          const SizedBox(height: 24),
          Card(
            color: Colors.amber.shade50,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  const Icon(Icons.lightbulb, color: Colors.amber),
                  const SizedBox(width: 10),
                  Expanded(child: Text(t('backup_tip'))),
                ],
              ),
            ),
          ),
          if (_busy)
            const Padding(
              padding: EdgeInsets.only(top: 20),
              child: Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}
