import 'package:intl/intl.dart';

import '../data/models.dart';

final DateFormat dayMonth = DateFormat('MMM d', 'en_US');
final DateFormat dayMonthYear = DateFormat('MMM d, y', 'en_US');
final DateFormat weekdayDay = DateFormat('EEE, MMM d', 'en_US');
final DateFormat monthYear = DateFormat('MMMM y', 'en_US');
final DateFormat monthShort = DateFormat('MMM', 'en_US');

String plural(int n, String one, [String? many]) => '$n ${n == 1 ? one : (many ?? '${one}s')}';

String businessDays(int n) => plural(n, 'business day');

/// Short, human status for a request at [now].
String requestStatus(RecordRequest r, DateTime now) {
  switch (r.phaseAt(now)) {
    case RequestPhase.open:
      final left = r.businessDaysLeft(now);
      return 'Due ${weekdayDay.format(r.dueAt)} · ${businessDays(left)} left';
    case RequestPhase.dueToday:
      return 'Due today';
    case RequestPhase.overdue:
      final over = -r.businessDaysLeft(now);
      return 'Overdue by ${businessDays(over)}';
    case RequestPhase.answeredOnTime:
      final what = r.outcome == RequestOutcome.partial ? 'Partly answered' : 'Answered';
      return '$what in ${businessDays(r.businessDaysElapsed(now))}';
    case RequestPhase.answeredLate:
      final what = r.outcome == RequestOutcome.partial ? 'Partly answered' : 'Answered';
      return '$what late · ${businessDays(r.businessDaysElapsed(now))}';
    case RequestPhase.waiver:
      return 'Broker asked for a waiver';
    case RequestPhase.refused:
      return 'Broker refused';
  }
}
