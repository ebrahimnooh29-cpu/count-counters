import 'package:flutter/material.dart';

import '../models/app_models.dart';
import '../services/calculation_service.dart';
import '../services/report_service.dart';
import '../services/storage_service.dart';
import '../widgets/loss_progress_bar.dart';
import '../widgets/metric_widgets.dart';
import 'compare_records_sheet.dart';
import 'monthly_report_sheet.dart';
import 'settings_tab.dart';
import 'yearly_report_sheet.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final Map<String, TextEditingController> _controllers = {};
  AppSettings _settings = AppSettings.defaultsNow();
  List<StageData> _stages = [];
  List<MonthlyRecord> _history = [];
  List<YearlyRecord> _yearlyHistory = [];

  int _tab = 0;
  bool _loading = true;

  // History tab filters
  String _searchQuery = '';
  int? _historyYearFilter;

  // Yearly tab selection
  int? _selectedActiveYear;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  @override
  void dispose() {
    _clearControllers();
    super.dispose();
  }

  void _clearControllers() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    _controllers.clear();
  }

  TextEditingController _ctrl(String key, double value) {
    return _controllers.putIfAbsent(
      key,
      () => TextEditingController(text: fmtInput(value)),
    );
  }

  Future<void> _loadAll() async {
    final data = await StorageService.loadAll();
    setState(() {
      _settings = data.settings;
      _stages = data.stages;
      _history = data.history;
      _yearlyHistory = data.yearlyHistory;
      _selectedActiveYear = data.settings.activeYear;
      _loading = false;
    });
  }

  Future<void> _persistStages() => StorageService.saveStages(_stages);
  Future<void> _persistHistory() => StorageService.saveHistory(_history);
  Future<void> _persistYearly() =>
      StorageService.saveYearlyHistory(_yearlyHistory);
  Future<void> _persistSettings() => StorageService.saveSettings(_settings);

  MonthlyRecord _buildCurrentPreviewRecord() {
    return CalculationService.buildMonthlySnapshot(
      stages: _stages,
      year: _settings.activeYear,
      month: _settings.activeMonth,
      mode: _settings.deductionMode,
    );
  }

  List<int> get _availableActiveYears {
    final years = <int>{_settings.activeYear};
    for (final r in _history) {
      years.add(r.year);
    }
    final list = years.toList()..sort((a, b) => b.compareTo(a));
    return list;
  }

  // -------------------- Monthly Rollover Dialog --------------------
  Future<void> _showMonthlyRolloverDialog() async {
    int year = _settings.activeYear;
    int month = _settings.activeMonth;
    bool roll = true;
    final notesCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: StatefulBuilder(
          builder: (ctx, setDlg) {
            final label = buildMonthLabel(year, month);
            final exists = _history.any((r) => r.monthLabel == label);
            final (nextY, nextM) = CalculationService.nextPeriod(year, month);

            return AlertDialog(
              title: const Text('حفظ التقرير والترحيل الشهري'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            value: year,
                            decoration: const InputDecoration(
                              labelText: 'السنة',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            items: List.generate(
                              11,
                              (i) => DateTime.now().year - 5 + i,
                            )
                                .toSet()
                                .union({year})
                                .toList()
                                .map(
                                  (y) => DropdownMenuItem(
                                    value: y,
                                    child: Text('$y'),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v != null) setDlg(() => year = v);
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            value: month,
                            decoration: const InputDecoration(
                              labelText: 'الشهر',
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
                              if (v != null) setDlg(() => month = v);
                            },
                          ),
                        ),
                      ],
                    ),
                    if (exists)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          'ملاحظة: يوجد سجل محفوظ لشهر $label — سيتم تحديثه بالقيم الجديدة.',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFFB45309),
                          ),
                        ),
                      ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: notesCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'ملاحظات الشهر (اختياري)',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 8),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: roll,
                      onChanged: (v) => setDlg(() => roll = v ?? true),
                      title: Text(
                        'ترحيل القراءات الحالية لتصبح سابقة لشهر ${arabicMonthName(nextM)} $nextY وتصفير وحدات المشتركين',
                        style: const TextStyle(fontSize: 13),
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
                    final snapshot = CalculationService.buildMonthlySnapshot(
                      stages: _stages,
                      year: year,
                      month: month,
                      mode: _settings.deductionMode,
                      notes: notesCtrl.text,
                    );
                    setState(() {
                      _history.removeWhere(
                        (r) => r.monthLabel == snapshot.monthLabel,
                      );
                      _history.add(snapshot);
                      _history.sort((a, b) => b.sortKey.compareTo(a.sortKey));
                      _selectedActiveYear = year;

                      if (roll) {
                        _stages = CalculationService.rollReadingsForward(_stages);
                        _settings = _settings.copyWith(
                          activeYear: nextY,
                          activeMonth: nextM,
                        );
                        _clearControllers();
                      }
                    });
                    await _persistHistory();
                    await _persistStages();
                    await _persistSettings();
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            roll
                                ? 'تم حفظ شهر $label والترحيل إلى ${buildMonthLabel(nextY, nextM)}'
                                : 'تم حفظ تقرير شهر $label في السجل',
                          ),
                        ),
                      );
                    }
                  },
                  child: const Text('حفظ وترحيل'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  // -------------------- Yearly Rollover Dialog --------------------
  Future<void> _showYearlyRolloverDialog(int targetYear) async {
    bool includeCurrent = !_history.any(
      (r) =>
          r.year == _settings.activeYear && r.month == _settings.activeMonth,
    ) &&
        _settings.activeYear == targetYear;
    bool rollReadings = true;
    bool clearActiveMonths = true;
    final notesCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: StatefulBuilder(
          builder: (ctx, setDlg) {
            final existingMonthsCount =
                _history.where((r) => r.year == targetYear).length;
            final willHaveCount =
                existingMonthsCount + (includeCurrent ? 1 : 0);

            return AlertDialog(
              title: Text('إقفال وترحيل سنة $targetYear'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'سيتم حفظ تقرير سنوي شامل وأرشفته في الأرشيف السنوي لسنة $targetYear ($willHaveCount شهر).',
                      style: const TextStyle(fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    if (_settings.activeYear == targetYear)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: includeCurrent,
                        onChanged: (v) =>
                            setDlg(() => includeCurrent = v ?? false),
                        title: Text(
                          'حفظ الشهر الحالي (${buildMonthLabel(_settings.activeYear, _settings.activeMonth)}) ضمن إقفال $targetYear أولاً',
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: rollReadings,
                      onChanged: (v) => setDlg(() => rollReadings = v ?? true),
                      title: Text(
                        'ترحيل القراءات الختامية إلى يناير ${targetYear + 1} وتصفير المشتركين',
                        style: const TextStyle(fontSize: 12.5),
                      ),
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: clearActiveMonths,
                      onChanged: (v) =>
                          setDlg(() => clearActiveMonths = v ?? true),
                      title: Text(
                        'تفريغ شهور $targetYear من السجل الشهري النشط (تبقى محفوظة بالكامل داخل الأرشيف السنوي)',
                        style: const TextStyle(fontSize: 12.5),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: notesCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'ملاحظات الإقفال السنوي (اختياري)',
                        border: OutlineInputBorder(),
                        isDense: true,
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
                  onPressed: willHaveCount == 0
                      ? null
                      : () async {
                          final workingHistory =
                              List<MonthlyRecord>.from(_history);
                          if (includeCurrent) {
                            final snap = CalculationService.buildMonthlySnapshot(
                              stages: _stages,
                              year: _settings.activeYear,
                              month: _settings.activeMonth,
                              mode: _settings.deductionMode,
                              notes: 'حُفظ تلقائياً عند الإقفال السنوي',
                            );
                            workingHistory.removeWhere(
                              (r) => r.monthLabel == snap.monthLabel,
                            );
                            workingHistory.add(snap);
                          }

                          final yearMonths = workingHistory
                              .where((r) => r.year == targetYear)
                              .toList()
                            ..sort((a, b) => a.sortKey.compareTo(b.sortKey));

                          final closingArchive =
                              CalculationService.closeYearArchive(
                            year: targetYear,
                            yearMonths: yearMonths,
                            closingStages: _stages,
                            mode: _settings.deductionMode,
                            notes: notesCtrl.text,
                          );

                          setState(() {
                            _yearlyHistory.removeWhere(
                              (y) => y.year == targetYear,
                            );
                            _yearlyHistory.add(closingArchive);
                            _yearlyHistory.sort(
                              (a, b) => b.year.compareTo(a.year),
                            );

                            if (clearActiveMonths) {
                              _history = workingHistory
                                  .where((r) => r.year != targetYear)
                                  .toList()
                                ..sort((a, b) => b.sortKey.compareTo(a.sortKey));
                            } else {
                              _history = workingHistory
                                ..sort((a, b) => b.sortKey.compareTo(a.sortKey));
                            }

                            if (rollReadings) {
                              _stages =
                                  CalculationService.rollReadingsForward(_stages);
                              _settings = _settings.copyWith(
                                activeYear: targetYear + 1,
                                activeMonth: 1,
                              );
                              _selectedActiveYear = targetYear + 1;
                              _clearControllers();
                            }
                          });

                          await _persistYearly();
                          await _persistHistory();
                          await _persistStages();
                          await _persistSettings();

                          if (ctx.mounted) Navigator.pop(ctx);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'تم إقفال وأرشفة سنة $targetYear والانتقال إلى ${targetYear + 1}',
                                ),
                              ),
                            );
                            _openYearlyReport(closingArchive);
                          }
                        },
                  child: const Text('تأكيد الإقفال السنوي'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  // -------------------- Village Add / Edit --------------------
  Future<void> _showVillageNameDialog({
    required StageData stage,
    VillageMeter? editing,
  }) async {
    final ctrl = TextEditingController(text: editing?.name ?? '');
    await showDialog<void>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text(editing == null ? 'إضافة قرية' : 'تعديل اسم القرية'),
          content: TextField(
            controller: ctrl,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'اسم القرية',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () async {
                final name = ctrl.text.trim();
                if (name.isEmpty) return;
                setState(() {
                  if (editing == null) {
                    stage.villages.add(VillageMeter(name: name));
                  } else {
                    editing.name = name;
                  }
                });
                await _persistStages();
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Text(editing == null ? 'إضافة' : 'حفظ'),
            ),
          ],
        ),
      ),
    );
  }

  // -------------------- Sheet Openers --------------------
  void _openMonthlyReport(MonthlyRecord record) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => MonthlyReportSheet(
        record: record,
        projectName: _settings.projectName,
        unitLabel: _settings.unitLabel,
        threshold: _settings.lossAlertThresholdPercent,
      ),
    );
  }

  void _openYearlyReport(YearlyRecord record) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => YearlyReportSheet(
        record: record,
        projectName: _settings.projectName,
        unitLabel: _settings.unitLabel,
        threshold: _settings.lossAlertThresholdPercent,
      ),
    );
  }

  void _openCompareMonths() {
    if (_history.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('احفظ فاتورتين شهريتين على الأقل للمقارنة.'),
        ),
      );
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => CompareRecordsSheet(
        history: _history,
        lossAlertThreshold: _settings.lossAlertThresholdPercent,
        unitLabel: _settings.unitLabel,
      ),
    );
  }

  void _openCompareYears() {
    final comparable = <YearlyRecord>[..._yearlyHistory];
    final activeLive = CalculationService.buildLiveYearSummary(
      year: _selectedActiveYear ?? _settings.activeYear,
      allHistory: _history,
      mode: _settings.deductionMode,
    );
    if (activeLive.monthsCount > 0 &&
        !comparable.any((y) => y.year == activeLive.year)) {
      comparable.insert(0, activeLive);
    }
    if (comparable.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('يلزم وجود سنتين على الأقل (أرشيف أو سنة نشطة) للمقارنة.'),
        ),
      );
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => CompareYearsSheet(
        years: comparable,
        threshold: _settings.lossAlertThresholdPercent,
        unitLabel: _settings.unitLabel,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final titles = [
      'الحساب الحالي',
      'السجل الشهري',
      'السنوي والترحيل',
      'الإعدادات',
    ];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(titles[_tab]),
          actions: [
            if (_tab == 0) ...[
              IconButton(
                tooltip: 'التقرير الشهري الحالي',
                icon: const Icon(Icons.description_outlined),
                onPressed: () =>
                    _openMonthlyReport(_buildCurrentPreviewRecord()),
              ),
              IconButton(
                tooltip: 'حفظ وترحيل شهري',
                icon: const Icon(Icons.save_alt),
                onPressed: _showMonthlyRolloverDialog,
              ),
              IconButton(
                tooltip: 'تصدير CSV',
                icon: const Icon(Icons.file_download),
                onPressed: () => ReportService.shareMonthlyReportCsv(
                  _buildCurrentPreviewRecord(),
                  projectName: _settings.projectName,
                  unitLabel: _settings.unitLabel,
                ),
              ),
            ],
          ],
        ),
        body: IndexedStack(
          index: _tab,
          children: [
            _buildCurrentTab(),
            _buildHistoryTab(),
            _buildYearlyTab(),
            SettingsTab(
              settings: _settings,
              onSaveSettings: (updated) async {
                setState(() {
                  _settings = updated;
                  for (var i = 0;
                      i < _stages.length && i < updated.stageTitles.length;
                      i++) {
                    _stages[i].title = updated.stageTitles[i];
                  }
                  _selectedActiveYear = updated.activeYear;
                });
                await _persistSettings();
                await _persistStages();
              },
              onExportJson: () => StorageService.encodeBackup(
                AppStateData(
                  settings: _settings,
                  stages: _stages,
                  history: _history,
                  yearlyHistory: _yearlyHistory,
                ),
              ),
              onRestoreBackup: (restored) async {
                setState(() {
                  _settings = restored.settings;
                  _stages = restored.stages;
                  _history = restored.history;
                  _yearlyHistory = restored.yearlyHistory;
                  _selectedActiveYear = restored.settings.activeYear;
                  _clearControllers();
                });
                await _persistSettings();
                await _persistStages();
                await _persistHistory();
                await _persistYearly();
              },
              onResetAll: () async {
                final fresh = AppSettings.defaultsNow();
                setState(() {
                  _settings = fresh;
                  _stages = CalculationService.defaultStages(fresh);
                  _history = [];
                  _yearlyHistory = [];
                  _selectedActiveYear = fresh.activeYear;
                  _historyYearFilter = null;
                  _searchQuery = '';
                  _clearControllers();
                });
                await _persistSettings();
                await _persistStages();
                await _persistHistory();
                await _persistYearly();
              },
            ),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.calculate_outlined),
              selectedIcon: Icon(Icons.calculate),
              label: 'الحساب',
            ),
            NavigationDestination(
              icon: Icon(Icons.history),
              label: 'الشهري',
            ),
            NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined),
              selectedIcon: Icon(Icons.calendar_month),
              label: 'السنوي',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings),
              label: 'الإعدادات',
            ),
          ],
        ),
      ),
    );
  }

  // -------------------- TAB 1: Current Calculations --------------------
  Widget _buildCurrentTab() {
    final preview = _buildCurrentPreviewRecord();
    final threshold = _settings.lossAlertThresholdPercent;
    final over = preview.overallCombinedLossPercent > threshold;

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: _stages.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Card(
            color: over ? const Color(0xFFFEF2F2) : const Color(0xFFF0F9FF),
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${_settings.projectName} — ${arabicMonthName(_settings.activeMonth)} ${_settings.activeYear}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      Chip(
                        visualDensity: VisualDensity.compact,
                        label: Text(
                          _settings.deductionMode.shortLabel,
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      MetricTile(
                        label: 'الضخ المركزي (1)',
                        value:
                            '${fmtNum(preview.centralPumped)} ${_settings.unitLabel}',
                      ),
                      MetricTile(
                        label: 'المشتركين',
                        value: fmtNum(preview.totalSubscribers),
                        color: const Color(0xFF0F766E),
                      ),
                      MetricTile(
                        label: 'فاقد الخط الرئيسي',
                        value: fmtNum(preview.totalMainLineLeakage),
                        color: const Color(0xFFB45309),
                      ),
                      MetricTile(
                        label: 'فاقد القرى',
                        value: fmtNum(preview.totalVillagesLoss),
                      ),
                      MetricTile(
                        label: 'الفاقد الكلي',
                        value: fmtNum(preview.totalCombinedLoss),
                        color: over
                            ? const Color(0xFFB91C1C)
                            : const Color(0xFF0E7490),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  LossProgressBar(
                    lossPercent: preview.overallVillageLossPercent,
                    thresholdPercent: threshold,
                    label: 'نسبة فاقد القرى العام',
                  ),
                  const SizedBox(height: 8),
                  LossProgressBar(
                    lossPercent: preview.overallCombinedLossPercent,
                    thresholdPercent: threshold,
                    label: 'نسبة الفاقد الكلي (حتى المشتركين)',
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _showMonthlyRolloverDialog,
                          icon: const Icon(Icons.save_alt, size: 18),
                          label: const Text('حفظ وترحيل شهري'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _openMonthlyReport(preview),
                          icon: const Icon(Icons.assessment_outlined, size: 18),
                          label: const Text('تقرير الشهر'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }

        final i = index - 1;
        final stage = _stages[i];
        final b = preview.stageBreakdown(i);
        final stageOver = b.villageLossPercent > threshold;

        return Card(
          margin: const EdgeInsets.only(bottom: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: stageOver || stage.hasNegativeMainReading
                  ? const Color(0xFFEF4444)
                  : const Color(0xFFCBD5E1),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  stage.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _numField(
                        's_${stage.stageNumber}_prev',
                        'القراءة السابقة',
                        stage.mainPrev,
                        (v) {
                          setState(() => stage.mainPrev = v);
                          _persistStages();
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _numField(
                        's_${stage.stageNumber}_curr',
                        'القراءة الحالية',
                        stage.mainCurr,
                        (v) {
                          setState(() => stage.mainCurr = v);
                          _persistStages();
                        },
                      ),
                    ),
                  ],
                ),
                if (stage.hasNegativeMainReading)
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Text(
                      'تحذير: القراءة الحالية للعداد الرئيسي أقل من السابقة!',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFFB91C1C),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    MetricTile(
                      label: 'الفارق الرئيسي',
                      value: fmtNum(b.mainDiff),
                    ),
                    if (b.deductedFromNext != 0)
                      MetricTile(
                        label: 'المخصوم التالي',
                        value: fmtNum(b.deductedFromNext),
                      ),
                    MetricTile(
                      label: 'الصافي',
                      value: fmtNum(b.netUnits),
                      color: const Color(0xFF0E7490),
                    ),
                    MetricTile(
                      label: 'مجموع القرى',
                      value: fmtNum(b.villagesDiff),
                    ),
                    MetricTile(
                      label: 'فاقد الخط الرئيسي',
                      value:
                          '${fmtNum(b.mainLineLeakage)} (${fmtPct(b.mainLineLeakagePercent)})',
                      color: const Color(0xFFB45309),
                    ),
                    MetricTile(
                      label: 'فاقد القرى',
                      value: fmtNum(b.villagesLoss),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                LossProgressBar(
                  lossPercent: b.villageLossPercent,
                  thresholdPercent: threshold,
                  label: 'نسبة فاقد قرى المرحلة ${stage.stageNumber}',
                ),
                const Divider(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'قرى المرحلة (${stage.villages.length})',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    TextButton.icon(
                      onPressed: () => _showVillageNameDialog(stage: stage),
                      icon: const Icon(Icons.add),
                      label: const Text('إضافة قرية'),
                    ),
                  ],
                ),
                ...stage.villages.map((v) {
                  final vOver = v.lossPercent > threshold;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: vOver || v.hasNegativeReading
                          ? const Color(0xFFFEF2F2)
                          : const Color(0xFFF8FAFC),
                      border: Border.all(
                        color: vOver || v.hasNegativeReading
                            ? const Color(0xFFEF4444)
                            : const Color(0xFFE2E8F0),
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                v.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: 'تعديل اسم القرية',
                              icon: const Icon(Icons.edit_outlined, size: 19),
                              onPressed: () => _showVillageNameDialog(
                                stage: stage,
                                editing: v,
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: 'حذف القرية',
                              icon: const Icon(
                                Icons.delete_outline,
                                size: 19,
                                color: Color(0xFFDC2626),
                              ),
                              onPressed: () async {
                                final ok = await showConfirmDialog(
                                  context,
                                  title: 'حذف القرية؟',
                                  message:
                                      'هل تريد حذف "${v.name}" من ${stage.title}؟',
                                  confirmLabel: 'حذف',
                                );
                                if (ok) {
                                  setState(() => stage.villages.remove(v));
                                  _controllers.remove('v_${v.id}_p')?.dispose();
                                  _controllers.remove('v_${v.id}_c')?.dispose();
                                  _controllers.remove('v_${v.id}_s')?.dispose();
                                  await _persistStages();
                                }
                              },
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: _numField(
                                'v_${v.id}_p',
                                'السابقة',
                                v.prevReading,
                                (val) {
                                  setState(() => v.prevReading = val);
                                  _persistStages();
                                },
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: _numField(
                                'v_${v.id}_c',
                                'الحالية',
                                v.currReading,
                                (val) {
                                  setState(() => v.currReading = val);
                                  _persistStages();
                                },
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: _numField(
                                'v_${v.id}_s',
                                'المشتركين',
                                v.subscriberUnits,
                                (val) {
                                  setState(() => v.subscriberUnits = val);
                                  _persistStages();
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'الفارق: ${fmtNum(v.diff)}  |  الفاقد: ${fmtNum(v.loss)} (${fmtPct(v.lossPercent)})',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: vOver || v.hasNegativeReading
                                ? const Color(0xFFB91C1C)
                                : const Color(0xFF334155),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (v.hasNegativeReading)
                          const Text(
                            'تحذير: القراءة الحالية أقل من السابقة!',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFFB91C1C),
                            ),
                          ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  // -------------------- TAB 2: Monthly History --------------------
  Widget _buildHistoryTab() {
    final yearsInHistory = _history.map((r) => r.year).toSet().toList()
      ..sort((a, b) => b.compareTo(a));

    final filtered = _history.where((r) {
      if (_historyYearFilter != null && r.year != _historyYearFilter) {
        return false;
      }
      if (_searchQuery.trim().isNotEmpty) {
        final q = _searchQuery.trim().toLowerCase();
        return r.monthLabel.toLowerCase().contains(q) ||
            arabicMonthName(r.month).contains(q) ||
            r.notes.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'بحث بالشهر أو السنة أو الملاحظة...',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) => setState(() => _searchQuery = v),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: _openCompareMonths,
                icon: const Icon(Icons.compare_arrows, size: 18),
                label: const Text('مقارنة'),
              ),
            ],
          ),
        ),
        if (yearsInHistory.isNotEmpty)
          SizedBox(
            height: 42,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: ChoiceChip(
                    label: Text('الكل (${_history.length})'),
                    selected: _historyYearFilter == null,
                    onSelected: (_) =>
                        setState(() => _historyYearFilter = null),
                  ),
                ),
                ...yearsInHistory.map(
                  (y) => Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: ChoiceChip(
                      label: Text('$y'),
                      selected: _historyYearFilter == y,
                      onSelected: (_) =>
                          setState(() => _historyYearFilter = y),
                    ),
                  ),
                ),
              ],
            ),
          ),
        Expanded(
          child: filtered.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'لا توجد تقارير شهرية مطابقة بعد.\nاحفظ أول فاتورة من تبويب "الحساب".',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final r = filtered[index];
                    final over = r.overallCombinedLossPercent >
                        _settings.lossAlertThresholdPercent;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: over
                              ? const Color(0xFFFEE2E2)
                              : const Color(0xFFE0F2FE),
                          child: Icon(
                            Icons.receipt_long,
                            color: over
                                ? const Color(0xFFB91C1C)
                                : const Color(0xFF0E7490),
                          ),
                        ),
                        title: Text(
                          '${arabicMonthName(r.month)} ${r.year} (${r.monthLabel})',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          'ضخ: ${fmtNum(r.centralPumped)} | مشتركين: ${fmtNum(r.totalSubscribers)}\n'
                          'فاقد كلي: ${fmtNum(r.totalCombinedLoss)} (${fmtPct(r.overallCombinedLossPercent)})',
                        ),
                        isThreeLine: true,
                        onTap: () => _openMonthlyReport(r),
                        trailing: PopupMenuButton<String>(
                          onSelected: (action) async {
                            if (action == 'view') {
                              _openMonthlyReport(r);
                            } else if (action == 'csv') {
                              await ReportService.shareMonthlyReportCsv(
                                r,
                                projectName: _settings.projectName,
                                unitLabel: _settings.unitLabel,
                              );
                            } else if (action == 'share') {
                              await ReportService.shareMonthlyReportText(
                                r,
                                projectName: _settings.projectName,
                                unitLabel: _settings.unitLabel,
                              );
                            } else if (action == 'delete') {
                              final ok = await showConfirmDialog(
                                context,
                                title: 'حذف التقرير الشهري؟',
                                message:
                                    'هل تريد حذف تقرير شهر ${r.monthLabel} من السجل؟',
                                confirmLabel: 'حذف',
                              );
                              if (ok) {
                                setState(() => _history.remove(r));
                                await _persistHistory();
                              }
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'view',
                              child: Text('عرض التقرير الشهري'),
                            ),
                            PopupMenuItem(
                              value: 'share',
                              child: Text('مشاركة نص'),
                            ),
                            PopupMenuItem(
                              value: 'csv',
                              child: Text('تصدير CSV'),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text(
                                'حذف',
                                style: TextStyle(color: Color(0xFFB91C1C)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  // -------------------- TAB 3: Yearly Report & Rollover --------------------
  Widget _buildYearlyTab() {
    final availableYears = _availableActiveYears;
    final selectedYear = availableYears.contains(_selectedActiveYear)
        ? _selectedActiveYear!
        : _settings.activeYear;

    final liveYear = CalculationService.buildLiveYearSummary(
      year: selectedYear,
      allHistory: _history,
      mode: _settings.deductionMode,
    );

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Card(
          color: const Color(0xFFF0F9FF),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'السنة قيد المتابعة والإقفال',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 110,
                      child: DropdownButtonFormField<int>(
                        value: selectedYear,
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                        ),
                        items: availableYears
                            .map(
                              (y) => DropdownMenuItem(
                                value: y,
                                child: Text('$y'),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _selectedActiveYear = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (liveYear.monthsCount == 0)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'لا توجد أشهر محفوظة لسنة $selectedYear بعد. احفظ شهراً واحداً على الأقل من تبويب "الحساب" ليظهر التقرير السنوي.',
                      style: const TextStyle(color: Color(0xFF475569)),
                    ),
                  )
                else ...[
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      MetricTile(
                        label: 'الأشهر المحفوظة',
                        value: '${liveYear.monthsCount} شهر',
                      ),
                      MetricTile(
                        label: 'إجمالي الضخ (1)',
                        value: fmtNum(liveYear.totalCentralPumped),
                      ),
                      MetricTile(
                        label: 'إجمالي المشتركين',
                        value: fmtNum(liveYear.totalSubscribers),
                        color: const Color(0xFF0F766E),
                      ),
                      MetricTile(
                        label: 'الفاقد الكلي',
                        value:
                            '${fmtNum(liveYear.totalCombinedLoss)} (${fmtPct(liveYear.overallCombinedLossPercent)})',
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  LossProgressBar(
                    lossPercent: liveYear.overallCombinedLossPercent,
                    thresholdPercent: _settings.lossAlertThresholdPercent,
                    label: 'نسبة الفاقد الكلي لسنة $selectedYear',
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: () => _openYearlyReport(liveYear),
                        icon: const Icon(Icons.summarize_outlined, size: 18),
                        label: const Text('عرض التقرير السنوي'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => ReportService.shareYearlyReportCsv(
                          liveYear,
                          projectName: _settings.projectName,
                          unitLabel: _settings.unitLabel,
                        ),
                        icon: const Icon(Icons.file_download, size: 18),
                        label: const Text('CSV'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => ReportService.shareYearlyReportText(
                          liveYear,
                          projectName: _settings.projectName,
                          unitLabel: _settings.unitLabel,
                        ),
                        icon: const Icon(Icons.share, size: 18),
                        label: const Text('مشاركة'),
                      ),
                    ],
                  ),
                ],
                const Divider(height: 22),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF0F766E),
                    ),
                    onPressed: () => _showYearlyRolloverDialog(selectedYear),
                    icon: const Icon(Icons.lock_clock),
                    label: Text(
                      'تنفيذ الترحيل / الإقفال السنوي لسنة $selectedYear ← ${selectedYear + 1}',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            const Expanded(
              child: Text(
                'أرشيف السنوات المقفلة',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
            ),
            TextButton.icon(
              onPressed: _openCompareYears,
              icon: const Icon(Icons.compare_arrows, size: 18),
              label: const Text('مقارنة سنتين'),
            ),
          ],
        ),
        if (_yearlyHistory.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'لم يتم إقفال أي سنة بعد. عند تنفيذ الإقفال السنوي ستظهر السنوات المقفلة هنا مع تقاريرها الكاملة.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF64748B)),
              ),
            ),
          )
        else
          ..._yearlyHistory.map(
            (y) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFCCFBF1),
                  child: Icon(Icons.inventory_2, color: Color(0xFF0F766E)),
                ),
                title: Text(
                  '${y.title} (${y.monthsCount} شهر)',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  'أُقفلت: ${y.closedAt} | ضخ: ${fmtNum(y.totalCentralPumped)}\n'
                  'مشتركين: ${fmtNum(y.totalSubscribers)} | فاقد كلي: ${fmtNum(y.totalCombinedLoss)} (${fmtPct(y.overallCombinedLossPercent)})',
                ),
                isThreeLine: true,
                onTap: () => _openYearlyReport(y),
                trailing: PopupMenuButton<String>(
                  onSelected: (action) async {
                    if (action == 'view') {
                      _openYearlyReport(y);
                    } else if (action == 'share') {
                      await ReportService.shareYearlyReportText(
                        y,
                        projectName: _settings.projectName,
                        unitLabel: _settings.unitLabel,
                      );
                    } else if (action == 'csv') {
                      await ReportService.shareYearlyReportCsv(
                        y,
                        projectName: _settings.projectName,
                        unitLabel: _settings.unitLabel,
                      );
                    } else if (action == 'delete') {
                      final ok = await showConfirmDialog(
                        context,
                        title: 'حذف أرشيف سنة ${y.year}؟',
                        message:
                            'سيتم حذف الأرشيف السنوي لسنة ${y.year} نهائياً. يُنصح بأخذ نسخة JSON احتياطية أولاً.',
                        confirmLabel: 'حذف',
                      );
                      if (ok) {
                        setState(() => _yearlyHistory.remove(y));
                        await _persistYearly();
                      }
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'view',
                      child: Text('عرض التقرير السنوي'),
                    ),
                    PopupMenuItem(value: 'share', child: Text('مشاركة نص')),
                    PopupMenuItem(value: 'csv', child: Text('تصدير CSV')),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text(
                        'حذف',
                        style: TextStyle(color: Color(0xFFB91C1C)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _numField(
    String key,
    String label,
    double value,
    ValueChanged<double> onChanged,
  ) {
    return TextField(
      controller: _ctrl(key, value),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        hintText: '0',
        border: const OutlineInputBorder(),
        isDense: true,
      ),
      onChanged: (txt) => onChanged(parseLocalNumber(txt)),
    );
  }
}
