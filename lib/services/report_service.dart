import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/app_models.dart';

class ReportService {
  static String _csvCell(String value) {
    final escaped = value.replaceAll('"', '""');
    return '"$escaped"';
  }

  static Future<void> _shareTempFile({
    required String fileName,
    required String content,
    required String shareText,
  }) async {
    final dir = await getTemporaryDirectory();
    final safeName = fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final file = File('${dir.path}/$safeName');
    await file.writeAsString(content, encoding: utf8);
    await Share.shareXFiles([XFile(file.path)], text: shareText);
  }

  // -------------------- Monthly Report --------------------
  static String buildMonthlyReportText(
    MonthlyRecord record, {
    required String projectName,
    required String unitLabel,
  }) {
    final sb = StringBuffer()
      ..writeln('📋 التقرير الشهري - $projectName')
      ..writeln(
        'الشهر: ${arabicMonthName(record.month)} ${record.year} (${record.monthLabel})',
      )
      ..writeln('تاريخ الحفظ: ${record.savedAt}')
      ..writeln('قاعدة الخصم: ${record.deductionMode.shortLabel}');
    if (record.notes.trim().isNotEmpty) {
      sb.writeln('ملاحظات: ${record.notes.trim()}');
    }
    sb
      ..writeln('━━━━━━━━━━━━━━━━━━━━')
      ..writeln('الملخص العام ($unitLabel):')
      ..writeln('• الضخ المركزي (عداد 1): ${fmtNum(record.centralPumped)}')
      ..writeln('• إجمالي صافي المراحل: ${fmtNum(record.totalNetUnits)}')
      ..writeln('• مجموع فروق القرى: ${fmtNum(record.totalVillagesDiff)}')
      ..writeln('• إجمالي وحدات المشتركين: ${fmtNum(record.totalSubscribers)}')
      ..writeln(
        '• فاقد الخط الرئيسي: ${fmtNum(record.totalMainLineLeakage)} (${fmtPct(record.overallMainLineLeakagePercent)})',
      )
      ..writeln(
        '• فاقد القرى: ${fmtNum(record.totalVillagesLoss)} (${fmtPct(record.overallVillageLossPercent)})',
      )
      ..writeln(
        '• الفاقد الكلي الشامل: ${fmtNum(record.totalCombinedLoss)} (${fmtPct(record.overallCombinedLossPercent)})',
      )
      ..writeln('━━━━━━━━━━━━━━━━━━━━')
      ..writeln('تفاصيل المراحل والقرى:');

    for (var i = 0; i < record.stages.length; i++) {
      final s = record.stages[i];
      final b = record.stageBreakdown(i);
      sb
        ..writeln('')
        ..writeln('${b.stageNumber}) ${b.title}')
        ..writeln(
          '   الرئيسي: ${fmtNum(b.mainPrev)} ← ${fmtNum(b.mainCurr)} | الفارق: ${fmtNum(b.mainDiff)} | المخصوم: ${fmtNum(b.deductedFromNext)} | الصافي: ${fmtNum(b.netUnits)}',
        )
        ..writeln(
          '   فاقد الخط الرئيسي: ${fmtNum(b.mainLineLeakage)} (${fmtPct(b.mainLineLeakagePercent)}) | فاقد القرى: ${fmtNum(b.villagesLoss)} (${fmtPct(b.villageLossPercent)})',
        )
        ..writeln(
          '   الفاقد الكلي للمرحلة: ${fmtNum(b.combinedLoss)} (${fmtPct(b.combinedLossPercent)})',
        );
      for (final v in s.villages) {
        sb.writeln(
          '   - ${v.name}: ${fmtNum(v.prevReading)} ← ${fmtNum(v.currReading)} | فارق ${fmtNum(v.diff)} | مشتركين ${fmtNum(v.subscriberUnits)} | فاقد ${fmtNum(v.loss)} (${fmtPct(v.lossPercent)})',
        );
      }
    }
    return sb.toString().trim();
  }

  static Future<void> shareMonthlyReportText(
    MonthlyRecord record, {
    required String projectName,
    required String unitLabel,
  }) async {
    final text = buildMonthlyReportText(
      record,
      projectName: projectName,
      unitLabel: unitLabel,
    );
    await Share.share(text, subject: 'تقرير شهر ${record.monthLabel}');
  }

  static Future<void> shareMonthlyReportCsv(
    MonthlyRecord record, {
    required String projectName,
    required String unitLabel,
  }) async {
    final sb = StringBuffer()
      ..writeln(
        '\uFEFF${_csvCell("تقرير شهري - $projectName")},${_csvCell(record.monthLabel)},${_csvCell("تاريخ الحفظ: ${record.savedAt}")},${_csvCell("الوحدة: $unitLabel")}',
      )
      ..writeln(
        'المرحلة,البند/القرية,القراءة السابقة,القراءة الحالية,الفارق,المخصوم,الصافي/المشتركين,فاقد الخط الرئيسي/القرية,الفاقد الكلي,النسبة %',
      );

    for (var i = 0; i < record.stages.length; i++) {
      final s = record.stages[i];
      final b = record.stageBreakdown(i);
      sb.writeln(
        '${_csvCell(b.title)},${_csvCell("عداد رئيسي ${b.stageNumber}")},${fmtNum(b.mainPrev)},${fmtNum(b.mainCurr)},${fmtNum(b.mainDiff)},${fmtNum(b.deductedFromNext)},${fmtNum(b.netUnits)},${fmtNum(b.mainLineLeakage)},${fmtNum(b.combinedLoss)},${fmtPct(b.combinedLossPercent)}',
      );
      for (final v in s.villages) {
        sb.writeln(
          '${_csvCell(s.title)},${_csvCell(v.name)},${fmtNum(v.prevReading)},${fmtNum(v.currReading)},${fmtNum(v.diff)},0,${fmtNum(v.subscriberUnits)},${fmtNum(v.loss)},${fmtNum(v.loss)},${fmtPct(v.lossPercent)}',
        );
      }
    }

    sb
      ..writeln('')
      ..writeln(
        'الملخص العام,الضخ المركزي (1),صافي المراحل,فروق القرى,وحدات المشتركين,فاقد الخط الرئيسي,فاقد القرى,الفاقد الكلي,نسبة فاقد القرى %,نسبة الفاقد الكلي %',
      )
      ..writeln(
        'الإجمالي,${fmtNum(record.centralPumped)},${fmtNum(record.totalNetUnits)},${fmtNum(record.totalVillagesDiff)},${fmtNum(record.totalSubscribers)},${fmtNum(record.totalMainLineLeakage)},${fmtNum(record.totalVillagesLoss)},${fmtNum(record.totalCombinedLoss)},${fmtPct(record.overallVillageLossPercent)},${fmtPct(record.overallCombinedLossPercent)}',
      );

    await _shareTempFile(
      fileName: 'monthly_${record.monthLabel}.csv',
      content: sb.toString(),
      shareText: 'التقرير الشهري CSV - شهر ${record.monthLabel}',
    );
  }

  // -------------------- Monthly Comparison --------------------
  static String buildComparisonText(
    MonthlyRecord target,
    MonthlyRecord base, {
    required String unitLabel,
  }) {
    final sb = StringBuffer()
      ..writeln('📊 مقارنة فاتورتين شهريتين ($unitLabel)')
      ..writeln('شهر ${target.monthLabel} مقابل شهر ${base.monthLabel}')
      ..writeln('━━━━━━━━━━━━━━━━━━━━')
      ..writeln(
        '• الضخ المركزي: ${fmtNum(target.centralPumped)} مقابل ${fmtNum(base.centralPumped)} (${signedNum(target.centralPumped - base.centralPumped)})',
      )
      ..writeln(
        '• المشتركين: ${fmtNum(target.totalSubscribers)} مقابل ${fmtNum(base.totalSubscribers)} (${signedNum(target.totalSubscribers - base.totalSubscribers)})',
      )
      ..writeln(
        '• فاقد القرى: ${fmtNum(target.totalVillagesLoss)} (${fmtPct(target.overallVillageLossPercent)}) مقابل ${fmtNum(base.totalVillagesLoss)} (${fmtPct(base.overallVillageLossPercent)}) | الفرق: ${signedNum(target.totalVillagesLoss - base.totalVillagesLoss)} (${signedPct(target.overallVillageLossPercent - base.overallVillageLossPercent)})',
      )
      ..writeln(
        '• الفاقد الكلي: ${fmtNum(target.totalCombinedLoss)} (${fmtPct(target.overallCombinedLossPercent)}) مقابل ${fmtNum(base.totalCombinedLoss)} (${fmtPct(base.overallCombinedLossPercent)}) | الفرق: ${signedNum(target.totalCombinedLoss - base.totalCombinedLoss)} (${signedPct(target.overallCombinedLossPercent - base.overallCombinedLossPercent)})',
      )
      ..writeln('━━━━━━━━━━━━━━━━━━━━')
      ..writeln('تفاصيل المراحل:');

    for (var i = 0; i < target.stages.length; i++) {
      final tb = target.stageBreakdown(i);
      final bb = i < base.stages.length ? base.stageBreakdown(i) : null;
      final bLoss = bb?.villagesLoss ?? 0.0;
      final bPct = bb?.villageLossPercent ?? 0.0;
      sb.writeln(
        '${tb.stageNumber}) ${tb.title}: فاقد قرى ${fmtNum(tb.villagesLoss)} (${fmtPct(tb.villageLossPercent)}) مقابل ${fmtNum(bLoss)} (${fmtPct(bPct)}) | الفرق: ${signedNum(tb.villagesLoss - bLoss)} (${signedPct(tb.villageLossPercent - bPct)})',
      );
    }
    return sb.toString().trim();
  }

  static Future<void> shareComparisonCsv(
    MonthlyRecord target,
    MonthlyRecord base,
  ) async {
    final sb = StringBuffer()
      ..writeln(
        '\uFEFFالبند,${target.monthLabel},${base.monthLabel},الفرق,فرق النسبة %',
      )
      ..writeln(
        '"الضخ المركزي (1)",${fmtNum(target.centralPumped)},${fmtNum(base.centralPumped)},${signedNum(target.centralPumped - base.centralPumped)},',
      )
      ..writeln(
        '"إجمالي وحدات المشتركين",${fmtNum(target.totalSubscribers)},${fmtNum(base.totalSubscribers)},${signedNum(target.totalSubscribers - base.totalSubscribers)},',
      )
      ..writeln(
        '"فاقد الخط الرئيسي",${fmtNum(target.totalMainLineLeakage)},${fmtNum(base.totalMainLineLeakage)},${signedNum(target.totalMainLineLeakage - base.totalMainLineLeakage)},${signedPct(target.overallMainLineLeakagePercent - base.overallMainLineLeakagePercent)}',
      )
      ..writeln(
        '"فاقد القرى",${fmtNum(target.totalVillagesLoss)},${fmtNum(base.totalVillagesLoss)},${signedNum(target.totalVillagesLoss - base.totalVillagesLoss)},${signedPct(target.overallVillageLossPercent - base.overallVillageLossPercent)}',
      )
      ..writeln(
        '"الفاقد الكلي",${fmtNum(target.totalCombinedLoss)},${fmtNum(base.totalCombinedLoss)},${signedNum(target.totalCombinedLoss - base.totalCombinedLoss)},${signedPct(target.overallCombinedLossPercent - base.overallCombinedLossPercent)}',
      )
      ..writeln('')
      ..writeln(
        'المرحلة,فارق رئيسي (${target.monthLabel}),فارق رئيسي (${base.monthLabel}),فاقد قرى (${target.monthLabel}),فاقد قرى (${base.monthLabel}),فرق الفاقد,فرق النسبة %',
      );

    for (var i = 0; i < target.stages.length; i++) {
      final tb = target.stageBreakdown(i);
      final bb = i < base.stages.length ? base.stageBreakdown(i) : null;
      sb.writeln(
        '${_csvCell(tb.title)},${fmtNum(tb.mainDiff)},${fmtNum(bb?.mainDiff ?? 0)},${fmtNum(tb.villagesLoss)},${fmtNum(bb?.villagesLoss ?? 0)},${signedNum(tb.villagesLoss - (bb?.villagesLoss ?? 0))},${signedPct(tb.villageLossPercent - (bb?.villageLossPercent ?? 0))}',
      );
    }

    await _shareTempFile(
      fileName: 'compare_${target.monthLabel}_vs_${base.monthLabel}.csv',
      content: sb.toString(),
      shareText: 'مقارنة شهري ${target.monthLabel} و${base.monthLabel} (CSV)',
    );
  }

  // -------------------- Yearly Report --------------------
  static String buildYearlyReportText(
    YearlyRecord record, {
    required String projectName,
    required String unitLabel,
  }) {
    final best = record.bestMonth;
    final worst = record.worstMonth;
    final sb = StringBuffer()
      ..writeln('📅 التقرير السنوي - $projectName')
      ..writeln('السنة: ${record.year} (${record.title})')
      ..writeln('عدد الأشهر المسجلة: ${record.monthsCount}')
      ..writeln('تاريخ الإعداد/الإقفال: ${record.closedAt}');
    if (record.notes.trim().isNotEmpty) {
      sb.writeln('ملاحظات: ${record.notes.trim()}');
    }
    sb
      ..writeln('━━━━━━━━━━━━━━━━━━━━')
      ..writeln('الإجماليات السنوية ($unitLabel):')
      ..writeln('• إجمالي الضخ المركزي (1): ${fmtNum(record.totalCentralPumped)}')
      ..writeln('• إجمالي صافي المراحل: ${fmtNum(record.totalNetUnits)}')
      ..writeln('• إجمالي فروق القرى: ${fmtNum(record.totalVillagesDiff)}')
      ..writeln('• إجمالي وحدات المشتركين: ${fmtNum(record.totalSubscribers)}')
      ..writeln(
        '• إجمالي فاقد الخط الرئيسي: ${fmtNum(record.totalMainLineLeakage)} (${fmtPct(record.overallMainLineLeakagePercent)})',
      )
      ..writeln(
        '• إجمالي فاقد القرى: ${fmtNum(record.totalVillagesLoss)} (${fmtPct(record.overallVillageLossPercent)})',
      )
      ..writeln(
        '• إجمالي الفاقد الكلي: ${fmtNum(record.totalCombinedLoss)} (${fmtPct(record.overallCombinedLossPercent)})',
      )
      ..writeln('• متوسط الضخ الشهري: ${fmtNum(record.averageMonthlyPumped)}')
      ..writeln(
        '• متوسط المشتركين الشهري: ${fmtNum(record.averageMonthlySubscribers)}',
      );
    if (best != null && worst != null) {
      sb
        ..writeln(
          '• أفضل شهر (أقل نسبة فاقد كلي): ${best.monthLabel} (${fmtPct(best.overallCombinedLossPercent)})',
        )
        ..writeln(
          '• أعلى شهر في الفاقد الكلي: ${worst.monthLabel} (${fmtPct(worst.overallCombinedLossPercent)})',
        );
    }

    sb
      ..writeln('━━━━━━━━━━━━━━━━━━━━')
      ..writeln('ملخص الأشهر:');
    for (final m in record.months) {
      sb.writeln(
        '• ${m.monthLabel}: ضخ ${fmtNum(m.centralPumped)} | مشتركين ${fmtNum(m.totalSubscribers)} | فاقد كلي ${fmtNum(m.totalCombinedLoss)} (${fmtPct(m.overallCombinedLossPercent)})',
      );
    }

    sb
      ..writeln('━━━━━━━━━━━━━━━━━━━━')
      ..writeln('إجماليات المراحل:');
    for (final st in record.stageAggregates) {
      sb.writeln(
        '${st.stageNumber}) ${st.title}: صافي ${fmtNum(st.netUnits)} | مشتركين ${fmtNum(st.subscribers)} | فاقد خط رئيسي ${fmtNum(st.mainLineLeakage)} | فاقد قرى ${fmtNum(st.villagesLoss)} (${fmtPct(st.villageLossPercent)})',
      );
    }

    sb
      ..writeln('━━━━━━━━━━━━━━━━━━━━')
      ..writeln('إجماليات القرى خلال السنة:');
    for (final vg in record.villageAggregates) {
      sb.writeln(
        '- [م${vg.stageNumber}] ${vg.villageName} (${vg.monthsCount} شهر): فارق ${fmtNum(vg.diff)} | مشتركين ${fmtNum(vg.subscribers)} | فاقد ${fmtNum(vg.loss)} (${fmtPct(vg.lossPercent)})',
      );
    }
    return sb.toString().trim();
  }

  static Future<void> shareYearlyReportText(
    YearlyRecord record, {
    required String projectName,
    required String unitLabel,
  }) async {
    final text = buildYearlyReportText(
      record,
      projectName: projectName,
      unitLabel: unitLabel,
    );
    await Share.share(text, subject: 'التقرير السنوي ${record.year}');
  }

  static Future<void> shareYearlyReportCsv(
    YearlyRecord record, {
    required String projectName,
    required String unitLabel,
  }) async {
    final sb = StringBuffer()
      ..writeln(
        '\uFEFF${_csvCell("التقرير السنوي - $projectName")},${record.year},${_csvCell("عدد الأشهر: ${record.monthsCount}")},${_csvCell("الوحدة: $unitLabel")}',
      )
      ..writeln(
        'إجمالي الضخ المركزي,صافي المراحل,فروق القرى,وحدات المشتركين,فاقد الخط الرئيسي,فاقد القرى,الفاقد الكلي,نسبة فاقد القرى %,نسبة الفاقد الكلي %',
      )
      ..writeln(
        '${fmtNum(record.totalCentralPumped)},${fmtNum(record.totalNetUnits)},${fmtNum(record.totalVillagesDiff)},${fmtNum(record.totalSubscribers)},${fmtNum(record.totalMainLineLeakage)},${fmtNum(record.totalVillagesLoss)},${fmtNum(record.totalCombinedLoss)},${fmtPct(record.overallVillageLossPercent)},${fmtPct(record.overallCombinedLossPercent)}',
      )
      ..writeln('')
      ..writeln('--- تفصيل الأشهر ---')
      ..writeln(
        'الشهر,الضخ المركزي (1),صافي المراحل,فروق القرى,المشتركين,فاقد الخط الرئيسي,فاقد القرى,الفاقد الكلي,نسبة الفاقد الكلي %',
      );

    for (final m in record.months) {
      sb.writeln(
        '${_csvCell(m.monthLabel)},${fmtNum(m.centralPumped)},${fmtNum(m.totalNetUnits)},${fmtNum(m.totalVillagesDiff)},${fmtNum(m.totalSubscribers)},${fmtNum(m.totalMainLineLeakage)},${fmtNum(m.totalVillagesLoss)},${fmtNum(m.totalCombinedLoss)},${fmtPct(m.overallCombinedLossPercent)}',
      );
    }

    sb
      ..writeln('')
      ..writeln('--- إجماليات المراحل ---')
      ..writeln(
        'المرحلة,مجموع الفروق الرئيسية,الصافي,فروق القرى,المشتركين,فاقد الخط الرئيسي,فاقد القرى,الفاقد الكلي,نسبة فاقد القرى %,نسبة الفاقد الكلي %',
      );
    for (final st in record.stageAggregates) {
      sb.writeln(
        '${_csvCell(st.title)},${fmtNum(st.mainDiff)},${fmtNum(st.netUnits)},${fmtNum(st.villagesDiff)},${fmtNum(st.subscribers)},${fmtNum(st.mainLineLeakage)},${fmtNum(st.villagesLoss)},${fmtNum(st.combinedLoss)},${fmtPct(st.villageLossPercent)},${fmtPct(st.combinedLossPercent)}',
      );
    }

    sb
      ..writeln('')
      ..writeln('--- إجماليات القرى ---')
      ..writeln('المرحلة,القرية,عدد الأشهر,الفارق,المشتركين,الفاقد,نسبة الفاقد %');
    for (final vg in record.villageAggregates) {
      sb.writeln(
        '${vg.stageNumber},${_csvCell(vg.villageName)},${vg.monthsCount},${fmtNum(vg.diff)},${fmtNum(vg.subscribers)},${fmtNum(vg.loss)},${fmtPct(vg.lossPercent)}',
      );
    }

    await _shareTempFile(
      fileName: 'yearly_report_${record.year}.csv',
      content: sb.toString(),
      shareText: 'التقرير السنوي CSV لسنة ${record.year}',
    );
  }

  static String buildYearlyComparisonText(
    YearlyRecord target,
    YearlyRecord base, {
    required String unitLabel,
  }) {
    final sb = StringBuffer()
      ..writeln('📈 مقارنة سنوية ($unitLabel)')
      ..writeln('سنة ${target.year} مقابل سنة ${base.year}')
      ..writeln('━━━━━━━━━━━━━━━━━━━━')
      ..writeln(
        '• الأشهر المسجلة: ${target.monthsCount} مقابل ${base.monthsCount}',
      )
      ..writeln(
        '• الضخ المركزي: ${fmtNum(target.totalCentralPumped)} مقابل ${fmtNum(base.totalCentralPumped)} (${signedNum(target.totalCentralPumped - base.totalCentralPumped)})',
      )
      ..writeln(
        '• المشتركين: ${fmtNum(target.totalSubscribers)} مقابل ${fmtNum(base.totalSubscribers)} (${signedNum(target.totalSubscribers - base.totalSubscribers)})',
      )
      ..writeln(
        '• فاقد القرى: ${fmtNum(target.totalVillagesLoss)} (${fmtPct(target.overallVillageLossPercent)}) مقابل ${fmtNum(base.totalVillagesLoss)} (${fmtPct(base.overallVillageLossPercent)}) | الفرق: ${signedNum(target.totalVillagesLoss - base.totalVillagesLoss)} (${signedPct(target.overallVillageLossPercent - base.overallVillageLossPercent)})',
      )
      ..writeln(
        '• الفاقد الكلي: ${fmtNum(target.totalCombinedLoss)} (${fmtPct(target.overallCombinedLossPercent)}) مقابل ${fmtNum(base.totalCombinedLoss)} (${fmtPct(base.overallCombinedLossPercent)}) | الفرق: ${signedNum(target.totalCombinedLoss - base.totalCombinedLoss)} (${signedPct(target.overallCombinedLossPercent - base.overallCombinedLossPercent)})',
      );
    return sb.toString().trim();
  }

  // -------------------- JSON Backup --------------------
  static Future<void> shareJsonBackup(String jsonContent) async {
    await _shareTempFile(
      fileName: 'count_counters_backup_${todayIsoDate()}.json',
      content: jsonContent,
      shareText: 'نسخة احتياطية كاملة لتطبيق حساب العدادات (JSON)',
    );
  }
}
