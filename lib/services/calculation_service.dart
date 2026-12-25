import '../models/app_models.dart';

class CalculationService {
  static double deductedFromNext(
    List<StageData> stages,
    int index,
    DeductionMode mode,
  ) {
    if (mode == DeductionMode.none || index + 1 >= stages.length) {
      return 0.0;
    }
    final next = stages[index + 1];
    return mode == DeductionMode.villagesDiff
        ? next.villagesDiffTotal
        : next.mainDiff;
  }

  static double netStageUnits(
    List<StageData> stages,
    int index,
    DeductionMode mode,
  ) {
    return stages[index].mainDiff - deductedFromNext(stages, index, mode);
  }

  static StageCalcBreakdown stageBreakdown(
    List<StageData> stages,
    int index,
    DeductionMode mode,
  ) {
    final s = stages[index];
    final deducted = deductedFromNext(stages, index, mode);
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

  /// Creates a rolled-over copy of stages:
  /// mainPrev = mainCurr, v.prevReading = v.currReading, v.subscriberUnits = 0.
  /// Current readings stay equal to previous so diffs cleanly start at 0.00.
  static List<StageData> rollReadingsForward(List<StageData> stages) {
    return stages.map((stage) {
      final newPrev = stage.mainCurr;
      return StageData(
        stageNumber: stage.stageNumber,
        title: stage.title,
        mainPrev: newPrev,
        mainCurr: newPrev,
        villages: stage.villages
            .map(
              (v) => VillageMeter(
                id: v.id,
                name: v.name,
                prevReading: v.currReading,
                currReading: v.currReading,
                subscriberUnits: 0.0,
              ),
            )
            .toList(),
      );
    }).toList();
  }

  static (int year, int month) nextPeriod(int year, int month) {
    if (month >= 12) return (year + 1, 1);
    return (year, month + 1);
  }

  static List<StageData> defaultStages(AppSettings settings) => [
        StageData(
          stageNumber: 1,
          title: settings.stageTitles[0],
          villages: [VillageMeter(name: 'قرية الظاهر')],
        ),
        StageData(
          stageNumber: 2,
          title: settings.stageTitles[1],
          villages: [VillageMeter(name: 'قرية الصوافي')],
        ),
        StageData(
          stageNumber: 3,
          title: settings.stageTitles[2],
          villages: [
            VillageMeter(name: 'قرية النجد'),
            VillageMeter(name: 'قرية الحجفة'),
          ],
        ),
      ];

  static MonthlyRecord buildMonthlySnapshot({
    required List<StageData> stages,
    required int year,
    required int month,
    required DeductionMode mode,
    String notes = '',
  }) {
    return MonthlyRecord(
      year: year,
      month: month,
      monthLabel: buildMonthLabel(year, month),
      savedAt: todayIsoDate(),
      notes: notes.trim(),
      deductionMode: mode,
      stages: stages.map((s) => s.copyWith()).toList(),
    );
  }

  static YearlyRecord buildLiveYearSummary({
    required int year,
    required List<MonthlyRecord> allHistory,
    required DeductionMode mode,
  }) {
    final months = allHistory.where((r) => r.year == year).toList()
      ..sort((a, b) => a.sortKey.compareTo(b.sortKey));
    return YearlyRecord(
      id: 'live_$year',
      year: year,
      title: 'ملخص سنة $year (نشطة)',
      closedAt: todayIsoDate(),
      deductionMode: mode,
      isLivePreview: true,
      months: months,
    );
  }

  static YearlyRecord closeYearArchive({
    required int year,
    required List<MonthlyRecord> yearMonths,
    required List<StageData> closingStages,
    required DeductionMode mode,
    String notes = '',
  }) {
    return YearlyRecord(
      year: year,
      title: 'إقفال سنة $year',
      closedAt: todayIsoDate(),
      notes: notes.trim(),
      deductionMode: mode,
      isLivePreview: false,
      months: yearMonths.map((m) => MonthlyRecord.fromJson(m.toJson())).toList(),
      closingReadings: closingStages.map((s) => s.copyWith()).toList(),
    );
  }
}
