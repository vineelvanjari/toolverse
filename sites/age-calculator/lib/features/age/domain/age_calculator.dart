class DateOnly implements Comparable<DateOnly> {
  const DateOnly(this.year, this.month, this.day);

  final int year;
  final int month;
  final int day;

  static DateOnly fromDateTime(DateTime dt) =>
      DateOnly(dt.year, dt.month, dt.day);

  static DateOnly today() {
    final now = DateTime.now();
    return DateOnly(now.year, now.month, now.day);
  }

  DateTime toUtc() => DateTime.utc(year, month, day);

  int get weekday => toUtc().weekday; // 1=Mon .. 7=Sun

  String get weekdayName => _weekdays[weekday - 1];

  String get formatted {
    final m = month.toString().padLeft(2, '0');
    final d = day.toString().padLeft(2, '0');
    return '$year-$m-$d';
  }

  bool get isValid {
    if (month < 1 || month > 12 || day < 1) return false;
    return day <= AgeCalculatorEngine.daysInMonth(year, month);
  }

  @override
  int compareTo(DateOnly other) {
    if (year != other.year) return year.compareTo(other.year);
    if (month != other.month) return month.compareTo(other.month);
    return day.compareTo(other.day);
  }

  @override
  bool operator ==(Object other) =>
      other is DateOnly &&
      year == other.year &&
      month == other.month &&
      day == other.day;

  @override
  int get hashCode => Object.hash(year, month, day);

  static const List<String> _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
}

class ZodiacInfo {
  const ZodiacInfo({required this.sign, required this.dateRange});

  final String sign;
  final String dateRange;
}

class AgeCalculationResult {
  const AgeCalculationResult({
    required this.birthDate,
    required this.asOfDate,
    required this.years,
    required this.months,
    required this.days,
    required this.totalMonths,
    required this.totalWeeks,
    required this.remainingWeekDays,
    required this.totalDays,
    required this.totalHours,
    required this.nextBirthdayDate,
    required this.daysUntilNextBirthday,
    required this.isBirthdayToday,
    required this.isLeapDayBirthday,
    required this.zodiac,
    this.error,
  });

  const AgeCalculationResult.error(this.error)
    : birthDate = const DateOnly(2000, 1, 1),
      asOfDate = const DateOnly(2000, 1, 1),
      years = 0,
      months = 0,
      days = 0,
      totalMonths = 0,
      totalWeeks = 0,
      remainingWeekDays = 0,
      totalDays = 0,
      totalHours = 0,
      nextBirthdayDate = const DateOnly(2000, 1, 1),
      daysUntilNextBirthday = 0,
      isBirthdayToday = false,
      isLeapDayBirthday = false,
      zodiac = const ZodiacInfo(sign: '', dateRange: '');

  final DateOnly birthDate;
  final DateOnly asOfDate;
  final int years;
  final int months;
  final int days;
  final int totalMonths;
  final int totalWeeks;
  final int remainingWeekDays;
  final int totalDays;
  final int totalHours;
  final DateOnly nextBirthdayDate;
  final int daysUntilNextBirthday;
  final bool isBirthdayToday;
  final bool isLeapDayBirthday;
  final ZodiacInfo zodiac;
  final String? error;

  bool get isValid => error == null;

  String toCopyText({bool includeZodiac = false}) {
    if (!isValid) return error ?? '';
    final buffer = StringBuffer()
      ..writeln(
        'Date of Birth: ${birthDate.formatted} (${birthDate.weekdayName})',
      )
      ..writeln('As of Date: ${asOfDate.formatted} (${asOfDate.weekdayName})')
      ..writeln('Exact Age: $years years, $months months, $days days')
      ..writeln('Total Months: $totalMonths')
      ..writeln('Total Weeks: $totalWeeks weeks, $remainingWeekDays days')
      ..writeln('Total Days: $totalDays')
      ..writeln('Total Hours (date-only approx): $totalHours')
      ..writeln(
        isBirthdayToday
            ? 'Next Birthday: Today!'
            : 'Next Birthday: ${nextBirthdayDate.formatted} (${nextBirthdayDate.weekdayName}, in $daysUntilNextBirthday days)',
      );
    if (includeZodiac) {
      buffer.writeln(
        'Zodiac (informational): ${zodiac.sign} (${zodiac.dateRange})',
      );
    }
    return buffer.toString().trim();
  }
}

class AgeCalculatorEngine {
  static bool isLeapYear(int year) {
    return (year % 4 == 0 && year % 100 != 0) || (year % 400 == 0);
  }

  static int daysInMonth(int year, int month) {
    switch (month) {
      case 1:
      case 3:
      case 5:
      case 7:
      case 8:
      case 10:
      case 12:
        return 31;
      case 4:
      case 6:
      case 9:
      case 11:
        return 30;
      case 2:
        return isLeapYear(year) ? 29 : 28;
      default:
        throw ArgumentError.value(month, 'month', 'Must be between 1 and 12');
    }
  }

  static DateOnly birthdayInYear(DateOnly dob, int year) {
    if (dob.month == 2 && dob.day == 29 && !isLeapYear(year)) {
      return DateOnly(year, 2, 28);
    }
    return DateOnly(year, dob.month, dob.day);
  }

  static ZodiacInfo zodiacFor(DateOnly date) {
    final md = date.month * 100 + date.day;
    if (md >= 321 && md <= 419) {
      return const ZodiacInfo(sign: 'Aries', dateRange: 'Mar 21 – Apr 19');
    } else if (md >= 420 && md <= 520) {
      return const ZodiacInfo(sign: 'Taurus', dateRange: 'Apr 20 – May 20');
    } else if (md >= 521 && md <= 620) {
      return const ZodiacInfo(sign: 'Gemini', dateRange: 'May 21 – Jun 20');
    } else if (md >= 621 && md <= 722) {
      return const ZodiacInfo(sign: 'Cancer', dateRange: 'Jun 21 – Jul 22');
    } else if (md >= 723 && md <= 822) {
      return const ZodiacInfo(sign: 'Leo', dateRange: 'Jul 23 – Aug 22');
    } else if (md >= 823 && md <= 922) {
      return const ZodiacInfo(sign: 'Virgo', dateRange: 'Aug 23 – Sep 22');
    } else if (md >= 923 && md <= 1022) {
      return const ZodiacInfo(sign: 'Libra', dateRange: 'Sep 23 – Oct 22');
    } else if (md >= 1023 && md <= 1121) {
      return const ZodiacInfo(sign: 'Scorpio', dateRange: 'Oct 23 – Nov 21');
    } else if (md >= 1122 && md <= 1221) {
      return const ZodiacInfo(
        sign: 'Sagittarius',
        dateRange: 'Nov 22 – Dec 21',
      );
    } else if (md >= 1222 || md <= 119) {
      return const ZodiacInfo(sign: 'Capricorn', dateRange: 'Dec 22 – Jan 19');
    } else if (md >= 120 && md <= 218) {
      return const ZodiacInfo(sign: 'Aquarius', dateRange: 'Jan 20 – Feb 18');
    } else {
      return const ZodiacInfo(sign: 'Pisces', dateRange: 'Feb 19 – Mar 20');
    }
  }

  static AgeCalculationResult calculate({
    required DateOnly birthDate,
    required DateOnly asOfDate,
    bool rejectFutureBirthDate = true,
    DateOnly? referenceToday,
  }) {
    if (!birthDate.isValid) {
      return const AgeCalculationResult.error(
        'Please enter a valid date of birth.',
      );
    }
    if (!asOfDate.isValid) {
      return const AgeCalculationResult.error(
        'Please enter a valid target date.',
      );
    }

    final today = referenceToday ?? DateOnly.today();
    if (rejectFutureBirthDate && birthDate.compareTo(today) > 0) {
      return const AgeCalculationResult.error(
        'Date of birth cannot be in the future.',
      );
    }

    if (asOfDate.compareTo(birthDate) < 0) {
      return const AgeCalculationResult.error(
        'Target ("As of") date cannot be earlier than the date of birth.',
      );
    }

    int years = asOfDate.year - birthDate.year;
    int months = asOfDate.month - birthDate.month;
    if (asOfDate.day < birthDate.day) {
      months -= 1;
    }
    if (months < 0) {
      years -= 1;
      months += 12;
    }

    // Clamp anchor day to the length of the target month so month-end dates
    // (e.g. Jan 31 -> Mar 1 or Feb 29 -> Feb 28) never produce negative days.
    final totalMonthsForAnchor =
        (birthDate.year * 12 + (birthDate.month - 1)) + (years * 12 + months);
    final anchorYear = totalMonthsForAnchor ~/ 12;
    final anchorMonth = (totalMonthsForAnchor % 12) + 1;
    final maxAnchorDay = daysInMonth(anchorYear, anchorMonth);
    final anchorDay = birthDate.day > maxAnchorDay
        ? maxAnchorDay
        : birthDate.day;
    final anchorDate = DateOnly(anchorYear, anchorMonth, anchorDay);
    final days = asOfDate.toUtc().difference(anchorDate.toUtc()).inDays;

    // Timezone-safe integer day difference using UTC midnight dates.
    final totalDays = asOfDate.toUtc().difference(birthDate.toUtc()).inDays;
    final totalWeeks = totalDays ~/ 7;
    final remainingWeekDays = totalDays % 7;
    final totalMonths = years * 12 + months;
    final totalHours = totalDays * 24;

    final isLeapDayBirthday = birthDate.month == 2 && birthDate.day == 29;
    final thisYearBirthday = birthdayInYear(birthDate, asOfDate.year);
    final isBirthdayToday = thisYearBirthday == asOfDate;

    DateOnly nextBirthdayDate;
    if (isBirthdayToday) {
      nextBirthdayDate = thisYearBirthday;
    } else if (thisYearBirthday.compareTo(asOfDate) > 0) {
      nextBirthdayDate = thisYearBirthday;
    } else {
      nextBirthdayDate = birthdayInYear(birthDate, asOfDate.year + 1);
    }

    final daysUntilNextBirthday = nextBirthdayDate
        .toUtc()
        .difference(asOfDate.toUtc())
        .inDays;

    return AgeCalculationResult(
      birthDate: birthDate,
      asOfDate: asOfDate,
      years: years,
      months: months,
      days: days,
      totalMonths: totalMonths,
      totalWeeks: totalWeeks,
      remainingWeekDays: remainingWeekDays,
      totalDays: totalDays,
      totalHours: totalHours,
      nextBirthdayDate: nextBirthdayDate,
      daysUntilNextBirthday: daysUntilNextBirthday,
      isBirthdayToday: isBirthdayToday,
      isLeapDayBirthday: isLeapDayBirthday,
      zodiac: zodiacFor(birthDate),
    );
  }
}
