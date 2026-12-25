import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/app_models.dart';
import '../services/report_service.dart';
import '../widgets/loss_progress_bar.dart';
import '../widgets/metric_widgets.dart';

class MonthlyReportSheet extends StatelessWidget {
  final MonthlyRecord record;
  final String projectName;
  final String unitLabel;
  final double threshold;

  const MonthlyReportSheet({
    super.key,
    required this.record,
    required this.projectName,
    required this.unitLabel,
    required this.threshold,
  });

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.9,
        minChildSize: 0.5,
        maxChildSize: 0.96,
        builder: (_, controller) => Padding(
          padding: const EdgeInsets.all(14),
          child: ListView(
            controller: controller,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'التقرير الشهري - ${arabicMonthName(record.month)} ${record.year}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '${record.monthLabel} | تاريخ الحفظ: ${record.savedAt} | ${record.deductionMode.shortLabel}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'نسخ النص',
                    icon: const Icon(Icons.copy),
                    onPressed: () async {
                      final txt = ReportService.buildMonthlyReportText(
                        record,
                        projectName: projectName,
                        unitLabel: unitLabel,
                      );
                      await Clipboard.setData(ClipboardData(text: txt));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('تم نسخ التقرير الشهري')),
                        );
                      }
                    },
                  ),
                  IconButton(
                    tooltip: 'مشاركة نص',
                    icon: const Icon(Icons.share),
                    onPressed: () => ReportService.shareMonthlyReportText(
                      record,
                      projectName: projectName,
                      unitLabel: unitLabel,
                    ),
                  ),
                  IconButton(
                    tooltip: 'تصدير CSV',
                    icon: const Icon(Icons.file_download),
                    onPressed: () => ReportService.shareMonthlyReportCsv(
                      record,
                      projectName: projectName,
                      unitLabel: unitLabel,
                    ),
                  ),
                ],
              ),
              if (record.notes.trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: Text('ملاحظات: ${record.notes}'),
                ),
              ],
              const SizedBox(height: 12),
              Card(
                color: const Color(0xFFF0F9FF),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'الملخص التنفيذي ($unitLabel)',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          MetricTile(
                            label: 'الضخ المركزي (1)',
                            value: fmtNum(record.centralPumped),
                          ),
                          MetricTile(
                            label: 'صافي المراحل',
                            value: fmtNum(record.totalNetUnits),
                          ),
                          MetricTile(
                            label: 'مجموع فروق القرى',
                            value: fmtNum(record.totalVillagesDiff),
                          ),
                          MetricTile(
                            label: 'وحدات المشتركين',
                            value: fmtNum(record.totalSubscribers),
                            color: const Color(0xFF0F766E),
                          ),
                          MetricTile(
                            label: 'فاقد الخط الرئيسي',
                            value:
                                '${fmtNum(record.totalMainLineLeakage)} (${fmtPct(record.overallMainLineLeakagePercent)})',
                            color: const Color(0xFFB45309),
                          ),
                          MetricTile(
                            label: 'فاقد القرى',
                            value:
                                '${fmtNum(record.totalVillagesLoss)} (${fmtPct(record.overallVillageLossPercent)})',
                            color: record.overallVillageLossPercent > threshold
                                ? const Color(0xFFB91C1C)
                                : const Color(0xFF0F766E),
                          ),
                          MetricTile(
                            label: 'الفاقد الكلي الشامل',
                            value:
                                '${fmtNum(record.totalCombinedLoss)} (${fmtPct(record.overallCombinedLossPercent)})',
                            color: record.overallCombinedLossPercent > threshold
                                ? const Color(0xFFB91C1C)
                                : const Color(0xFF0E7490),
                            bgColor: Colors.white,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      LossProgressBar(
                        lossPercent: record.overallVillageLossPercent,
                        thresholdPercent: threshold,
                        label: 'نسبة فاقد القرى',
                      ),
                      const SizedBox(height: 8),
                      LossProgressBar(
                        lossPercent: record.overallCombinedLossPercent,
                        thresholdPercent: threshold,
                        label: 'نسبة الفاقد الكلي (من الصافي حتى المشتركين)',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              ...List.generate(record.stages.length, (i) {
                final s = record.stages[i];
                final b = record.stageBreakdown(i);
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          b.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'العداد الرئيسي: ${fmtNum(b.mainPrev)} ← ${fmtNum(b.mainCurr)} | الفارق: ${fmtNum(b.mainDiff)} | المخصوم: ${fmtNum(b.deductedFromNext)} | الصافي: ${fmtNum(b.netUnits)}',
                          style: const TextStyle(fontSize: 12),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            MetricTile(
                              label: 'فاقد الخط الرئيسي',
                              value:
                                  '${fmtNum(b.mainLineLeakage)} (${fmtPct(b.mainLineLeakagePercent)})',
                              color: const Color(0xFFB45309),
                            ),
                            MetricTile(
                              label: 'فاقد القرى',
                              value:
                                  '${fmtNum(b.villagesLoss)} (${fmtPct(b.villageLossPercent)})',
                            ),
                            MetricTile(
                              label: 'الفاقد الكلي للمرحلة',
                              value:
                                  '${fmtNum(b.combinedLoss)} (${fmtPct(b.combinedLossPercent)})',
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        LossProgressBar(
                          lossPercent: b.villageLossPercent,
                          thresholdPercent: threshold,
                          label: 'نسبة فاقد قرى المرحلة ${b.stageNumber}',
                        ),
                        if (s.villages.isNotEmpty) ...[
                          const Divider(height: 18),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: DataTable(
                              columnSpacing: 14,
                              headingRowHeight: 36,
                              dataRowMinHeight: 34,
                              dataRowMaxHeight: 42,
                              columns: const [
                                DataColumn(label: Text('القرية')),
                                DataColumn(label: Text('السابقة')),
                                DataColumn(label: Text('الحالية')),
                                DataColumn(label: Text('الفارق')),
                                DataColumn(label: Text('المشتركين')),
                                DataColumn(label: Text('الفاقد')),
                                DataColumn(label: Text('النسبة')),
                              ],
                              rows: s.villages.map((v) {
                                final over = v.lossPercent > threshold;
                                return DataRow(
                                  cells: [
                                    DataCell(Text(v.name)),
                                    DataCell(Text(fmtNum(v.prevReading))),
                                    DataCell(Text(fmtNum(v.currReading))),
                                    DataCell(Text(fmtNum(v.diff))),
                                    DataCell(Text(fmtNum(v.subscriberUnits))),
                                    DataCell(
                                      Text(
                                        fmtNum(v.loss),
                                        style: TextStyle(
                                          color: over
                                              ? const Color(0xFFB91C1C)
                                              : null,
                                          fontWeight:
                                              over ? FontWeight.bold : null,
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      Text(
                                        fmtPct(v.lossPercent),
                                        style: TextStyle(
                                          color: over
                                              ? const Color(0xFFB91C1C)
                                              : null,
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              }).toList(),
                            ),
                          ),
                        ],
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
