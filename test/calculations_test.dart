import 'package:flutter_test/flutter_test.dart';
import 'package:count_counters/models/app_models.dart';
import 'package:count_counters/services/calculation_service.dart';

void main() {
  group('Calculation & Rollover Tests', () {
    test('safePercent avoids division by zero', () {
      expect(safePercent(10, 0), 0.0);
      expect(safePercent(25, 100), 25.0);
    });

    test('parseLocalNumber converts Arabic-Indic digits and commas', () {
      expect(parseLocalNumber('١٢٥٠٫٥'), 1250.5);
      expect(parseLocalNumber('200,25'), 200.25);
      expect(parseLocalNumber(''), 0.0);
    });

    test('mainDiff deduction identity matches central pumped water', () {
      final stages = [
        StageData(
          stageNumber: 1,
          title: 'س1',
          mainPrev: 100,
          mainCurr: 1100, // diff 1000
          villages: [
            VillageMeter(
              name: 'أ',
              prevReading: 0,
              currReading: 380,
              subscriberUnits: 340,
            ),
          ],
        ),
        StageData(
          stageNumber: 2,
          title: 'س2',
          mainPrev: 200,
          mainCurr: 800, // diff 600
          villages: [
            VillageMeter(
              name: 'ب',
              prevReading: 10,
              currReading: 310, // diff 300
              subscriberUnits: 250,
            ),
          ],
        ),
        StageData(
          stageNumber: 3,
          title: 'س3',
          mainPrev: 50,
          mainCurr: 350, // diff 300
          villages: [
            VillageMeter(
              name: 'ج',
              prevReading: 0,
              currReading: 280,
              subscriberUnits: 230,
            ),
          ],
        ),
      ];

      final rec = CalculationService.buildMonthlySnapshot(
        stages: stages,
        year: 2026,
        month: 12,
        mode: DeductionMode.mainDiff,
      );

      expect(rec.centralPumped, 1000.0);
      expect(rec.totalNetUnits, 1000.0); // 400 + 300 + 300
      expect(rec.totalVillagesDiff, 960.0); // 380 + 300 + 280
      expect(rec.totalMainLineLeakage, 40.0); // 1000 - 960
      expect(rec.totalSubscribers, 820.0); // 340 + 250 + 230
      expect(rec.totalVillagesLoss, 140.0); // 960 - 820
      expect(rec.totalCombinedLoss, 180.0); // 40 + 140 == 1000 - 820
    });

    test('monthly and yearly rollover advance readings cleanly', () {
      final stages = [
        StageData(
          stageNumber: 1,
          title: 'م1',
          mainPrev: 100,
          mainCurr: 500,
          villages: [
            VillageMeter(
              name: 'قرية 1',
              prevReading: 50,
              currReading: 250,
              subscriberUnits: 200,
            ),
          ],
        ),
      ];

      final rolled = CalculationService.rollReadingsForward(stages);
      expect(rolled.first.mainPrev, 500);
      expect(rolled.first.mainCurr, 500);
      expect(rolled.first.mainDiff, 0);
      expect(rolled.first.villages.first.prevReading, 250);
      expect(rolled.first.villages.first.currReading, 250);
      expect(rolled.first.villages.first.subscriberUnits, 0);

      final (ny, nm) = CalculationService.nextPeriod(2026, 12);
      expect(ny, 2027);
      expect(nm, 1);
    });
  });
}
