import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../models/app_models.dart';
import '../services/report_service.dart';
import '../widgets/loss_progress_bar.dart';

class CompareRecordsSheet extends StatefulWidget {
  final List<MonthlyRecord> history;
  final double lossAlertThreshold;
  final String unitLabel;

  const CompareRecordsSheet({
    super.key,
    required this.history,
    required this.lossAlertThreshold,
    required this.unitLabel,
  });

  @override
  State<CompareRecordsSheet> createState() => _CompareRecordsSheetState();
}

class _CompareRecordsSheetState extends State<CompareRecordsSheet> {
  late String _targetId;
  late String _baseId;

  @override
  void initState() {
    super.initState();
    _targetId = widget.history.first.id;
    _baseId = widget.history.length > 1
        ? widget.history[1].id
        : widget.history.first.id;
  }

  MonthlyRecord _recordById(String id) => widget.history.firstWhere(
        (r) => r.id == id,
        orElse: () => widget.history.first,
      );

  @override
  Widget build(BuildContext context) {
    final target = _recordById(_targetId);
    final base = _recordById(_baseId);

    final lossDelta = target.totalVillagesLoss - base.totalVillagesLoss;
    final pctDelta =
        target.overallVillageLossPercent - base.overallVillageLossPercent;
    final combinedDelta = target.totalCombinedLoss - base.totalCombinedLoss;
    final combinedPctDelta =
        target.overallCombinedLossPercent - base.overallCombinedLossPercent;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.88,
        minChildSize: 0.5,
        maxChildSize: 0.96,
        builder: (_, controller) => Padding(
          padding: const EdgeInsets.all(14),
          child: ListView(
            controller: controller,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'مقارنة بين فاتورتين شهريتين',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'نسخ الملخص',
                    icon: const Icon(Icons.copy),
                    onPressed: () async {
                      final text = ReportService.buildComparisonText(
                        target,
                        base,
                        unitLabel: widget.unitLabel,
                      );
                      await Clipboard.setData(ClipboardData(text: text));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('تم نسخ ملخص المقارنة')),
                        );
                      }
                    },
                  ),
                  IconButton(
                    tooltip: 'مشاركة نص الملخص',
                    icon: const Icon(Icons.share),
                    onPressed: () => Share.share(
                      ReportService.buildComparisonText(
                        target,
                        base,
                        unitLabel: widget.unitLabel,
                      ),
                      subject:
                          'مقارنة ${target.monthLabel} مقابل ${base.monthLabel}',
                    ),
                  ),
                  IconButton(
                    tooltip: 'تصدير CSV',
                    icon: const Icon(Icons.file_download),
                    onPressed: () =>
                        ReportService.shareComparisonCsv(target, base),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _targetId,
                      decoration: const InputDecoration(
                        labelText: 'الشهر المقارَن',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: widget.history
                          .map(
                            (r) => DropdownMenuItem(
                              value: r.id,
                              child: Text('شهر ${r.monthLabel}'),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _targetId = v);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _baseId,
                      decoration: const InputDecoration(
                        labelText: 'الأساس / السابق',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: widget.history
                          .map(
                            (r) => DropdownMenuItem(
                              value: r.id,
                              child: Text('شهر ${r.monthLabel}'),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _baseId = v);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Card(
                color: const Color(0xFFF0F9FF),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'الملخص العام للمقارنة',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'فرق الضخ المركزي: ${signedNum(target.centralPumped - base.centralPumped)}  |  فرق المشتركين: ${signedNum(target.totalSubscribers - base.totalSubscribers)}',
                      ),
                      Text(
                        'فرق فاقد القرى: ${signedNum(lossDelta)} (${signedPct(pctDelta)})',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: lossDelta > 0
                              ? const Color(0xFFB91C1C)
                              : const Color(0xFF0F766E),
                        ),
                      ),
                      Text(
                        'فرق الفاقد الكلي: ${signedNum(combinedDelta)} (${signedPct(combinedPctDelta)})',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: combinedDelta > 0
                              ? const Color(0xFFB91C1C)
                              : const Color(0xFF0F766E),
                        ),
                      ),
                      const SizedBox(height: 10),
                      LossProgressBar(
                        lossPercent: target.overallVillageLossPercent,
                        thresholdPercent: widget.lossAlertThreshold,
                        label: 'فاقد القرى - شهر ${target.monthLabel}',
                      ),
                      const SizedBox(height: 8),
                      LossProgressBar(
                        lossPercent: base.overallVillageLossPercent,
                        thresholdPercent: widget.lossAlertThreshold,
                        label: 'فاقد القرى - شهر ${base.monthLabel}',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              ...List.generate(target.stages.length, (i) {
                final tb = target.stageBreakdown(i);
                final bb = i < base.stages.length ? base.stageBreakdown(i) : null;
                final bLoss = bb?.villagesLoss ?? 0.0;
                final bPct = bb?.villageLossPercent ?? 0.0;
                final sDelta = tb.villagesLoss - bLoss;
                final sPctDelta = tb.villageLossPercent - bPct;
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tb.title,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'الفارق الرئيسي: ${fmtNum(tb.mainDiff)} مقابل ${fmtNum(bb?.mainDiff ?? 0)} (${signedNum(tb.mainDiff - (bb?.mainDiff ?? 0))})',
                        ),
                        Text(
                          'فاقد القرى: ${fmtNum(tb.villagesLoss)} (${fmtPct(tb.villageLossPercent)}) مقابل ${fmtNum(bLoss)} (${fmtPct(bPct)})',
                        ),
                        Text(
                          'فرق الفاقد: ${signedNum(sDelta)}  |  فرق النسبة: ${signedPct(sPctDelta)}',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: sDelta > 0
                                ? const Color(0xFFB91C1C)
                                : const Color(0xFF0F766E),
                          ),
                        ),
                        const SizedBox(height: 8),
                        LossProgressBar(
                          lossPercent: tb.villageLossPercent,
                          thresholdPercent: widget.lossAlertThreshold,
                          label: 'نسبة المرحلة - شهر ${target.monthLabel}',
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}

class CompareYearsSheet extends StatefulWidget {
  final List<YearlyRecord> years;
  final double threshold;
  final String unitLabel;

  const CompareYearsSheet({
    super.key,
    required this.years,
    required this.threshold,
    required this.unitLabel,
  });

  @override
  State<CompareYearsSheet> createState() => _CompareYearsSheetState();
}

class _CompareYearsSheetState extends State<CompareYearsSheet> {
  late String _targetId;
  late String _baseId;

  @override
  void initState() {
    super.initState();
    _targetId = widget.years.first.id;
    _baseId = widget.years.length > 1 ? widget.years[1].id : widget.years.first.id;
  }

  YearlyRecord _byId(String id) =>
      widget.years.firstWhere((y) => y.id == id, orElse: () => widget.years.first);

  @override
  Widget build(BuildContext context) {
    final target = _byId(_targetId);
    final base = _byId(_baseId);
    final summary = ReportService.buildYearlyComparisonText(
      target,
      base,
      unitLabel: widget.unitLabel,
    );

    return Directionality(
      textDirection: TextDirection.rtl,
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        builder: (_, ctrl) => Padding(
          padding: const EdgeInsets.all(14),
          child: ListView(
            controller: ctrl,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'مقارنة سنتين',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(
                    tooltip: 'نسخ المقارنة',
                    icon: const Icon(Icons.copy),
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: summary));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('تم نسخ المقارنة السنوية')),
                        );
                      }
                    },
                  ),
                  IconButton(
                    tooltip: 'مشاركة',
                    icon: const Icon(Icons.share),
                    onPressed: () => Share.share(
                      summary,
                      subject: 'مقارنة سنة ${target.year} و${base.year}',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _targetId,
                      decoration: const InputDecoration(
                        labelText: 'السنة المقارَنة',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: widget.years
                          .map(
                            (y) => DropdownMenuItem(
                              value: y.id,
                              child: Text(
                                '${y.year}${y.isLivePreview ? " (نشطة)" : ""}',
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _targetId = v);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _baseId,
                      decoration: const InputDecoration(
                        labelText: 'السنة الأساس',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: widget.years
                          .map(
                            (y) => DropdownMenuItem(
                              value: y.id,
                              child: Text(
                                '${y.year}${y.isLivePreview ? " (نشطة)" : ""}',
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _baseId = v);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Card(
                color: const Color(0xFFF0F9FF),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(summary),
                      const SizedBox(height: 12),
                      LossProgressBar(
                        lossPercent: target.overallCombinedLossPercent,
                        thresholdPercent: widget.threshold,
                        label: 'نسبة الفاقد الكلي - ${target.year}',
                      ),
                      const SizedBox(height: 8),
                      LossProgressBar(
                        lossPercent: base.overallCombinedLossPercent,
                        thresholdPercent: widget.threshold,
                        label: 'نسبة الفاقد الكلي - ${base.year}',
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
