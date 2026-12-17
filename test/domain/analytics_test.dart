import 'dart:io';

import 'package:brokercut/src/data/models.dart';
import 'package:brokercut/src/domain/analytics.dart';
import 'package:brokercut/src/letters/letter_library.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  group('BrokerRecord', () {
    test('broker share is shipper paid minus all carrier pay', () {
      final r = BrokerRecord(loadId: 1, shipperPaid: 260000, receivedAt: kTestNow);
      expect(r.brokerShare(220000), 40000);
      expect(r.brokerShareRatio(220000), closeTo(0.1538, 0.0001));
    });

    test('falls back to the broker compensation when shipper paid is missing', () {
      final r = BrokerRecord(loadId: 1, brokerCompensation: 40000, receivedAt: kTestNow);
      expect(r.shipperTotal(220000), 260000);
      expect(r.brokerShare(220000), 40000);
    });
  });

  group('RecordRequest.phaseAt', () {
    final r = RecordRequest(
      loadId: 1,
      brokerId: 1,
      templateId: LetterIds.request,
      templateVersion: '1.0.0',
      sentAt: DateTime(2026, 12, 17, 9),
      dueAt: DateTime(2026, 12, 24),
    );

    test('open, due today, then overdue', () {
      expect(r.phaseAt(DateTime(2026, 12, 18)), RequestPhase.open);
      expect(r.phaseAt(DateTime(2026, 12, 24, 16)), RequestPhase.dueToday);
      expect(r.phaseAt(DateTime(2026, 12, 28)), RequestPhase.overdue);
    });

    test('answered on time or late', () {
      final onTime = r.copyWith(
        outcome: RequestOutcome.received,
        respondedAt: DateTime(2026, 12, 22),
      );
      final late = r.copyWith(
        outcome: RequestOutcome.received,
        respondedAt: DateTime(2026, 12, 29),
      );
      expect(onTime.phaseAt(DateTime(2027)), RequestPhase.answeredOnTime);
      expect(late.phaseAt(DateTime(2027)), RequestPhase.answeredLate);
      expect(onTime.businessDaysElapsed(DateTime(2027)), 3);
    });
  });

  group('with sample data', () {
    late Analytics a;

    setUpAll(() async {
      final store = await makeStore(sample: true);
      a = store.analytics;
    });

    test('loads all sample loads and brokers', () {
      expect(a.views, hasLength(18));
      expect(a.scores, hasLength(5));
    });

    test('weighted broker share is between 10% and 30%', () {
      expect(a.totals.withRecords, 9);
      expect(a.totals.shareRatio, inInclusiveRange(0.10, 0.30));
      expect(a.totals.shipperPaid, a.totals.carrierPayWithRecords + a.totals.brokerKept);
    });

    test('scorecard ranks the prompt broker first and the waiver broker last', () {
      final byName = {for (final s in a.scores) s.broker.name: s};
      expect(byName['Ironbark Freight Partners']!.grade, Grade.a);
      expect(byName['Ironbark Freight Partners']!.verdict, 'Answers on time');
      expect(byName['Juniper & Vale Freight']!.grade, Grade.f);
      expect(byName['Juniper & Vale Freight']!.waivers, 2);
      expect(byName['Cobaltline Brokerage']!.overdue, 2);
      expect(byName['Cobaltline Brokerage']!.verdict, 'Stalling');
      expect(byName['Marigold Logistics']!.verdict, 'Mostly on time');
      expect(byName['Juniper & Vale Freight']!.verdict, 'Asks for waivers');
      expect(byName['Tallow Creek Logistics']!.grade, isNull);
      expect(a.scores.first.broker.name, 'Ironbark Freight Partners');
      expect(a.scores.last.grade, isNull);
    });

    test('lanes are sorted by broker share', () {
      final withShare = a.lanes.where((l) => l.totals.shareRatio != null).toList();
      for (var i = 1; i < withShare.length; i++) {
        expect(
          withShare[i - 1].totals.shareRatio,
          greaterThanOrEqualTo(withShare[i].totals.shareRatio!),
        );
      }
    });

    test('six months of history ending this month', () {
      final months = a.months();
      expect(months, hasLength(6));
      expect(months.last.month, DateTime(2026, 12));
      expect(months.fold<int>(0, (s, m) => s + m.totals.loads), greaterThan(10));
    });
  });

  group('AppStore actions', () {
    test('sending a request starts a five-business-day clock', () async {
      final store = await makeStore(sample: true);
      final load = store.analytics.views.firstWhere((v) => v.requests.isEmpty).load;
      final letter = store.buildLetter(load, LetterIds.request);
      expect(letter.body, contains('Thursday, December 24, 2026'));
      final req = await store.logRequestSent(load, letter: letter);
      expect(req.dueAt, DateTime(2026, 12, 24));
      expect(store.requestsForLoad(load.id!).first.id, req.id);
    });

    test('logging a reply with records shows the broker share', () async {
      final store = await makeStore(sample: true);
      final view = store.analytics.views.firstWhere(
        (v) => v.latestRequest?.outcome == RequestOutcome.pending,
      );
      final req = view.latestRequest!;
      await store.logResponse(
        req,
        outcome: RequestOutcome.received,
        respondedAt: kTestNow,
        record: BrokerRecord(
          loadId: view.load.id!,
          requestId: req.id,
          shipperPaid: view.carrierPay + 50000,
          receivedAt: kTestNow,
        ),
      );
      final updated = store.viewFor(view.load.id!)!;
      expect(updated.brokerShare, 50000);
      expect(updated.latestRequest!.outcome, RequestOutcome.received);
    });

    test('brokers are matched by MC number before name', () async {
      final store = await makeStore(sample: true);
      final b = await store.findOrCreateBroker(name: 'IRONBARK FREIGHT', mcNumber: 'MC-000412');
      expect(b.name, 'Ironbark Freight Partners');
      final c = await store.findOrCreateBroker(name: 'Brand New Brokerage', mcNumber: '000999');
      expect(c.id, isNot(b.id));
    });

    test('scanning runs the reader and the parser', () async {
      final reader = FakeDocumentReader(
        File('test/fixtures/ratecons/keyvalue.txt').readAsStringSync(),
      );
      final store = await makeStore(reader: reader);
      final result = await store.scanDocument('ignored.pdf', isPdf: true);
      expect(result.parsed.brokerMc, '004512');
      expect(result.parsed.total, 220000);
    });

    test('CSV export has a header and one row per load', () async {
      final store = await makeStore(sample: true);
      final lines = store.exportCsv().split('\n');
      expect(lines.first, startsWith('load_id,reference,broker'));
      expect(lines, hasLength(19));
      expect(
        lines.where(
          (l) => l.contains('"Juniper & Vale Freight"') || l.contains('Juniper & Vale Freight'),
        ),
        isNotEmpty,
      );
    });

    test('erasing sample data returns to onboarding', () async {
      final store = await makeStore(sample: true);
      expect(store.showingSampleData, isTrue);
      expect(store.onboarded, isTrue);
      await store.eraseAll();
      expect(store.loads, isEmpty);
      expect(store.onboarded, isFalse);
      expect(store.showingSampleData, isFalse);
    });
  });
}
