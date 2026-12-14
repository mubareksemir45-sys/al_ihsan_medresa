import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/ethiopian_date.dart';
import '../core/theme.dart';
import '../db/database.dart';
import 'backup_screen.dart';
import 'classes_screen.dart';
import 'assessment_screen.dart';
import 'attendance_screen.dart';
import 'homework_screen.dart';
import 'progress_screen.dart';
import 'quran_screen.dart';
import 'reports_screen.dart';
import 'settings_screen.dart';
import 'students_screen.dart';
import 'student_form_screen.dart';
import 'teachers_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _students = 0, _teachers = 0, _classes = 0, _present = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final db = AppDb.instance;
    final s = await db.count('SELECT COUNT(*) FROM students WHERE active = 1');
    final t = await db.count('SELECT COUNT(*) FROM teachers WHERE active = 1');
    final c = await db.count('SELECT COUNT(*) FROM classes WHERE active = 1');
    final p = await db.count(
        "SELECT COUNT(*) FROM attendance WHERE date = ? AND status = 'present'",
        [EthDate.todayIso()]);
    if (!mounted) return;
    setState(() {
      _students = s;
      _teachers = t;
      _classes = c;
      _present = p;
    });
  }

  Future<void> _go(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final t = app.t;
    final now = DateTime.now();

    final tiles = <_TileData>[
      _TileData(t('students'), Icons.groups, const Color(0xFF1B6B4A), const StudentsScreen()),
      _TileData(t('register_student'), Icons.person_add, const Color(0xFF2E7D32), const StudentFormScreen()),
      _TileData(t('search_student'), Icons.search, const Color(0xFF00796B), const StudentsScreen(autofocusSearch: true)),
      _TileData(t('teachers'), Icons.school, const Color(0xFF5D4037), const TeachersScreen()),
      _TileData(t('classes'), Icons.class_, const Color(0xFF6A1B9A), const ClassesScreen()),
      _TileData(t('attendance'), Icons.fact_check, const Color(0xFF1565C0), const AttendanceScreen()),
      _TileData(t('quran'), Icons.menu_book, const Color(0xFF00695C), const QuranScreen()),
      _TileData(t('nazra'), Icons.record_voice_over, const Color(0xFFEF6C00), const AssessmentScreen(kind: 'nazra')),
      _TileData(t('tajweed'), Icons.graphic_eq, const Color(0xFFAD1457), const AssessmentScreen(kind: 'tajweed')),
      _TileData(t('progress'), Icons.trending_up, const Color(0xFF283593), const ProgressScreen()),
      _TileData(t('homework'), Icons.assignment, const Color(0xFF4527A0), const HomeworkScreen()),
      _TileData(t('reports'), Icons.picture_as_pdf, const Color(0xFFC62828), const ReportsScreen()),
      _TileData(t('backup'), Icons.backup, const Color(0xFF37474F), const BackupScreen()),
      _TileData(t('settings'), Icons.settings, const Color(0xFF546E7A), const SettingsScreen()),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(t('app_name')),
        actions: [
          IconButton(
            tooltip: t('settings'),
            icon: const Icon(Icons.settings),
            onPressed: () => _go(const SettingsScreen()),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            color: kPrimary,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  const Text(
                    'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontFamily: 'NotoNaskhArabic',
                        fontSize: 26,
                        height: 1.8,
                        color: Colors.white),
                  ),
                  const SizedBox(height: 6),
                  Text(t('app_tagline'),
                      style: const TextStyle(color: Colors.white70, fontSize: 15)),
                  const Divider(color: Colors.white24, height: 22),
                  Text(
                    '${t('today')}: ${app.weekdayName(now)}፣ ${app.date(EthDate.todayIso())}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: Colors.white, fontSize: 16, height: 1.5),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _stat(app.n(_students), t('total_students'), Icons.groups),
              _stat(app.n(_teachers), t('total_teachers'), Icons.school),
              _stat(app.n(_classes), t('total_classes'), Icons.class_),
              _stat(app.n(_present), t('present_today'), Icons.check_circle),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
            child: Text(t('main_menu'),
                style: const TextStyle(
                    fontSize: 19, fontWeight: FontWeight.bold, color: kPrimary)),
          ),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              mainAxisExtent: 128,
            ),
            itemCount: tiles.length,
            itemBuilder: (_, i) {
              final d = tiles[i];
              return Card(
                margin: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => _go(d.screen),
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: d.color.withOpacity(0.14),
                          child: Icon(d.icon, color: d.color, size: 28),
                        ),
                        const SizedBox(height: 8),
                        Text(d.label,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 15,
                                height: 1.35,
                                fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _stat(String value, String label, IconData icon) {
    return Expanded(
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          child: Column(
            children: [
              Icon(icon, color: kPrimary, size: 22),
              const SizedBox(height: 4),
              Text(value,
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold, height: 1.3)),
              Text(label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: TextStyle(
                      fontSize: 12, height: 1.3, color: Colors.grey.shade700)),
            ],
          ),
        ),
      ),
    );
  }
}

class _TileData {
  final String label;
  final IconData icon;
  final Color color;
  final Widget screen;
  const _TileData(this.label, this.icon, this.color, this.screen);
}
