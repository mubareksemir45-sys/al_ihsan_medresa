import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_state.dart';
import '../core/ethiopian_date.dart';
import '../core/theme.dart';

/// Opens the Ethiopian calendar dialog. Returns the chosen date as a stored
/// Gregorian ISO string (YYYY-MM-DD), or null if cancelled.
Future<String?> showEthDatePicker(BuildContext context, {String? initialIso}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _EthDatePickerDialog(
      initial: EthDate.fromIso(initialIso),
    ),
  );
}

class _EthDatePickerDialog extends StatefulWidget {
  final EthDate? initial;
  const _EthDatePickerDialog({this.initial});
  @override
  State<_EthDatePickerDialog> createState() => _EthDatePickerDialogState();
}

class _EthDatePickerDialogState extends State<_EthDatePickerDialog> {
  late int _year;
  late int _month;
  EthDate? _selected;
  late final EthDate _today;

  @override
  void initState() {
    super.initState();
    _today = EthDate.today();
    final start = widget.initial ?? _today;
    _year = start.year;
    _month = start.month;
    _selected = widget.initial;
  }

  void _shiftMonth(int delta) {
    var m = _month + delta;
    var y = _year;
    if (m < 1) {
      m = 13;
      y -= 1;
    } else if (m > 13) {
      m = 1;
      y += 1;
    }
    setState(() {
      _month = m;
      _year = y;
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final minYear = (widget.initial != null && widget.initial!.year < 1950)
        ? widget.initial!.year
        : 1950;
    final maxYear = _today.year + 10 > _year ? _today.year + 10 : _year;
    final years = [for (var y = minYear; y <= maxYear; y++) y];
    final dim = EthDate.daysInMonth(_year, _month);
    final offset = EthDate(_year, _month, 1).weekdayMonFirst;
    final weekdayHeads = app.lang == 'en'
        ? const ['M', 'T', 'W', 'T', 'F', 'S', 'S']
        : (app.lang == 'ar'
            ? const ['ن', 'ث', 'ر', 'خ', 'ج', 'س', 'ح']
            : const ['ሰ', 'ማ', 'ረ', 'ሐ', 'አ', 'ቅ', 'እ']);

    return AlertDialog(
      contentPadding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      title: Text(app.t('select_date')),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => _shiftMonth(-1),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Expanded(
                    flex: 3,
                    child: DropdownButton<int>(
                      isExpanded: true,
                      value: _month,
                      items: [
                        for (var m = 1; m <= 13; m++)
                          DropdownMenuItem(
                              value: m, child: Text(app.monthNames[m - 1])),
                      ],
                      onChanged: (v) => setState(() => _month = v ?? _month),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 3,
                    child: DropdownButton<int>(
                      isExpanded: true,
                      value: _year,
                      items: [
                        for (final y in years)
                          DropdownMenuItem(value: y, child: Text(app.n(y))),
                      ],
                      onChanged: (v) => setState(() => _year = v ?? _year),
                    ),
                  ),
                  IconButton(
                    onPressed: () => _shiftMonth(1),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  for (final h in weekdayHeads)
                    Expanded(
                      child: Center(
                        child: Text(h,
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.grey.shade700)),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              GridView.count(
                crossAxisCount: 7,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  for (var i = 0; i < offset; i++) const SizedBox.shrink(),
                  for (var d = 1; d <= dim; d++) _dayCell(app, d),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => setState(() {
            _year = _today.year;
            _month = _today.month;
            _selected = _today;
          }),
          child: Text(app.t('today_btn')),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(app.t('cancel')),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(64, 44)),
          onPressed:
              _selected == null ? null : () => Navigator.pop(context, _selected!.toIso()),
          child: Text(app.t('ok')),
        ),
      ],
    );
  }

  Widget _dayCell(AppState app, int d) {
    final date = EthDate(_year, _month, d);
    final isSel = _selected == date;
    final isToday = _today == date;
    return InkWell(
      customBorder: const CircleBorder(),
      onTap: () => setState(() => _selected = date),
      child: Container(
        margin: const EdgeInsets.all(2),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isSel ? kPrimary : null,
          border: (!isSel && isToday) ? Border.all(color: kPrimary, width: 1.5) : null,
        ),
        child: Text(
          app.n(d),
          style: TextStyle(
            fontSize: 15,
            fontWeight: isSel || isToday ? FontWeight.bold : FontWeight.normal,
            color: isSel ? Colors.white : Colors.black87,
          ),
        ),
      ),
    );
  }
}

/// A form field showing an Ethiopian date. Value is a Gregorian ISO string.
class EthDateField extends FormField<String> {
  EthDateField({
    super.key,
    required String label,
    String? initialIso,
    required ValueChanged<String?> onChanged,
    bool isRequired = false,
    String? requiredMessage,
    String? hint,
  }) : super(
          initialValue: initialIso,
          validator: isRequired
              ? (v) => (v == null || v.isEmpty) ? (requiredMessage ?? '*') : null
              : null,
          builder: (state) {
            final app = state.context.watch<AppState>();
            final hasValue = state.value != null && state.value!.isNotEmpty;
            return InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () async {
                final r = await showEthDatePicker(state.context,
                    initialIso: state.value);
                if (r != null) {
                  state.didChange(r);
                  onChanged(r);
                }
              },
              child: InputDecorator(
                isEmpty: !hasValue,
                decoration: InputDecoration(
                  labelText: label,
                  hintText: hint,
                  errorText: state.errorText,
                  suffixIcon: (hasValue && !isRequired)
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            state.didChange(null);
                            onChanged(null);
                          },
                        )
                      : const Icon(Icons.calendar_month, color: kPrimary),
                ),
                child: Text(
                  hasValue ? app.date(state.value) : '',
                  style: const TextStyle(fontSize: 17, height: 1.4),
                ),
              ),
            );
          },
        );
}
