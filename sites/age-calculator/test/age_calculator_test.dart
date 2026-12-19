import 'package:age_calculator/features/age/domain/age_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AgeCalculatorEngine', () {
    test('detects leap years correctly', () {
      expect(AgeCalculatorEngine.isLeapYear(2000), isTrue);
      expect(AgeCalculatorEngine.isLeapYear(2024), isTrue);
      expect(AgeCalculatorEngine.isLeapYear(1900), isFalse);
      expect(AgeCalculatorEngine.isLeapYear(2023), isFalse);
    });

    test('computes exact age on standard dates', () {
      final res = AgeCalculatorEngine.calculate(
        birthDate: const DateOnly(2000, 1, 15),
        asOfDate: const DateOnly(2026, 12, 19),
        referenceToday: const DateOnly(2026, 12, 19),
      );
      expect(res.isValid, isTrue);
      expect(res.years, 26);
      expect(res.months, 11);
      expect(res.days, 4);
      expect(res.totalMonths, 323);
      expect(res.birthDate.weekdayName, 'Saturday');
      expect(res.daysUntilNextBirthday, 27);
    });

    test('handles leap day birthday in leap and non-leap years', () {
      final nonLeap = AgeCalculatorEngine.calculate(
        birthDate: const DateOnly(2004, 2, 29),
        asOfDate: const DateOnly(2025, 2, 27),
        referenceToday: const DateOnly(2026, 12, 19),
      );
      expect(nonLeap.isValid, isTrue);
      expect(nonLeap.isLeapDayBirthday, isTrue);
      expect(nonLeap.nextBirthdayDate, const DateOnly(2025, 2, 28));
      expect(nonLeap.daysUntilNextBirthday, 1);

      final onFeb28 = AgeCalculatorEngine.calculate(
        birthDate: const DateOnly(2004, 2, 29),
        asOfDate: const DateOnly(2025, 2, 28),
        referenceToday: const DateOnly(2026, 12, 19),
      );
      expect(onFeb28.isBirthdayToday, isTrue);
      expect(onFeb28.daysUntilNextBirthday, 0);
    });

    test('handles month-end borrowing correctly', () {
      final res = AgeCalculatorEngine.calculate(
        birthDate: const DateOnly(2023, 1, 31),
        asOfDate: const DateOnly(2023, 3, 1),
        referenceToday: const DateOnly(2026, 12, 19),
      );
      expect(res.isValid, isTrue);
      expect(res.years, 0);
      expect(res.months, 1);
      expect(
        res.days,
        1,
      ); // Feb 2023 has 28 days: 1 - 31 + 28 = -2, wait: prevMonth=2 => 28 days
      expect(res.totalDays, 29);
    });

    test('rejects future birth date and invalid range', () {
      final future = AgeCalculatorEngine.calculate(
        birthDate: const DateOnly(2030, 1, 1),
        asOfDate: const DateOnly(2030, 1, 2),
        referenceToday: const DateOnly(2026, 12, 19),
      );
      expect(future.isValid, isFalse);

      final reversed = AgeCalculatorEngine.calculate(
        birthDate: const DateOnly(2020, 5, 10),
        asOfDate: const DateOnly(2020, 5, 9),
        referenceToday: const DateOnly(2026, 12, 19),
      );
      expect(reversed.isValid, isFalse);
    });

    test('computes birthday today and date-only total hours', () {
      final res = AgeCalculatorEngine.calculate(
        birthDate: const DateOnly(2020, 6, 10),
        asOfDate: const DateOnly(2021, 6, 10),
        referenceToday: const DateOnly(2026, 12, 19),
      );
      expect(res.totalDays, 365);
      expect(res.totalWeeks, 52);
      expect(res.remainingWeekDays, 1);
      expect(res.totalHours, 365 * 24);
      expect(res.isBirthdayToday, isTrue);
    });

    test('resolves zodiac signs accurately', () {
      expect(
        AgeCalculatorEngine.zodiacFor(const DateOnly(2000, 1, 1)).sign,
        'Capricorn',
      );
      expect(
        AgeCalculatorEngine.zodiacFor(const DateOnly(2000, 3, 21)).sign,
        'Aries',
      );
      expect(
        AgeCalculatorEngine.zodiacFor(const DateOnly(2000, 12, 25)).sign,
        'Capricorn',
      );
    });
  });
}
