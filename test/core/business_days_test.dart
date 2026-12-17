import 'package:brokercut/src/core/business_days.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('federal holidays', () {
    test('uses observed dates for weekend holidays', () {
      // Juneteenth 2027 is a Saturday: observed Friday June 18.
      expect(federalHolidayOn(DateTime(2027, 6, 18))?.name, contains('Juneteenth'));
      expect(federalHolidayOn(DateTime(2027, 6, 19)), isNull);
      // Independence Day 2027 is a Sunday: observed Monday July 5.
      expect(federalHolidayOn(DateTime(2027, 7, 5))?.name, 'Independence Day');
      // New Year's Day 2028 is a Saturday: observed Friday Dec 31, 2027.
      expect(federalHolidayOn(DateTime(2027, 12, 31))?.name, "New Year's Day");
    });

    test('computes floating holidays', () {
      expect(federalHolidayOn(DateTime(2026, 11, 26))?.name, 'Thanksgiving Day');
      expect(federalHolidayOn(DateTime(2027, 1, 18))?.name, contains('Martin Luther King'));
      expect(federalHolidayOn(DateTime(2026, 5, 25))?.name, 'Memorial Day');
      expect(federalHolidayOn(DateTime(2026, 9, 7))?.name, 'Labor Day');
    });

    test('lists eleven holidays a year', () {
      expect(federalHolidays(2027), hasLength(11));
    });
  });

  group('business days', () {
    test('weekends and holidays are not business days', () {
      expect(isBusinessDay(DateTime(2026, 12, 17)), isTrue); // Thursday
      expect(isBusinessDay(DateTime(2026, 12, 19)), isFalse); // Saturday
      expect(isBusinessDay(DateTime(2026, 12, 25)), isFalse); // Christmas
    });

    test('five business days from a Thursday lands on the next Thursday', () {
      expect(addBusinessDays(DateTime(2026, 12, 17, 15, 30), 5), DateTime(2026, 12, 24));
    });

    test('skips Christmas when counting', () {
      expect(addBusinessDays(DateTime(2026, 12, 18), 5), DateTime(2026, 12, 28));
    });

    test('a request sent on a Saturday counts from Monday', () {
      expect(addBusinessDays(DateTime(2026, 12, 19), 1), DateTime(2026, 12, 21));
    });

    test('counts business days between dates', () {
      expect(businessDaysBetween(DateTime(2026, 12, 17), DateTime(2026, 12, 24)), 5);
      expect(businessDaysBetween(DateTime(2026, 12, 18), DateTime(2026, 12, 28)), 5);
      expect(businessDaysBetween(DateTime(2026, 12, 24), DateTime(2026, 12, 17)), -5);
      expect(businessDaysBetween(DateTime(2026, 12, 17), DateTime(2026, 12, 17, 23)), 0);
    });
  });
}
