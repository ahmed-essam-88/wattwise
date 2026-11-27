import 'package:flutter_test/flutter_test.dart';
import 'package:wattwise/core/reminders.dart';

void main() {
  final now = DateTime(2026, 11, 27, 18, 0);

  group('missing-reading reminder', () {
    test('fires when there are no readings at all', () {
      final due = dueReminders(now: now, lastReading: null);
      expect(due.containsKey('missing'), isTrue);
    });
    test('fires when last reading is 5+ days old', () {
      final due = dueReminders(now: now, lastReading: now.subtract(const Duration(days: 6)));
      expect(due.containsKey('missing'), isTrue);
    });
    test('quiet when reading is fresh', () {
      final due = dueReminders(now: now, lastReading: now.subtract(const Duration(days: 2)));
      expect(due.containsKey('missing'), isFalse);
    });
    test('dedupes within the same day', () {
      final due = dueReminders(now: now, lastReading: null,
          lastFired: const {'missing': 'missing:2026-11-27'});
      expect(due.containsKey('missing'), isFalse);
    });
    test('fires again the next day if still missing', () {
      final due = dueReminders(now: now, lastReading: null,
          lastFired: const {'missing': 'missing:2026-11-26'});
      expect(due.containsKey('missing'), isTrue);
    });
  });

  group('bill reminder', () {
    test('fires when period ends within 2 days', () {
      final due = dueReminders(now: now, lastReading: now,
          lastBillEnd: now.add(const Duration(days: 1)));
      expect(due.containsKey('bill'), isTrue);
    });
    test('fires shortly after period end (new bill not entered)', () {
      final due = dueReminders(now: now, lastReading: now,
          lastBillEnd: now.subtract(const Duration(days: 5)));
      expect(due.containsKey('bill'), isTrue);
    });
    test('quiet for stale periods older than 14 days', () {
      final due = dueReminders(now: now, lastReading: now,
          lastBillEnd: now.subtract(const Duration(days: 20)));
      expect(due.containsKey('bill'), isFalse);
    });
    test('quiet mid-period', () {
      final due = dueReminders(now: now, lastReading: now,
          lastBillEnd: now.add(const Duration(days: 10)));
      expect(due.containsKey('bill'), isFalse);
    });
    test('dedupes per period end', () {
      final end = now.add(const Duration(days: 1));
      final due = dueReminders(now: now, lastReading: now, lastBillEnd: end,
          lastFired: const {'bill': 'bill:2026-11-28'});
      expect(due.containsKey('bill'), isFalse);
    });
  });

  group('unusual consumption reminder', () {
    test('fires when projection exceeds 130% of measured average', () {
      final due = dueReminders(now: now, lastReading: now,
          projectedMonthKwh: 400, avgPrevMonthsKwh: 300);
      expect(due.containsKey('unusual'), isTrue);
    });
    test('quiet at or below 130%', () {
      final due = dueReminders(now: now, lastReading: now,
          projectedMonthKwh: 390, avgPrevMonthsKwh: 300);
      expect(due.containsKey('unusual'), isFalse);
    });
    test('never fires without measured history', () {
      final due = dueReminders(now: now, lastReading: now,
          projectedMonthKwh: 900);
      expect(due.containsKey('unusual'), isFalse);
    });
    test('dedupes within the month', () {
      final due = dueReminders(now: now, lastReading: now,
          projectedMonthKwh: 400, avgPrevMonthsKwh: 300,
          lastFired: const {'unusual': 'unusual:2026-11'});
      expect(due.containsKey('unusual'), isFalse);
    });
  });

  group('budget reminder', () {
    test('fires when projection passes the user-set budget', () {
      final due = dueReminders(now: now, lastReading: now,
          projectedMonthKwh: 350, budgetKwh: 300);
      expect(due.containsKey('budget'), isTrue);
    });
    test('quiet when under budget or no budget set', () {
      expect(dueReminders(now: now, lastReading: now,
          projectedMonthKwh: 250, budgetKwh: 300).containsKey('budget'), isFalse);
      expect(dueReminders(now: now, lastReading: now,
          projectedMonthKwh: 350).containsKey('budget'), isFalse);
    });
  });

  group('toggles', () {
    test('disabled reminders never fire', () {
      final due = dueReminders(now: now, lastReading: null,
          enabled: const {'bill'});
      expect(due.containsKey('missing'), isFalse);
    });
    test('several reminders can be due together', () {
      final due = dueReminders(now: now, lastReading: null,
          lastBillEnd: now.add(const Duration(days: 1)),
          projectedMonthKwh: 500, avgPrevMonthsKwh: 300, budgetKwh: 400);
      expect(due.keys, containsAll(['missing', 'bill', 'unusual', 'budget']));
    });
  });
}
