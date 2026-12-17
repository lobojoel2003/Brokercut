import '../core/business_days.dart';
import '../core/money.dart';
import '../data/models.dart';

/// A load joined with its broker, record and latest request.
class LoadView {
  const LoadView({required this.load, required this.broker, this.record, this.requests = const []});

  final Load load;
  final Broker broker;
  final BrokerRecord? record;

  /// Requests for this load, newest first.
  final List<RecordRequest> requests;

  RecordRequest? get latestRequest => requests.isEmpty ? null : requests.first;

  Cents get carrierPay => load.carrierPay;
  Cents? get shipperTotal => record?.shipperTotal(load.carrierPay);
  Cents? get brokerShare => record?.brokerShare(load.carrierPay);
  double? get shareRatio => record?.brokerShareRatio(load.carrierPay);
  bool get hasRecord => shipperTotal != null && brokerShare != null;

  double? get shipperRatePerMile {
    final total = shipperTotal;
    final miles = load.miles;
    if (total == null || miles == null || miles == 0) return null;
    return total / miles;
  }
}

/// Totals across loads with a broker record.
class ShareTotals {
  const ShareTotals({
    required this.loads,
    required this.carrierPay,
    required this.withRecords,
    required this.shipperPaid,
    required this.brokerKept,
    required this.carrierPayWithRecords,
  });

  final int loads;
  final Cents carrierPay;
  final int withRecords;
  final Cents shipperPaid;
  final Cents brokerKept;
  final Cents carrierPayWithRecords;

  /// Broker's share of what shippers paid, weighted by dollars.
  double? get shareRatio => shipperPaid <= 0 ? null : brokerKept / shipperPaid;

  static ShareTotals of(Iterable<LoadView> views) {
    var loads = 0, carrier = 0, withRecords = 0, shipper = 0, kept = 0, carrierRec = 0;
    for (final v in views) {
      loads++;
      carrier += v.carrierPay;
      if (v.hasRecord) {
        withRecords++;
        shipper += v.shipperTotal!;
        kept += v.brokerShare!;
        carrierRec += v.carrierPay;
      }
    }
    return ShareTotals(
      loads: loads,
      carrierPay: carrier,
      withRecords: withRecords,
      shipperPaid: shipper,
      brokerKept: kept,
      carrierPayWithRecords: carrierRec,
    );
  }
}

/// Broker share on one lane (state to state).
class LaneStat {
  LaneStat(this.key, this.views) : totals = ShareTotals.of(views);

  final String key;
  final List<LoadView> views;
  final ShareTotals totals;

  int get loads => views.length;

  double? get carrierRatePerMile {
    var pay = 0, miles = 0;
    for (final v in views) {
      if (v.load.miles != null && v.load.miles! > 0) {
        pay += v.carrierPay;
        miles += v.load.miles!;
      }
    }
    return miles == 0 ? null : pay / miles;
  }

  double? get shipperRatePerMile {
    var paid = 0, miles = 0;
    for (final v in views) {
      if (v.hasRecord && v.load.miles != null && v.load.miles! > 0) {
        paid += v.shipperTotal!;
        miles += v.load.miles!;
      }
    }
    return miles == 0 ? null : paid / miles;
  }
}

/// Carrier pay and broker share for one calendar month.
class MonthStat {
  const MonthStat(this.month, this.totals);
  final DateTime month;
  final ShareTotals totals;
}

/// Letter grade for a broker's responsiveness.
enum Grade {
  a('A'),
  b('B'),
  c('C'),
  d('D'),
  f('F');

  const Grade(this.label);
  final String label;

  static Grade forScore(int score) {
    if (score >= 90) return a;
    if (score >= 75) return b;
    if (score >= 60) return c;
    if (score >= 40) return d;
    return f;
  }
}

/// How a broker handles records requests, and what it keeps.
class BrokerScore {
  BrokerScore({
    required this.broker,
    required this.views,
    required this.requests,
    required DateTime now,
  }) {
    final scores = <int>[];
    final days = <int>[];
    for (final r in requests) {
      final phase = r.phaseAt(now);
      switch (phase) {
        case RequestPhase.open:
        case RequestPhase.dueToday:
          open++;
        case RequestPhase.overdue:
          overdue++;
          scores.add(0);
        case RequestPhase.answeredOnTime:
          answeredOnTime++;
          scores.add(r.outcome == RequestOutcome.received ? 100 : 70);
          days.add(r.businessDaysElapsed(now));
        case RequestPhase.answeredLate:
          answeredLate++;
          scores.add(r.outcome == RequestOutcome.received ? 60 : 40);
          days.add(r.businessDaysElapsed(now));
        case RequestPhase.waiver:
          waivers++;
          scores.add(10);
        case RequestPhase.refused:
          refused++;
          scores.add(0);
      }
    }
    score = scores.isEmpty ? null : (scores.reduce((a, b) => a + b) / scores.length).round();
    avgResponseDays = days.isEmpty ? null : days.reduce((a, b) => a + b) / days.length;
    totals = ShareTotals.of(views);
  }

  final Broker broker;
  final List<LoadView> views;
  final List<RecordRequest> requests;

  int open = 0;
  int overdue = 0;
  int answeredOnTime = 0;
  int answeredLate = 0;
  int waivers = 0;
  int refused = 0;

  /// 0-100, or null when no request has been answered or come due yet.
  late final int? score;
  late final double? avgResponseDays;
  late final ShareTotals totals;

  Grade? get grade => score == null ? null : Grade.forScore(score!);
  int get answered => answeredOnTime + answeredLate;
  int get stalled => overdue + answeredLate;

  /// One line a driver can read at a glance.
  String get verdict {
    if (requests.isEmpty) return 'No requests yet';
    if (score == null) return 'Waiting on first reply';
    if (waivers > 0 && answered == 0) return 'Asks for waivers';
    if (refused > 0 && answered == 0) return 'Refuses to share';
    if (overdue > 0) return 'Stalling';
    if (waivers > 0 || refused > 0) return 'Mixed record';
    if (answeredLate == 0) return 'Answers on time';
    if (answeredOnTime > answeredLate) return 'Mostly on time';
    return 'Slow to answer';
  }
}

/// Everything the Insights and Scorecard screens show.
class Analytics {
  Analytics({
    required List<Broker> brokers,
    required List<Load> loads,
    required List<RecordRequest> requests,
    required List<BrokerRecord> records,
    required this.now,
  }) {
    final brokerById = {for (final b in brokers) b.id!: b};
    final recordByLoad = {for (final r in records) r.loadId: r};
    final requestsByLoad = <int, List<RecordRequest>>{};
    for (final r in requests) {
      requestsByLoad.putIfAbsent(r.loadId, () => []).add(r);
    }
    for (final list in requestsByLoad.values) {
      list.sort((a, b) => b.sentAt.compareTo(a.sentAt));
    }
    views = [
      for (final l in loads)
        if (brokerById[l.brokerId] != null)
          LoadView(
            load: l,
            broker: brokerById[l.brokerId]!,
            record: recordByLoad[l.id],
            requests: requestsByLoad[l.id] ?? const [],
          ),
    ]..sort((a, b) => b.load.serviceDate.compareTo(a.load.serviceDate));
    viewByLoadId = {for (final v in views) v.load.id!: v};
    totals = ShareTotals.of(views);

    final byLane = <String, List<LoadView>>{};
    for (final v in views) {
      byLane.putIfAbsent(v.load.laneKey, () => []).add(v);
    }
    lanes = [for (final e in byLane.entries) LaneStat(e.key, e.value)]
      ..sort((a, b) {
        final ra = a.totals.shareRatio, rb = b.totals.shareRatio;
        if (ra == null && rb == null) return b.loads.compareTo(a.loads);
        if (ra == null) return 1;
        if (rb == null) return -1;
        return rb.compareTo(ra);
      });

    final requestsByBroker = <int, List<RecordRequest>>{};
    for (final r in requests) {
      requestsByBroker.putIfAbsent(r.brokerId, () => []).add(r);
    }
    final viewsByBroker = <int, List<LoadView>>{};
    for (final v in views) {
      viewsByBroker.putIfAbsent(v.broker.id!, () => []).add(v);
    }
    scores = [
      for (final b in brokers)
        BrokerScore(
          broker: b,
          views: viewsByBroker[b.id] ?? const [],
          requests: requestsByBroker[b.id] ?? const [],
          now: now,
        ),
    ]..sort(_compareScores);
  }

  final DateTime now;
  late final List<LoadView> views;
  late final Map<int, LoadView> viewByLoadId;
  late final ShareTotals totals;
  late final List<LaneStat> lanes;
  late final List<BrokerScore> scores;

  static int _compareScores(BrokerScore a, BrokerScore b) {
    if (a.score == null && b.score == null) {
      return b.views.length.compareTo(a.views.length);
    }
    if (a.score == null) return 1;
    if (b.score == null) return -1;
    final c = b.score!.compareTo(a.score!);
    return c != 0 ? c : a.broker.name.compareTo(b.broker.name);
  }

  /// Loads with records, largest broker share first.
  List<LoadView> get topCuts =>
      views.where((v) => v.shareRatio != null).toList()
        ..sort((a, b) => b.shareRatio!.compareTo(a.shareRatio!));

  /// The last [count] months, oldest first, including the current one.
  List<MonthStat> months({int count = 6}) {
    final out = <MonthStat>[];
    for (var i = count - 1; i >= 0; i--) {
      final month = DateTime(now.year, now.month - i);
      final next = DateTime(month.year, month.month + 1);
      final inMonth = views.where((v) {
        final d = v.load.serviceDate;
        return !d.isBefore(month) && d.isBefore(next);
      });
      out.add(MonthStat(month, ShareTotals.of(inMonth)));
    }
    return out;
  }

  /// Totals for loads in the current calendar month.
  ShareTotals get thisMonth {
    final start = DateTime(now.year, now.month);
    return ShareTotals.of(views.where((v) => !v.load.serviceDate.isBefore(start)));
  }

  /// Requests still waiting, soonest due first.
  List<RecordRequest> openRequests(List<RecordRequest> all) =>
      all.where((r) => r.outcome == RequestOutcome.pending).toList()
        ..sort((a, b) => a.dueAt.compareTo(b.dueAt));

  int overdueCount(List<RecordRequest> all) =>
      all.where((r) => r.phaseAt(now) == RequestPhase.overdue).length;

  /// Business days since the newest request was sent, for empty states.
  int? daysSinceLastRequest(List<RecordRequest> all) {
    if (all.isEmpty) return null;
    final latest = all.map((r) => r.sentAt).reduce((a, b) => a.isAfter(b) ? a : b);
    return businessDaysBetween(latest, now);
  }
}
