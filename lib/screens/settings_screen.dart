import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/ethiopian_date.dart';
import '../widgets/common.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final t = app.t;
    final todayIso = EthDate.todayIso();
    return Scaffold(
      appBar: AppBar(title: Text(t('settings'))),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          SectionTitle(t('language')),
          Card(
            child: Column(
              children: [
                RadioListTile<String>(
                  title: Text(t('lang_am')),
                  value: 'am',
                  groupValue: app.lang,
                  onChanged: (v) => app.setLang('am'),
                ),
                RadioListTile<String>(
                  title: Text(t('lang_en')),
                  value: 'en',
                  groupValue: app.lang,
                  onChanged: (v) => app.setLang('en'),
                ),
                RadioListTile<String>(
                  title: Text(t('lang_ar')),
                  value: 'ar',
                  groupValue: app.lang,
                  onChanged: (v) => app.setLang('ar'),
                ),
              ],
            ),
          ),
          SectionTitle(t('date_numbers')),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: Text(t('use_geez')),
                  subtitle: Text(t('use_geez_hint')),
                  value: app.useGeez,
                  onChanged: (v) => app.setUseGeez(v),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: Text(t('show_gregorian')),
                  subtitle: Text(t('show_gregorian_hint')),
                  value: app.showGregorian,
                  onChanged: (v) => app.setShowGregorian(v),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.calendar_month),
                  title: Text(t('preview')),
                  subtitle: Text(
                      '${app.weekdayName(DateTime.now())}، ${app.date(todayIso)}'),
                ),
              ],
            ),
          ),
          SectionTitle(t('about')),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t('app_name'),
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('${t('version')}: 1.0.0'),
                  const SizedBox(height: 10),
                  Text(t('about_text'), style: const TextStyle(height: 1.5)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
