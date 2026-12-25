import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_models.dart';
import 'calculation_service.dart';

class AppStateData {
  final AppSettings settings;
  final List<StageData> stages;
  final List<MonthlyRecord> history;
  final List<YearlyRecord> yearlyHistory;

  const AppStateData({
    required this.settings,
    required this.stages,
    required this.history,
    required this.yearlyHistory,
  });
}

class StorageService {
  static const _settingsKey = 'count_counters_settings_v2';
  static const _stagesKey = 'count_counters_stages_v2';
  static const _historyKey = 'count_counters_history_v2';
  static const _yearlyKey = 'count_counters_yearly_v1';

  // Legacy v1 fallbacks
  static const _legacySettingsKey = 'water_stages_settings_v1';
  static const _legacyStagesKey = 'water_stages_report_v1';
  static const _legacyHistoryKey = 'water_stages_monthly_history_v1';

  static Future<AppStateData> loadAll() async {
    final prefs = await SharedPreferences.getInstance();

    AppSettings settings = AppSettings.defaultsNow();
    final rawSettings =
        prefs.getString(_settingsKey) ?? prefs.getString(_legacySettingsKey);
    if (rawSettings != null && rawSettings.isNotEmpty) {
      try {
        settings = AppSettings.fromJson(
          jsonDecode(rawSettings) as Map<String, dynamic>,
        );
      } catch (_) {}
    }

    List<StageData> stages = CalculationService.defaultStages(settings);
    final rawStages =
        prefs.getString(_stagesKey) ?? prefs.getString(_legacyStagesKey);
    if (rawStages != null && rawStages.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawStages) as List<dynamic>;
        final parsed = decoded
            .map((e) => StageData.fromJson(e as Map<String, dynamic>))
            .toList();
        if (parsed.isNotEmpty) stages = parsed;
      } catch (_) {}
    }

    List<MonthlyRecord> history = [];
    final rawHistory =
        prefs.getString(_historyKey) ?? prefs.getString(_legacyHistoryKey);
    if (rawHistory != null && rawHistory.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawHistory) as List<dynamic>;
        history = decoded
            .map((e) => MonthlyRecord.fromJson(e as Map<String, dynamic>))
            .toList()
          ..sort((a, b) => b.sortKey.compareTo(a.sortKey));
      } catch (_) {}
    }

    List<YearlyRecord> yearlyHistory = [];
    final rawYearly = prefs.getString(_yearlyKey);
    if (rawYearly != null && rawYearly.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawYearly) as List<dynamic>;
        yearlyHistory = decoded
            .map((e) => YearlyRecord.fromJson(e as Map<String, dynamic>))
            .toList()
          ..sort((a, b) => b.year.compareTo(a.year));
      } catch (_) {}
    }

    return AppStateData(
      settings: settings,
      stages: stages,
      history: history,
      yearlyHistory: yearlyHistory,
    );
  }

  static Future<void> saveSettings(AppSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_settingsKey, jsonEncode(settings.toJson()));
  }

  static Future<void> saveStages(List<StageData> stages) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _stagesKey,
      jsonEncode(stages.map((s) => s.toJson()).toList()),
    );
  }

  static Future<void> saveHistory(List<MonthlyRecord> history) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _historyKey,
      jsonEncode(history.map((r) => r.toJson()).toList()),
    );
  }

  static Future<void> saveYearlyHistory(List<YearlyRecord> years) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _yearlyKey,
      jsonEncode(years.map((y) => y.toJson()).toList()),
    );
  }

  static String encodeBackup(AppStateData data) {
    final payload = {
      'app': 'count_counters',
      'schemaVersion': 2,
      'exportedAt': DateTime.now().toIso8601String(),
      'settings': data.settings.toJson(),
      'stages': data.stages.map((s) => s.toJson()).toList(),
      'history': data.history.map((h) => h.toJson()).toList(),
      'yearlyHistory': data.yearlyHistory.map((y) => y.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  static AppStateData decodeBackup(String rawJson) {
    final decoded = jsonDecode(rawJson.trim());
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('تنسيق ملف النسخة الاحتياطية غير صالح.');
    }
    if (!decoded.containsKey('stages') && !decoded.containsKey('history')) {
      throw const FormatException(
        'البيانات لا تحتوي على المراحل أو السجل الشهري.',
      );
    }

    final settings = decoded['settings'] is Map<String, dynamic>
        ? AppSettings.fromJson(decoded['settings'] as Map<String, dynamic>)
        : AppSettings.defaultsNow();

    final stagesList = (decoded['stages'] as List<dynamic>? ?? [])
        .map((e) => StageData.fromJson(e as Map<String, dynamic>))
        .toList();

    final historyList = (decoded['history'] as List<dynamic>? ?? [])
        .map((e) => MonthlyRecord.fromJson(e as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => b.sortKey.compareTo(a.sortKey));

    final yearlyList = (decoded['yearlyHistory'] as List<dynamic>? ?? [])
        .map((e) => YearlyRecord.fromJson(e as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => b.year.compareTo(a.year));

    return AppStateData(
      settings: settings,
      stages: stagesList.isNotEmpty
          ? stagesList
          : CalculationService.defaultStages(settings),
      history: historyList,
      yearlyHistory: yearlyList,
    );
  }
}
