import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/app_models.dart';
import '../services/report_service.dart';
import '../services/storage_service.dart';
import '../widgets/metric_widgets.dart';

class SettingsTab extends StatefulWidget {
  final AppSettings settings;
  final Future<void> Function(AppSettings updated) onSaveSettings;
  final String Function() onExportJson;
  final Future<void> Function(AppStateData restored) onRestoreBackup;
  final Future<void> Function() onResetAll;

  const SettingsTab({
    super.key,
    required this.settings,
    required this.onSaveSettings,
    required this.onExportJson,
    required this.onRestoreBackup,
    required this.onResetAll,
  });

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  late TextEditingController _projectName;
  late TextEditingController _unitLabel;
  late TextEditingController _threshold;
  late TextEditingController _year;
  late int _month;
  late List<TextEditingController> _stageTitles;
  late DeductionMode _mode;

  @override
  void initState() {
    super.initState();
    _initFields(widget.settings);
  }

  void _initFields(AppSettings s) {
    _projectName = TextEditingController(text: s.projectName);
    _unitLabel = TextEditingController(text: s.unitLabel);
    _threshold = TextEditingController(
      text: s.lossAlertThresholdPercent.toStringAsFixed(1),
    );
    _year = TextEditingController(text: '${s.activeYear}');
    _month = s.activeMonth;
    _stageTitles = List.generate(
      3,
      (i) => TextEditingController(text: s.stageTitles[i]),
    );
    _mode = s.deductionMode;
  }

  @override
  void didUpdateWidget(covariant SettingsTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    final o = oldWidget.settings;
    final n = widget.settings;
    if (o.activeYear != n.activeYear) _year.text = '${n.activeYear}';
    if (o.activeMonth != n.activeMonth) _month = n.activeMonth;
    if (o.projectName != n.projectName) _projectName.text = n.projectName;
    if (o.unitLabel != n.unitLabel) _unitLabel.text = n.unitLabel;
    if (o.lossAlertThresholdPercent != n.lossAlertThresholdPercent) {
      _threshold.text = n.lossAlertThresholdPercent.toStringAsFixed(1);
    }
    if (o.deductionMode != n.deductionMode) _mode = n.deductionMode;
    for (var i = 0; i < 3; i++) {
      if (o.stageTitles[i] != n.stageTitles[i]) {
        _stageTitles[i].text = n.stageTitles[i];
      }
    }
  }

  @override
  void dispose() {
    _projectName.dispose();
    _unitLabel.dispose();
    _threshold.dispose();
    _year.dispose();
    for (final c in _stageTitles) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final parsedThreshold = parseLocalNumber(_threshold.text);
    final parsedYearNum = parseLocalNumber(_year.text);
    final parsedYear = parsedYearNum == 0
        ? widget.settings.activeYear
        : parsedYearNum.round();
    final updated = widget.settings.copyWith(
      projectName: _projectName.text.trim().isEmpty
          ? 'مشروع حساب العدادات'
          : _projectName.text.trim(),
      unitLabel:
          _unitLabel.text.trim().isEmpty ? 'م³' : _unitLabel.text.trim(),
      lossAlertThresholdPercent: parsedThreshold < 0 ? 0.0 : parsedThreshold,
      activeYear:
          parsedYear < 2000 || parsedYear > 2100 ? widget.settings.activeYear : parsedYear,
      activeMonth: _month,
      deductionMode: _mode,
      stageTitles: List.generate(
        3,
        (i) => _stageTitles[i].text.trim().isEmpty
            ? widget.settings.stageTitles[i]
            : _stageTitles[i].text.trim(),
      ),
    );
    await widget.onSaveSettings(updated);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم حفظ الإعدادات بنجاح')),
      );
    }
  }

  Future<void> _restoreDialog() async {
    final ctrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('استعادة نسخة احتياطية (JSON)'),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'الصق محتوى ملف النسخة الاحتياطية هنا. سيؤدي ذلك إلى استبدال البيانات الحالية.',
                  style: TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: ctrl,
                  maxLines: 6,
                  decoration: const InputDecoration(
                    hintText: '{"app": "count_counters", ...}',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () async {
                final raw = ctrl.text.trim();
                if (raw.isEmpty) return;
                try {
                  final data = StorageService.decodeBackup(raw);
                  await widget.onRestoreBackup(data);
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('تمت استعادة النسخة الاحتياطية بنجاح'),
                      ),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('خطأ في الاستعادة: $e')),
                    );
                  }
                }
              },
              child: const Text('استعادة'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'بيانات المشروع والفترة النشطة',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _projectName,
                  decoration: const InputDecoration(
                    labelText: 'اسم المشروع / التقارير',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _unitLabel,
                        decoration: const InputDecoration(
                          labelText: 'وحدة القياس',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _threshold,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'حد تنبيه الفاقد (%)',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _year,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'السنة النشطة',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        value: _month,
                        decoration: const InputDecoration(
                          labelText: 'الشهر النشط',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        items: List.generate(
                          12,
                          (i) => DropdownMenuItem(
                            value: i + 1,
                            child: Text('${i + 1} - ${arabicMonthName(i + 1)}'),
                          ),
                        ),
                        onChanged: (v) {
                          if (v != null) setState(() => _month = v);
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'أسماء المراحل الثلاث',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 10),
                ...List.generate(
                  3,
                  (i) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: TextField(
                      controller: _stageTitles[i],
                      decoration: InputDecoration(
                        labelText: 'اسم المرحلة ${i + 1}',
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                ),
                const Divider(),
                const Text(
                  'قاعدة الخصم التلقائي بين المراحل',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                const SizedBox(height: 6),
                ...DeductionMode.values.map(
                  (m) {
                    final selected = _mode == m;
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        selected
                            ? Icons.radio_button_checked
                            : Icons.radio_button_off,
                        color: selected
                            ? const Color(0xFF0E7490)
                            : const Color(0xFF64748B),
                      ),
                      title: Text(
                        m.label,
                        style: TextStyle(
                          fontWeight:
                              selected ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                      onTap: () => setState(() => _mode = m),
                    );
                  },
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _save,
                    icon: const Icon(Icons.save),
                    label: const Text('حفظ الإعدادات'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'النسخ الاحتياطي والاستعادة (JSON)',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 6),
                const Text(
                  'احفظ نسخة كاملة تشمل القراءات الحالية والسجل الشهري والأرشيف السنوي والإعدادات.',
                  style: TextStyle(fontSize: 12, color: Color(0xFF475569)),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.tonalIcon(
                      onPressed: () =>
                          ReportService.shareJsonBackup(widget.onExportJson()),
                      icon: const Icon(Icons.file_upload),
                      label: const Text('مشاركة ملف JSON'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () async {
                        await Clipboard.setData(
                          ClipboardData(text: widget.onExportJson()),
                        );
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('تم نسخ النسخة الاحتياطية'),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.copy),
                      label: const Text('نسخ JSON'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _restoreDialog,
                      icon: const Icon(Icons.restore),
                      label: const Text('استعادة من JSON'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Card(
          color: const Color(0xFFFEF2F2),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'إعادة ضبط التطبيق',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFB91C1C),
                        ),
                      ),
                      Text(
                        'يمسح جميع القراءات والسجلات الشهرية والسنوية.',
                        style: TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFB91C1C),
                  ),
                  onPressed: () async {
                    final ok = await showConfirmDialog(
                      context,
                      title: 'مسح جميع البيانات؟',
                      message:
                          'هل أنت متأكد من مسح كل القراءات والسجلات الشهرية والأرشيف السنوي؟ يُنصح بأخذ نسخة JSON أولاً.',
                      confirmLabel: 'مسح الكل',
                    );
                    if (ok) {
                      await widget.onResetAll();
                      if (mounted) {
                        setState(() {
                          _projectName.text = widget.settings.projectName;
                          _unitLabel.text = widget.settings.unitLabel;
                          _threshold.text = widget
                              .settings.lossAlertThresholdPercent
                              .toStringAsFixed(1);
                          _year.text = '${widget.settings.activeYear}';
                          _month = widget.settings.activeMonth;
                          _mode = widget.settings.deductionMode;
                        });
                      }
                    }
                  },
                  child: const Text('مسح'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
