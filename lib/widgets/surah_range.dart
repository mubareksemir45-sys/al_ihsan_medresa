import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/quran_data.dart';

/// Surah dropdown + from/to ayah fields with validation against real ayah counts.
class SurahRangeFields extends StatelessWidget {
  final int? surah;
  final ValueChanged<int?> onSurah;
  final TextEditingController from;
  final TextEditingController to;

  const SurahRangeFields({
    super.key,
    required this.surah,
    required this.onSurah,
    required this.from,
    required this.to,
  });

  String? _ayahCheck(String? v, AppState app) {
    final s = (v ?? '').trim();
    if (s.isEmpty) return null;
    final n = int.tryParse(s);
    if (n == null || n < 1) return app.t('invalid_number');
    if (surah != null && n > kSurahAyahs[surah! - 1]) {
      return '${app.t('max_ayah')}: ${kSurahAyahs[surah! - 1]}';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final t = app.t;
    return Column(
      children: [
        DropdownButtonFormField<int?>(
          value: surah,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: t('surah'),
            prefixIcon: const Icon(Icons.menu_book),
          ),
          items: [
            DropdownMenuItem<int?>(value: null, child: Text(t('not_specified'))),
            for (var i = 1; i <= 114; i++)
              DropdownMenuItem<int?>(
                value: i,
                child: Text('$i. ${kSurahNames[i - 1]}  (${kSurahAyahs[i - 1]})',
                    overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: onSurah,
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: from,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: t('from_ayah')),
                validator: (v) => _ayahCheck(v, app),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                controller: to,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: t('to_ayah')),
                validator: (v) {
                  final base = _ayahCheck(v, app);
                  if (base != null) return base;
                  final a = int.tryParse(from.text.trim());
                  final b = int.tryParse((v ?? '').trim());
                  if (a != null && b != null && b < a) return t('ayah_order');
                  return null;
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}
