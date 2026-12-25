import 'dart:math';

const List<String> kArabicMonths = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

String arabicMonthName(int month) {
  if (month < 1 || month > 12) return 'شهر $month';
  return kArabicMonths[month - 1];
}

String buildMonthLabel(int year, int month) =>
    '$year-${month.toString().padLeft(2, '0')}';

String todayIsoDate() {
  final now = DateTime.now();
  final y = now.year.toString();
  final m = now.month.toString().padLeft(2, '0');
  final d = now.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

String makeUniqueId([String prefix = 'id']) {
  final now = DateTime.now().microsecondsSinceEpoch;
  final rand = Random().nextInt(999999).toString().padLeft(6, '0');
  return '${prefix}_${now}_$rand';
}

double safePercent(double numerator, double denominator) {
  if (denominator == 0) return 0.0;
  return (numerator / denominator) * 100.0;
}

String fmtNum(double v) {
  final clean = v.abs() < 0.00001 ? 0.0 : v;
  return clean.toStringAsFixed(2);
}

String fmtInput(double v) {
  if (v == 0) return '';
  if (v == v.roundToDouble()) return v.toInt().toString();
  return v.toString();
}

String fmtPct(double v) {
  final clean = v.abs() < 0.00001 ? 0.0 : v;
  return '${clean.toStringAsFixed(1)}%';
}

String signedNum(double v) {
  final clean = v.abs() < 0.00001 ? 0.0 : v;
  return '${clean >= 0 ? '+' : ''}${clean.toStringAsFixed(2)}';
}

String signedPct(double v) {
  final clean = v.abs() < 0.00001 ? 0.0 : v;
  return '${clean >= 0 ? '+' : ''}${clean.toStringAsFixed(1)}%';
}

/// Converts Arabic-Indic / Persian digits and Arabic decimal marks to ASCII.
double parseLocalNumber(String raw) {
  final buffer = StringBuffer();
  for (final rune in raw.trim().runes) {
    final ch = String.fromCharCode(rune);
    switch (ch) {
      case '٠':
      case '۰':
        buffer.write('0');
        break;
      case '١':
      case '۱':
        buffer.write('1');
        break;
      case '٢':
      case '۲':
        buffer.write('2');
        break;
      case '٣':
      case '۳':
        buffer.write('3');
        break;
      case '٤':
      case '۴':
        buffer.write('4');
        break;
      case '٥':
      case '۵':
        buffer.write('5');
        break;
      case '٦':
      case '۶':
        buffer.write('6');
        break;
      case '٧':
      case '۷':
        buffer.write('7');
        break;
      case '٨':
      case '۸':
        buffer.write('8');
        break;
      case '٩':
      case '۹':
        buffer.write('9');
        break;
      case '٫':
      case '،':
      case ',':
        buffer.write('.');
        break;
      case '−':
        buffer.write('-');
        break;
      default:
        buffer.write(ch);
    }
  }
  return double.tryParse(buffer.toString()) ?? 0.0;
}

enum DeductionMode {
  mainDiff,
  villagesDiff,
  none;

  String get label {
    switch (this) {
      case DeductionMode.mainDiff:
        return 'خصم فارق العداد الرئيسي للمرحلة التالية';
      case DeductionMode.villagesDiff:
        return 'خصم مجموع فروق قرى المرحلة التالية';
      case DeductionMode.none:
        return 'بدون خصم (صافي المرحلة = فارقها الرئيسي)';
    }
  }

  String get shortLabel {
    switch (this) {
      case DeductionMode.mainDiff:
        return 'خصم الرئيسي التالي';
      case DeductionMode.villagesDiff:
        return 'خصم فروق القرى التالية';
      case DeductionMode.none:
        return 'بدون خصم';
    }
  }
}

class AppSettings {
  final String projectName;
  final String unitLabel;
  final DeductionMode deductionMode;
  final List<String> stageTitles;
  final double lossAlertThresholdPercent;
  final int activeYear;
  final int activeMonth;

  const AppSettings({
    this.projectName = 'مشروع حساب العدادات',
    this.unitLabel = 'م³',
    this.deductionMode = DeductionMode.mainDiff,
    this.stageTitles = const [
      'المرحلة الأولى - العداد المركزي الرئيسي 1',
      'المرحلة الثانية - العداد الرئيسي 2 (تخصم من 1)',
      'المرحلة الثالثة - العداد الرئيسي 3 (تخصم من 2)',
    ],
    this.lossAlertThresholdPercent = 20.0,
    this.activeYear = 2026,
    this.activeMonth = 12,
  });

  factory AppSettings.defaultsNow() {
    final now = DateTime.now();
    return AppSettings(activeYear: now.year, activeMonth: now.month);
  }

  AppSettings copyWith({
    String? projectName,
    String? unitLabel,
    DeductionMode? deductionMode,
    List<String>? stageTitles,
    double? lossAlertThresholdPercent,
    int? activeYear,
    int? activeMonth,
  }) =>
      AppSettings(
        projectName: projectName ?? this.projectName,
        unitLabel: unitLabel ?? this.unitLabel,
        deductionMode: deductionMode ?? this.deductionMode,
        stageTitles: stageTitles ?? List<String>.from(this.stageTitles),
        lossAlertThresholdPercent:
            lossAlertThresholdPercent ?? this.lossAlertThresholdPercent,
        activeYear: activeYear ?? this.activeYear,
        activeMonth: activeMonth ?? this.activeMonth,
      );

  Map<String, dynamic> toJson() => {
        'projectName': projectName,
        'unitLabel': unitLabel,
        'deductionMode': deductionMode.name,
        'stageTitles': stageTitles,
        'lossAlertThresholdPercent': lossAlertThresholdPercent,
        'activeYear': activeYear,
        'activeMonth': activeMonth,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    final modeName = json['deductionMode'] as String?;
    final mode = DeductionMode.values.firstWhere(
      (m) => m.name == modeName,
      orElse: () => DeductionMode.mainDiff,
    );
    final rawTitles = json['stageTitles'] as List<dynamic>?;
    final fallbackTitles = const AppSettings().stageTitles;
    final titles = rawTitles != null && rawTitles.length == 3
        ? List<String>.generate(
            3,
            (i) {
              final t = rawTitles[i].toString().trim();
              return t.isEmpty ? fallbackTitles[i] : t;
            },
          )
        : List<String>.from(fallbackTitles);
    final threshold =
        (json['lossAlertThresholdPercent'] as num?)?.toDouble() ?? 20.0;
    final year = (json['activeYear'] as num?)?.toInt() ?? now.year;
    final month = (json['activeMonth'] as num?)?.toInt() ?? now.month;
    return AppSettings(
      projectName: (json['projectName'] as String?)?.trim().isNotEmpty == true
          ? (json['projectName'] as String).trim()
          : 'مشروع حساب العدادات',
      unitLabel: (json['unitLabel'] as String?)?.trim().isNotEmpty == true
          ? (json['unitLabel'] as String).trim()
          : 'م³',
      deductionMode: mode,
      stageTitles: titles,
      lossAlertThresholdPercent: threshold < 0 ? 0.0 : threshold,
      activeYear: year < 2000 || year > 2100 ? now.year : year,
      activeMonth: month < 1 || month > 12 ? now.month : month,
    );
  }
}

class VillageMeter {
  final String id;
  String name;
  double prevReading;
  double currReading;
  double subscriberUnits;

  VillageMeter({
    String? id,
    required this.name,
    this.prevReading = 0,
    this.currReading = 0,
    this.subscriberUnits = 0,
  }) : id = (id == null || id.isEmpty) ? makeUniqueId('vil') : id;

  double get diff => currReading - prevReading;
  double get loss => diff - subscriberUnits;
  double get lossPercent => safePercent(loss, diff);
  bool get hasNegativeReading => currReading < prevReading;

  VillageMeter copyWith({
    String? id,
    String? name,
    double? prevReading,
    double? currReading,
    double? subscriberUnits,
  }) =>
      VillageMeter(
        id: id ?? this.id,
        name: name ?? this.name,
        prevReading: prevReading ?? this.prevReading,
        currReading: currReading ?? this.currReading,
        subscriberUnits: subscriberUnits ?? this.subscriberUnits,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'prevReading': prevReading,
        'currReading': currReading,
        'subscriberUnits': subscriberUnits,
      };

  factory VillageMeter.fromJson(Map<String, dynamic> json) => VillageMeter(
        id: json['id'] as String?,
        name: (json['name'] as String?)?.trim().isNotEmpty == true
            ? (json['name'] as String).trim()
            : 'قرية',
        prevReading: (json['prevReading'] as num?)?.toDouble() ?? 0,
        currReading: (json['currReading'] as num?)?.toDouble() ?? 0,
        subscriberUnits: (json['subscriberUnits'] as num?)?.toDouble() ?? 0,
      );
}

class StageData {
  int stageNumber;
  String title;
  double mainPrev;
  double mainCurr;
  List<VillageMeter> villages;

  StageData({
    required this.stageNumber,
    required this.title,
    this.mainPrev = 0,
    this.mainCurr = 0,
    required this.villages,
  });

  double get mainDiff => mainCurr - mainPrev;
  bool get hasNegativeMainReading => mainCurr < mainPrev;
  double get villagesDiffTotal =>
      villages.fold(0.0, (sum, v) => sum + v.diff);
  double get villagesSubscriberTotal =>
      villages.fold(0.0, (sum, v) => sum + v.subscriberUnits);
  double get villagesLossTotal => villages.fold(0.0, (sum, v) => sum + v.loss);
  double get stageLossPercent =>
      safePercent(villagesLossTotal, villagesDiffTotal);

  StageData copyWith({
    int? stageNumber,
    String? title,
    double? mainPrev,
    double? mainCurr,
    List<VillageMeter>? villages,
  }) =>
      StageData(
        stageNumber: stageNumber ?? this.stageNumber,
        title: title ?? this.title,
        mainPrev: mainPrev ?? this.mainPrev,
        mainCurr: mainCurr ?? this.mainCurr,
        villages: villages ?? this.villages.map((v) => v.copyWith()).toList(),
      );

  Map<String, dynamic> toJson() => {
        'stageNumber': stageNumber,
        'title': title,
        'mainPrev': mainPrev,
        'mainCurr': mainCurr,
        'villages': villages.map((v) => v.toJson()).toList(),
      };

  factory StageData.fromJson(Map<String, dynamic> json) => StageData(
        stageNumber: (json['stageNumber'] as num?)?.toInt() ?? 1,
        title: (json['title'] as String?)?.trim().isNotEmpty == true
            ? (json['title'] as String).trim()
            : 'مرحلة',
        mainPrev: (json['mainPrev'] as num?)?.toDouble() ?? 0,
        mainCurr: (json['mainCurr'] as num?)?.toDouble() ?? 0,
        villages: (json['villages'] as List<dynamic>? ?? [])
            .map((e) => VillageMeter.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class StageCalcBreakdown {
  final int stageNumber;
  final String title;
  final double mainPrev;
  final double mainCurr;
  final double mainDiff;
  final double deductedFromNext;
  final double netUnits;
  final double villagesDiff;
  final double subscribers;
  final double mainLineLeakage;
  final double villagesLoss;
  final double combinedLoss;
  final double villageLossPercent;
  final double mainLineLeakagePercent;
  final double combinedLossPercent;

  const StageCalcBreakdown({
    required this.stageNumber,
    required this.title,
    required this.mainPrev,
    required this.mainCurr,
    required this.mainDiff,
    required this.deductedFromNext,
    required this.netUnits,
    required this.villagesDiff,
    required this.subscribers,
    required this.mainLineLeakage,
    required this.villagesLoss,
    required this.combinedLoss,
    required this.villageLossPercent,
    required this.mainLineLeakagePercent,
    required this.combinedLossPercent,
  });
}

class StageAggregate {
  final int stageNumber;
  final String title;
  double mainDiff = 0;
  double netUnits = 0;
  double villagesDiff = 0;
  double subscribers = 0;
  double mainLineLeakage = 0;
  double villagesLoss = 0;
  double combinedLoss = 0;

  StageAggregate({required this.stageNumber, required this.title});

  double get villageLossPercent => safePercent(villagesLoss, villagesDiff);
  double get combinedLossPercent => safePercent(combinedLoss, netUnits);
}

class VillageAggregate {
  final int stageNumber;
  final String villageName;
  double diff = 0;
  double subscribers = 0;
  double loss = 0;
  int monthsCount = 0;

  VillageAggregate({required this.stageNumber, required this.villageName});

  double get lossPercent => safePercent(loss, diff);
}

class MonthlyRecord {
  final String id;
  final int year;
  final int month;
  final String monthLabel;
  final String savedAt;
  final String notes;
  final DeductionMode deductionMode;
  final List<StageData> stages;

  MonthlyRecord({
    String? id,
    required this.year,
    required this.month,
    required this.monthLabel,
    required this.savedAt,
    this.notes = '',
    this.deductionMode = DeductionMode.mainDiff,
    required this.stages,
  }) : id = (id == null || id.isEmpty) ? makeUniqueId('mon') : id;

  int get sortKey => year * 100 + month;

  double get centralPumped => stages.isNotEmpty ? stages.first.mainDiff : 0.0;

  double deductedAt(int index) {
    if (deductionMode == DeductionMode.none || index + 1 >= stages.length) {
      return 0.0;
    }
    final next = stages[index + 1];
    return deductionMode == DeductionMode.villagesDiff
        ? next.villagesDiffTotal
        : next.mainDiff;
  }

  double netStageUnitsAt(int index) =>
      stages[index].mainDiff - deductedAt(index);

  StageCalcBreakdown stageBreakdown(int index) {
    final s = stages[index];
    final deducted = deductedAt(index);
    final net = s.mainDiff - deducted;
    final mainLeak = net - s.villagesDiffTotal;
    final combined = net - s.villagesSubscriberTotal;
    return StageCalcBreakdown(
      stageNumber: s.stageNumber,
      title: s.title,
      mainPrev: s.mainPrev,
      mainCurr: s.mainCurr,
      mainDiff: s.mainDiff,
      deductedFromNext: deducted,
      netUnits: net,
      villagesDiff: s.villagesDiffTotal,
      subscribers: s.villagesSubscriberTotal,
      mainLineLeakage: mainLeak,
      villagesLoss: s.villagesLossTotal,
      combinedLoss: combined,
      villageLossPercent: s.stageLossPercent,
      mainLineLeakagePercent: safePercent(mainLeak, net),
      combinedLossPercent: safePercent(combined, net),
    );
  }

  double get totalNetUnits {
    double total = 0;
    for (var i = 0; i < stages.length; i++) {
      total += netStageUnitsAt(i);
    }
    return total;
  }

  double get totalVillagesDiff =>
      stages.fold(0.0, (sum, s) => sum + s.villagesDiffTotal);

  double get totalSubscribers =>
      stages.fold(0.0, (sum, s) => sum + s.villagesSubscriberTotal);

  double get totalVillagesLoss =>
      stages.fold(0.0, (sum, s) => sum + s.villagesLossTotal);

  double get totalMainLineLeakage => totalNetUnits - totalVillagesDiff;

  double get totalCombinedLoss => totalNetUnits - totalSubscribers;

  double get overallVillageLossPercent =>
      safePercent(totalVillagesLoss, totalVillagesDiff);

  double get overallCombinedLossPercent =>
      safePercent(totalCombinedLoss, totalNetUnits);

  double get overallMainLineLeakagePercent =>
      safePercent(totalMainLineLeakage, totalNetUnits);

  Map<String, dynamic> toJson() => {
        'id': id,
        'year': year,
        'month': month,
        'monthLabel': monthLabel,
        'savedAt': savedAt,
        'notes': notes,
        'deductionMode': deductionMode.name,
        'stages': stages.map((s) => s.toJson()).toList(),
      };

  factory MonthlyRecord.fromJson(Map<String, dynamic> json) {
    final label = (json['monthLabel'] as String?)?.trim() ?? '';
    int year = (json['year'] as num?)?.toInt() ?? 0;
    int month = (json['month'] as num?)?.toInt() ?? 0;

    if (year == 0 || month == 0) {
      final match = RegExp(r'(\d{4})[-/](\d{1,2})').firstMatch(label);
      if (match != null) {
        year = int.tryParse(match.group(1)!) ?? DateTime.now().year;
        month = int.tryParse(match.group(2)!) ?? DateTime.now().month;
      } else {
        final saved = (json['savedAt'] as String?) ?? '';
        final sm = RegExp(r'(\d{4})[-/](\d{1,2})').firstMatch(saved);
        year = sm != null
            ? (int.tryParse(sm.group(1)!) ?? DateTime.now().year)
            : DateTime.now().year;
        month = sm != null
            ? (int.tryParse(sm.group(2)!) ?? DateTime.now().month)
            : DateTime.now().month;
      }
    }
    if (month < 1 || month > 12) month = 1;

    final modeName = json['deductionMode'] as String?;
    final mode = DeductionMode.values.firstWhere(
      (m) => m.name == modeName,
      orElse: () => DeductionMode.mainDiff,
    );

    return MonthlyRecord(
      id: json['id'] as String?,
      year: year,
      month: month,
      monthLabel: label.isEmpty ? buildMonthLabel(year, month) : label,
      savedAt: (json['savedAt'] as String?) ?? todayIsoDate(),
      notes: (json['notes'] as String?) ?? '',
      deductionMode: mode,
      stages: (json['stages'] as List<dynamic>? ?? [])
          .map((e) => StageData.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class YearlyRecord {
  final String id;
  final int year;
  final String title;
  final String closedAt;
  final String notes;
  final DeductionMode deductionMode;
  final bool isLivePreview;
  final List<MonthlyRecord> months;
  final List<StageData> closingReadings;

  YearlyRecord({
    String? id,
    required this.year,
    String? title,
    required this.closedAt,
    this.notes = '',
    this.deductionMode = DeductionMode.mainDiff,
    this.isLivePreview = false,
    required List<MonthlyRecord> months,
    this.closingReadings = const [],
  })  : id = (id == null || id.isEmpty) ? makeUniqueId('yr') : id,
        title = (title == null || title.trim().isEmpty)
            ? 'سنة $year'
            : title.trim(),
        months = List<MonthlyRecord>.from(months)
          ..sort((a, b) => a.sortKey.compareTo(b.sortKey));

  int get monthsCount => months.length;

  double get totalCentralPumped =>
      months.fold(0.0, (s, m) => s + m.centralPumped);

  double get totalNetUnits => months.fold(0.0, (s, m) => s + m.totalNetUnits);

  double get totalVillagesDiff =>
      months.fold(0.0, (s, m) => s + m.totalVillagesDiff);

  double get totalSubscribers =>
      months.fold(0.0, (s, m) => s + m.totalSubscribers);

  double get totalVillagesLoss =>
      months.fold(0.0, (s, m) => s + m.totalVillagesLoss);

  double get totalMainLineLeakage =>
      months.fold(0.0, (s, m) => s + m.totalMainLineLeakage);

  double get totalCombinedLoss =>
      months.fold(0.0, (s, m) => s + m.totalCombinedLoss);

  double get overallVillageLossPercent =>
      safePercent(totalVillagesLoss, totalVillagesDiff);

  double get overallCombinedLossPercent =>
      safePercent(totalCombinedLoss, totalNetUnits);

  double get overallMainLineLeakagePercent =>
      safePercent(totalMainLineLeakage, totalNetUnits);

  double get averageMonthlyPumped =>
      months.isEmpty ? 0.0 : totalCentralPumped / months.length;

  double get averageMonthlySubscribers =>
      months.isEmpty ? 0.0 : totalSubscribers / months.length;

  MonthlyRecord? get bestMonth {
    if (months.isEmpty) return null;
    MonthlyRecord best = months.first;
    for (final m in months.skip(1)) {
      if (m.overallCombinedLossPercent < best.overallCombinedLossPercent) {
        best = m;
      }
    }
    return best;
  }

  MonthlyRecord? get worstMonth {
    if (months.isEmpty) return null;
    MonthlyRecord worst = months.first;
    for (final m in months.skip(1)) {
      if (m.overallCombinedLossPercent > worst.overallCombinedLossPercent) {
        worst = m;
      }
    }
    return worst;
  }

  List<StageAggregate> get stageAggregates {
    final map = <int, StageAggregate>{};
    for (final m in months) {
      for (var i = 0; i < m.stages.length; i++) {
        final b = m.stageBreakdown(i);
        final agg = map.putIfAbsent(
          b.stageNumber,
          () => StageAggregate(stageNumber: b.stageNumber, title: b.title),
        );
        agg.mainDiff += b.mainDiff;
        agg.netUnits += b.netUnits;
        agg.villagesDiff += b.villagesDiff;
        agg.subscribers += b.subscribers;
        agg.mainLineLeakage += b.mainLineLeakage;
        agg.villagesLoss += b.villagesLoss;
        agg.combinedLoss += b.combinedLoss;
      }
    }
    final list = map.values.toList()
      ..sort((a, b) => a.stageNumber.compareTo(b.stageNumber));
    return list;
  }

  List<VillageAggregate> get villageAggregates {
    final map = <String, VillageAggregate>{};
    for (final m in months) {
      for (final s in m.stages) {
        for (final v in s.villages) {
          final cleanName = v.name.trim();
          final key = '${s.stageNumber}|$cleanName';
          final agg = map.putIfAbsent(
            key,
            () => VillageAggregate(
              stageNumber: s.stageNumber,
              villageName: cleanName,
            ),
          );
          agg.diff += v.diff;
          agg.subscribers += v.subscriberUnits;
          agg.loss += v.loss;
          agg.monthsCount += 1;
        }
      }
    }
    final list = map.values.toList()
      ..sort((a, b) {
        final c = a.stageNumber.compareTo(b.stageNumber);
        return c != 0 ? c : a.villageName.compareTo(b.villageName);
      });
    return list;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'year': year,
        'title': title,
        'closedAt': closedAt,
        'notes': notes,
        'deductionMode': deductionMode.name,
        'months': months.map((m) => m.toJson()).toList(),
        'closingReadings': closingReadings.map((s) => s.toJson()).toList(),
      };

  factory YearlyRecord.fromJson(Map<String, dynamic> json) {
    final modeName = json['deductionMode'] as String?;
    final mode = DeductionMode.values.firstWhere(
      (m) => m.name == modeName,
      orElse: () => DeductionMode.mainDiff,
    );
    return YearlyRecord(
      id: json['id'] as String?,
      year: (json['year'] as num?)?.toInt() ?? DateTime.now().year,
      title: json['title'] as String?,
      closedAt: (json['closedAt'] as String?) ?? todayIsoDate(),
      notes: (json['notes'] as String?) ?? '',
      deductionMode: mode,
      isLivePreview: false,
      months: (json['months'] as List<dynamic>? ?? [])
          .map((e) => MonthlyRecord.fromJson(e as Map<String, dynamic>))
          .toList(),
      closingReadings: (json['closingReadings'] as List<dynamic>? ?? [])
          .map((e) => StageData.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
