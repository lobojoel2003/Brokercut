import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:brokercut/src/data/models.dart';
import 'package:brokercut/src/ratecon/ratecon_parser.dart';
import 'package:brokercut/src/ratecon/ratecon_template.dart';
import 'package:flutter_test/flutter_test.dart';

RateConTemplate _json(String path) =>
    RateConTemplate.fromJson(jsonDecode(File(path).readAsStringSync()) as Map<String, Object?>);

String _fixture(String name) => File('test/fixtures/ratecons/$name').readAsStringSync();

void main() {
  const carrier = CarrierProfile(
    companyName: 'Lone Pine Trucking LLC',
    contactName: 'Sam Rivera',
    mcNumber: '000123',
    email: 'sam@lonepine.example',
  );

  final parser = RateConParser(
    RateConTemplateSet([
      _json('assets/ratecon_templates/generic.json'),
      _json('test/fixtures/ratecons/acme-example.json'),
    ]),
  );

  test('key-value PDF text layer', () {
    final r = parser.parse(_fixture('keyvalue.txt'), carrier: carrier);
    expect(r.templateId, 'generic');
    expect(r.brokerName, 'Quillfeather Logistics LLC');
    expect(r.brokerMc, '004512');
    expect(r.brokerEmail, 'jordan.ellis@quillfeather.example');
    expect(r.brokerPhone, '(614) 555-0142');
    expect(r.brokerContact, 'Jordan Ellis');
    expect(r.reference, 'QF-778201');
    expect((r.originCity, r.originState), ('Atlanta', 'GA'));
    expect((r.destCity, r.destState), ('Dallas', 'TX'));
    expect(r.pickupDate, DateTime(2026, 12, 15));
    expect(r.deliveryDate, DateTime(2026, 12, 16));
    expect(r.linehaul, 195000);
    expect(r.total, 220000);
    expect(r.extras.map((e) => (e.kind, e.amount)), [(ExtraKind.fuel, 25000)]);
    expect(r.miles, 781);
    expect(r.weightLbs, 41500);
    expect(r.equipment, 'Dry Van');
    expect(r.commodity, 'Canned goods');
    expect(r.needsReview, isEmpty);
  });

  test('OCR of a table layout with values on their own lines', () {
    final r = parser.parse(_fixture('table_ocr.txt'), carrier: carrier);
    expect(r.brokerName, 'Bramblewood Freight Co.');
    expect(r.brokerMc, '007781');
    expect(r.brokerEmail, 'loads@bramblewood.example');
    expect(r.reference, 'MF2291044');
    expect((r.originCity, r.originState), ('Lodi', 'CA'));
    expect((r.destCity, r.destState), ('Phoenix', 'AZ'));
    expect(r.pickupDate, DateTime(2027, 1, 4));
    expect(r.deliveryDate, DateTime(2027, 1, 5));
    expect(r.linehaul, 165000);
    expect(r.total, 201000);
    expect(
      r.extras.map((e) => (e.kind, e.amount)),
      containsAll([(ExtraKind.fuel, 21000), (ExtraKind.lumper, 15000)]),
    );
    expect(r.equipment, 'Reefer');
  });

  test('the carrier MC on the line after "Carrier" is skipped without a profile', () {
    final r = parser.parse(_fixture('table_ocr.txt'));
    expect(r.brokerMc, '007781');
  });

  test('multi-stop: final drop is the destination and terms are ignored', () {
    final r = parser.parse(_fixture('multistop.txt'), carrier: carrier);
    expect(r.brokerName, 'Sandhill Cargo Partners, Inc.');
    expect(r.brokerMc, '009034');
    expect(r.brokerContact, 'Alex Moreno');
    expect(r.reference, '5531207');
    expect((r.originCity, r.originState), ('Laredo', 'TX'));
    expect((r.destCity, r.destState), ('Chicago', 'IL'));
    expect(r.pickupDate, DateTime(2027, 1, 12));
    expect(r.deliveryDate, DateTime(2027, 1, 14));
    expect(r.total, 340000);
    expect(r.extras.map((e) => (e.kind, e.amount)), [(ExtraKind.tarp, 10000)]);
    // An all-in rate with a separate tarp line is ambiguous: flag it.
    expect(r.linehaul, 330000);
    expect(r.needsReview, contains(RateConField.linehaul));
    expect(r.miles, 1365);
    expect(r.weightLbs, 44000);
    expect(r.equipment, 'Flatbed');
    expect(r.extras.where((e) => e.kind == ExtraKind.detention), isEmpty);
  });

  test('a broker template supplies identity and its own labels', () {
    final r = parser.parse(_fixture('template_broker.txt'), carrier: carrier);
    expect(r.templateId, 'acme-example');
    expect(r.brokerName, 'Acme Example Brokerage');
    expect(r.brokerMc, '000999');
    expect(r.brokerEmail, 'tenders@acme.example');
    expect(r.reference, 'AX-55012');
    expect(r.linehaul, 148000);
    expect(r.total, 155500);
    expect(r.extras.map((e) => (e.kind, e.amount)), [(ExtraKind.stopOff, 7500)]);
    expect((r.originCity, r.originState), ('Joliet', 'IL'));
    expect((r.destCity, r.destState), ('Kansas City', 'MO'));
    expect(r.pickupDate, DateTime(2027, 2, 3));
  });

  test('empty or junk text yields nothing', () {
    expect(parser.parse('').isEmpty, isTrue);
    expect(parser.parse('lorem ipsum dolor sit amet').isEmpty, isTrue);
  });

  test('never throws on scrambled or noisy OCR output', () {
    final rng = Random(371);
    final lines = [
      for (final f in ['keyvalue.txt', 'table_ocr.txt', 'multistop.txt', 'template_broker.txt'])
        ..._fixture(f).split('\n'),
    ];
    const noise = r'$#:,./-()|@ 0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz';
    for (var i = 0; i < 300; i++) {
      final buffer = StringBuffer();
      for (var j = 0; j < rng.nextInt(40); j++) {
        if (rng.nextBool()) {
          buffer.writeln(lines[rng.nextInt(lines.length)]);
        } else {
          buffer.writeln(
            String.fromCharCodes(
              List.generate(rng.nextInt(60), (_) => noise.codeUnitAt(rng.nextInt(noise.length))),
            ),
          );
        }
      }
      final r = parser.parse(buffer.toString(), carrier: carrier);
      // Whatever was found must be internally sane.
      if (r.miles != null) expect(r.miles, inInclusiveRange(10, 6000));
      if (r.weightLbs != null) expect(r.weightLbs, inInclusiveRange(100, 200000));
      if (r.originState != null) expect(r.originState, matches(RegExp(r'^[A-Z]{2}$')));
      for (final e in r.extras) {
        expect(e.amount, greaterThan(0));
      }
    }
  });
}
