/// Business-day arithmetic for records-request deadlines.
///
/// FMCSA's December 2026 supplemental proposal would require brokers to
/// disclose transaction records within five business days of a request.
/// Business days here exclude Saturdays, Sundays and U.S. federal holidays
/// (5 U.S.C. 6103), using the observed date when a holiday falls on a weekend.
library;

/// Returns [d] with the time stripped (local midnight).
DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime _nthWeekday(int year, int month, int weekday, int n) {
  var day = DateTime(year, month, 1);
  while (day.weekday != weekday) {
    day = day.add(const Duration(days: 1));
  }
  return DateTime(year, month, day.day + 7 * (n - 1));
}

DateTime _lastWeekday(int year, int month, int weekday) {
  var day = DateTime(year, month + 1, 0); // last day of month
  while (day.weekday != weekday) {
    day = DateTime(day.year, day.month, day.day - 1);
  }
  return day;
}

DateTime _observed(DateTime d) {
  if (d.weekday == DateTime.saturday) return DateTime(d.year, d.month, d.day - 1);
  if (d.weekday == DateTime.sunday) return DateTime(d.year, d.month, d.day + 1);
  return d;
}

/// A named U.S. federal holiday on its observed date.
class FederalHoliday {
  const FederalHoliday(this.name, this.date);
  final String name;
  final DateTime date;

  @override
  String toString() => '$name (${date.toIso8601String().substring(0, 10)})';
}

final Map<int, List<FederalHoliday>> _cache = {};

/// Federal holidays whose *actual* date falls in [year], on their observed
/// dates. Note the observed New Year's Day can fall on December 31 of the
/// prior year.
List<FederalHoliday> federalHolidays(int year) {
  return _cache.putIfAbsent(year, () {
    final list = <FederalHoliday>[
      FederalHoliday("New Year's Day", _observed(DateTime(year, 1, 1))),
      FederalHoliday(
        'Birthday of Martin Luther King, Jr.',
        _nthWeekday(year, 1, DateTime.monday, 3),
      ),
      FederalHoliday("Washington's Birthday", _nthWeekday(year, 2, DateTime.monday, 3)),
      FederalHoliday('Memorial Day', _lastWeekday(year, 5, DateTime.monday)),
      if (year >= 2021)
        FederalHoliday('Juneteenth National Independence Day', _observed(DateTime(year, 6, 19))),
      FederalHoliday('Independence Day', _observed(DateTime(year, 7, 4))),
      FederalHoliday('Labor Day', _nthWeekday(year, 9, DateTime.monday, 1)),
      FederalHoliday('Columbus Day', _nthWeekday(year, 10, DateTime.monday, 2)),
      FederalHoliday('Veterans Day', _observed(DateTime(year, 11, 11))),
      FederalHoliday('Thanksgiving Day', _nthWeekday(year, 11, DateTime.thursday, 4)),
      FederalHoliday('Christmas Day', _observed(DateTime(year, 12, 25))),
    ];
    return List.unmodifiable(list);
  });
}

/// The federal holiday observed on [day], if any.
FederalHoliday? federalHolidayOn(DateTime day) {
  final d = dateOnly(day);
  for (final year in [d.year, d.year + 1]) {
    for (final h in federalHolidays(year)) {
      if (h.date == d) return h;
    }
  }
  return null;
}

/// Whether [day] is a weekday that is not an observed federal holiday.
bool isBusinessDay(DateTime day) {
  final d = dateOnly(day);
  if (d.weekday == DateTime.saturday || d.weekday == DateTime.sunday) {
    return false;
  }
  return federalHolidayOn(d) == null;
}

/// The date [days] business days after [start]. The start day itself is never
/// counted, so a request sent on a Friday afternoon with a five-day window is
/// due the following Friday (absent holidays).
DateTime addBusinessDays(DateTime start, int days) {
  var d = dateOnly(start);
  var remaining = days;
  while (remaining > 0) {
    d = DateTime(d.year, d.month, d.day + 1);
    if (isBusinessDay(d)) remaining--;
  }
  return d;
}

/// Business days elapsed after [from] up to and including [to].
/// Returns a negative count when [to] is before [from].
int businessDaysBetween(DateTime from, DateTime to) {
  final a = dateOnly(from);
  final b = dateOnly(to);
  if (a == b) return 0;
  if (b.isBefore(a)) return -businessDaysBetween(b, a);
  var count = 0;
  var d = a;
  while (d.isBefore(b)) {
    d = DateTime(d.year, d.month, d.day + 1);
    if (isBusinessDay(d)) count++;
  }
  return count;
}
