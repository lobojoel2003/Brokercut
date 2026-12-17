import 'package:brokercut/src/data/models.dart';
import 'package:brokercut/src/data/repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  late Repository repo;

  setUp(() async => repo = Repository(await openTestDatabase()));
  tearDown(() => repo.db.close());

  Future<Load> addLoad({List<LoadExtra> extras = const []}) async {
    final b = await repo.saveBroker(
      Broker(name: 'Ironbark Freight Partners', mcNumber: '000412', createdAt: kTestNow),
    );
    return repo.saveLoad(
      Load(
        brokerId: b.id!,
        reference: 'IB-1',
        originCity: 'Atlanta',
        originState: 'ga',
        destCity: 'Dallas',
        destState: 'TX',
        linehaul: 195000,
        extras: extras,
        miles: 781,
        createdAt: kTestNow,
        updatedAt: kTestNow,
      ),
    );
  }

  test('saves loads with extras and reads them back', () async {
    final load = await addLoad(
      extras: const [
        LoadExtra(kind: ExtraKind.fuel, amount: 25000),
        LoadExtra(kind: ExtraKind.other, customLabel: 'Scale ticket', amount: 1200),
      ],
    );
    final snap = await repo.readAll();
    expect(snap.loads, hasLength(1));
    final read = snap.loads.single;
    expect(read.id, load.id);
    expect(read.originState, 'GA');
    expect(read.carrierPay, 195000 + 25000 + 1200);
    expect(read.extras.map((e) => e.label), ['Fuel surcharge', 'Scale ticket']);
  });

  test('updating a load replaces its extras', () async {
    final load = await addLoad(extras: const [LoadExtra(kind: ExtraKind.fuel, amount: 25000)]);
    await repo.saveLoad(
      load.copyWith(extras: const [LoadExtra(kind: ExtraKind.lumper, amount: 9000)]),
    );
    final read = (await repo.readAll()).loads.single;
    expect(read.extras.single.kind, ExtraKind.lumper);
  });

  test('deleting a load cascades to requests and records', () async {
    final load = await addLoad();
    final req = await repo.saveRequest(
      RecordRequest(
        loadId: load.id!,
        brokerId: load.brokerId,
        templateId: 'records-request',
        templateVersion: '1.0.0',
        sentAt: kTestNow,
        dueAt: DateTime(2026, 12, 24),
      ),
    );
    await repo.saveRecord(
      BrokerRecord(loadId: load.id!, requestId: req.id, shipperPaid: 260000, receivedAt: kTestNow),
    );
    await repo.deleteLoad(load.id!);
    final snap = await repo.readAll();
    expect(snap.requests, isEmpty);
    expect(snap.records, isEmpty);
  });

  test('one broker record per load; saving again replaces it', () async {
    final load = await addLoad();
    await repo.saveRecord(
      BrokerRecord(loadId: load.id!, shipperPaid: 250000, receivedAt: kTestNow),
    );
    await repo.saveRecord(
      BrokerRecord(loadId: load.id!, shipperPaid: 260000, receivedAt: kTestNow),
    );
    final records = (await repo.readAll()).records;
    expect(records.single.shipperPaid, 260000);
  });

  test('backup round-trips everything except private file paths', () async {
    final load = await addLoad(extras: const [LoadExtra(kind: ExtraKind.fuel, amount: 25000)]);
    await repo.saveLoad(load.copyWith(sourceFile: '/private/ratecon.jpg', sourceText: 'RATE CON'));
    await repo.setSetting('profile', '{"companyName":"Lone Pine"}');
    final json = await repo.exportBackup(now: kTestNow);

    final other = Repository(await openTestDatabase());
    await other.importBackup(json);
    final snap = await other.readAll();
    expect(snap.loads.single.carrierPay, 220000);
    expect(snap.loads.single.sourceText, 'RATE CON');
    expect(snap.loads.single.sourceFile, isNull);
    expect(snap.settings['profile'], contains('Lone Pine'));
    await other.db.close();
  });

  test('rejects files that are not Brokercut backups', () async {
    expect(() => repo.importBackup('not json'), throwsA(isA<BackupFormatException>()));
    expect(() => repo.importBackup('{"app":"other"}'), throwsA(isA<BackupFormatException>()));
    expect(
      () => repo.importBackup('{"app":"brokercut","format":99}'),
      throwsA(isA<BackupFormatException>()),
    );
  });

  test('erase removes everything', () async {
    await addLoad();
    await repo.setSetting('onboarded', '1');
    await repo.eraseAll();
    final snap = await repo.readAll();
    expect(snap.loads, isEmpty);
    expect(snap.brokers, isEmpty);
    expect(snap.settings, isEmpty);
  });
}
