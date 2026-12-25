import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/app_models.dart';
import '../services/report_service.dart';
import '../widgets/loss_progress_bar.dart';
import '../widgets/metric_widgets.dart';

class YearlyReportSheet extends StatelessWidget {
  final YearlyRecord record;
  final String projectName;
  final String unitLabel;
  final double threshold;

  const YearlyReportSheet({
    super.key,
    required this.record,
    required this.projectName,
    required this.unitLabel,
    required this.threshold,
  });

  @override
  Widget build(BuildContext context) {
    final best = record.bestMonth;
    final worst = record.worstMonth;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.92,
        minChildSize: 0.5,
        maxChildSize: 0.97,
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
                          'التقرير السنوي - ${record.title}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'الأشهر: ${record.monthsCount} | ${record.isLivePreview ? "معاينة نشطة" : "مقفلة بتاريخ ${record.closedAt}"}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'نسخ التقرير',
                    icon: const Icon(Icons.copy),
                    onPressed: () async {
                      final txt = ReportService.buildYearlyReportText(
                        record,
                        projectName: projectName,
                        unitLabel: unitLabel,
                      );
                      await Clipboard.setData(ClipboardData(text: txt));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('تم نسخ التقرير السنوي')),
                        );
                      }
                    },
                  ),
                  IconButton(
                    tooltip: 'مشاركة نص',
                    icon: const Icon(Icons.share),
                    onPressed: () => ReportService.shareYearlyReportText(
                      record,
                      projectName: projectName,
                      unitLabel: unitLabel,
                    ),
                  ),
                  IconButton(
                    tooltip: 'تصدير CSV',
                    icon: const Icon(Icons.file_download),
                    onPressed: () => ReportService.shareYearlyReportCsv(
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
                  child: Text('ملاحظات الإقفال: ${record.notes}'),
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
                        'الملخص السنوي ($unitLabel)',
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
                            label: 'إجمالي الضخ المركزي',
                            value: fmtNum(record.totalCentralPumped),
                          ),
                          MetricTile(
                            label: 'إجمالي المشتركين',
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
                          MetricTile(
                            label: 'متوسط الضخ الشهري',
                            value: fmtNum(record.averageMonthlyPumped),
                          ),
                        ],
                      ),
                      if (best != null && worst != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          'أفضل شهر: ${best.monthLabel} (${fmtPct(best.overallCombinedLossPercent)})  |  الأعلى فاقداً: ${worst.monthLabel} (${fmtPct(worst.overallCombinedLossPercent)})',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      LossProgressBar(
                        lossPercent: record.overallVillageLossPercent,
                        thresholdPercent: threshold,
                        label: 'نسبة فاقد القرى السنوية',
                      ),
                      const SizedBox(height: 8),
                      LossProgressBar(
                        lossPercent: record.overallCombinedLossPercent,
                        thresholdPercent: threshold,
                        label: 'نسبة الفاقد الكلي السنوية',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'جدول الأشهر خلال السنة',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          columnSpacing: 14,
                          headingRowHeight: 36,
                          dataRowMinHeight: 34,
                          dataRowMaxHeight: 42,
                          columns: const [
                            DataColumn(label: Text('الشهر')),
                            DataColumn(label: Text('الضخ (1)')),
                            DataColumn(label: Text('فروق القرى')),
                            DataColumn(label: Text('المشتركين')),
                            DataColumn(label: Text('فاقد الخط')),
                            DataColumn(label: Text('فاقد القرى')),
                            DataColumn(label: Text('الفاقد الكلي')),
                            DataColumn(label: Text('النسبة')),
                          ],
                          rows: record.months
                              .map(
                                (m) => DataRow(
                                  cells: [
                                    DataCell(Text(m.monthLabel)),
                                    DataCell(Text(fmtNum(m.centralPumped))),
                                    DataCell(Text(fmtNum(m.totalVillagesDiff))),
                                    DataCell(Text(fmtNum(m.totalSubscribers))),
                                    DataCell(
                                      Text(fmtNum(m.totalMainLineLeakage)),
                                    ),
                                    DataCell(Text(fmtNum(m.totalVillagesLoss))),
                                    DataCell(Text(fmtNum(m.totalCombinedLoss))),
                                    DataCell(
                                      Text(fmtPct(m.overallCombinedLossPercent)),
                                    ),
                                  ],
                                ),
                              )
                              .toList(),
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
                        'إجماليات المراحل السنوية',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      ...record.stageAggregates.map(
                        (st) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${st.stageNumber}) ${st.title}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                'الصافي: ${fmtNum(st.netUnits)} | المشتركين: ${fmtNum(st.subscribers)} | فاقد خط رئيسي: ${fmtNum(st.mainLineLeakage)} | فاقد قرى: ${fmtNum(st.villagesLoss)} (${fmtPct(st.villageLossPercent)})',
                                style: const TextStyle(fontSize: 12),
                              ),
                              const SizedBox(height: 4),
                              LossProgressBar(
                                lossPercent: st.combinedLossPercent,
                                thresholdPercent: threshold,
                                label: 'الفاقد الكلي للمرحلة ${st.stageNumber}',
                              ),
                            ],
                          ),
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
                        'إجماليات القرى السنوية',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          columnSpacing: 14,
                          headingRowHeight: 36,
                          dataRowMinHeight: 34,
                          dataRowMaxHeight: 42,
                          columns: const [
                            DataColumn(label: Text('المرحلة')),
                            DataColumn(label: Text('القرية')),
                            DataColumn(label: Text('أشهر')),
                            DataColumn(label: Text('الفارق')),
                            DataColumn(label: Text('المشتركين')),
                            DataColumn(label: Text('الفاقد')),
                            DataColumn(label: Text('النسبة')),
                          ],
                          rows: record.villageAggregates
                              .map(
                                (vg) => DataRow(
                                  cells: [
                                    DataCell(Text('${vg.stageNumber}')),
                                    DataCell(Text(vg.villageName)),
                                    DataCell(Text('${vg.monthsCount}')),
                                    DataCell(Text(fmtNum(vg.diff))),
                                    DataCell(Text(fmtNum(vg.subscribers))),
                                    DataCell(Text(fmtNum(vg.loss))),
                                    DataCell(Text(fmtPct(vg.lossPercent))),
                                  ],
                                ),
                              )
                              .toList(),
                        ),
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
