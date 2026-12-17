import 'package:brokercut/src/data/models.dart';
import 'package:brokercut/src/letters/letter_library.dart';
import 'package:brokercut/src/letters/letter_template.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';

void main() {
  group('renderTemplate', () {
    test('fills variables and drops empty sections', () {
      const t = 'Hi{{#name}} {{name}}{{/name}}!{{^name}} Who are you?{{/name}}';
      expect(renderTemplate(t, {'name': 'Dana'}), 'Hi Dana!');
      expect(renderTemplate(t, {}), 'Hi! Who are you?');
    });

    test('resolves nested sections with different keys', () {
      const t = '{{#a}}A{{#b}} and B{{/b}}{{/a}}';
      expect(renderTemplate(t, {'a': '1', 'b': '1'}), 'A and B');
      expect(renderTemplate(t, {'a': '1'}), 'A');
      expect(renderTemplate(t, {'b': '1'}), '');
    });

    test('collapses blank lines left by empty sections', () {
      expect(renderTemplate('one\n{{#x}}two{{/x}}\n\n\nthree', {}), 'one\n\nthree');
    });
  });

  group('LetterTemplate.parse', () {
    test('reads front matter', () {
      final t = LetterTemplate.parse(
        '---\nid: a\nversion: 1.2.3\ntitle: T\nsubject: S {{x}}\n---\nBody {{x}}',
      );
      expect(t.key, 'a@1.2.3');
      final letter = t.render({'x': 'here'});
      expect(letter.subject, 'S here');
      expect(letter.body, 'Body here');
    });

    test('rejects bad versions and missing fields', () {
      expect(
        () => LetterTemplate.parse('---\nid: a\nversion: 1\ntitle: T\nsubject: S\n---\nB'),
        throwsA(isA<LetterTemplateException>()),
      );
      expect(
        () => LetterTemplate.parse('no front matter'),
        throwsA(isA<LetterTemplateException>()),
      );
      expect(
        () => LetterTemplate.parse('---\nid: a\nversion: 1.0.0\nsubject: S\n---\nB'),
        throwsA(isA<LetterTemplateException>()),
      );
    });
  });

  test('compareVersions orders numerically', () {
    expect(compareVersions('1.10.0', '1.9.9'), greaterThan(0));
    expect(compareVersions('2.0.0', '2.0.0'), 0);
    expect(compareVersions('0.9.0', '1.0.0'), lessThan(0));
  });

  group('bundled letters', () {
    final library = loadLetters();
    final values = letterValues(
      carrier: const CarrierProfile(
        companyName: 'Lone Pine Trucking LLC',
        contactName: 'Sam Rivera',
        mcNumber: '000123',
        dotNumber: '0001234',
        email: 'sam@lonepine.example',
        phone: '(555) 010-4477',
      ),
      broker: Broker(
        name: 'Ironbark Freight Partners',
        mcNumber: '000412',
        contactName: 'Dana Okafor',
        createdAt: kTestNow,
      ),
      load: Load(
        id: 1,
        brokerId: 1,
        reference: 'IB-48210',
        originCity: 'Atlanta',
        originState: 'GA',
        destCity: 'Dallas',
        destState: 'TX',
        pickupDate: DateTime(2026, 12, 8),
        linehaul: 195000,
        createdAt: kTestNow,
        updatedAt: kTestNow,
      ),
      today: kTestNow,
      dueDate: DateTime(2026, 12, 24),
      windowDays: 5,
      original: RecordRequest(
        loadId: 1,
        brokerId: 1,
        templateId: LetterIds.request,
        templateVersion: '1.0.0',
        sentAt: DateTime(2026, 12, 1),
        dueAt: DateTime(2026, 12, 8),
      ),
    );

    test('ships the three letters the app uses', () {
      expect(
        library.ids,
        containsAll([LetterIds.request, LetterIds.followUp, LetterIds.waiverReply]),
      );
    });

    for (final id in [LetterIds.request, LetterIds.followUp, LetterIds.waiverReply]) {
      test('$id renders with no leftover placeholders', () {
        final letter = library.template(id).render(values);
        expect(letter.subject, isNot(contains('{{')));
        expect(letter.body, isNot(contains('{{')));
        expect(letter.body, contains('371.3'));
        expect(letter.body, contains('Sam Rivera'));
        expect(letter.body, contains('MC 000123 · USDOT 0001234'));
        expect(letter.subject, contains('IB-48210'));
      });
    }

    test('the first request lists the 371.3(a) record contents and the due date', () {
      final body = library.template(LetterIds.request).render(values).body;
      expect(body, contains('Hello Dana Okafor,'));
      expect(body, contains('freight charges you collected'));
      expect(body, contains('Thursday, December 24, 2026'));
      expect(body, contains('5 business days'));
    });

    test('a load without a reference still reads naturally', () {
      final v = {...values, 'load.reference': ''};
      final letter = library.template(LetterIds.request).render(v);
      expect(letter.subject, 'Records request under 49 CFR 371.3: Atlanta, GA to Dallas, TX');
      expect(letter.body, contains('(no reference number)'));
    });
  });
}
