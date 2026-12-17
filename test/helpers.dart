import 'dart:convert';
import 'dart:io';

import 'package:brokercut/src/data/database.dart';
import 'package:brokercut/src/data/repository.dart';
import 'package:brokercut/src/letters/letter_library.dart';
import 'package:brokercut/src/letters/letter_template.dart';
import 'package:brokercut/src/ratecon/document_reader.dart';
import 'package:brokercut/src/ratecon/ratecon_template.dart';
import 'package:brokercut/src/state/app_store.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// The date tests and screenshots treat as "today": Thursday, Dec 17, 2026.
final DateTime kTestNow = DateTime(2026, 12, 17, 10, 30);

LetterLibrary loadLetters() {
  final index =
      jsonDecode(File('assets/letters/index.json').readAsStringSync()) as Map<String, Object?>;
  return LetterLibrary([
    for (final f in (index['templates'] as List).cast<String>())
      LetterTemplate.parse(File('assets/letters/$f').readAsStringSync()),
  ]);
}

RateConTemplateSet loadRateConTemplates({List<String> extra = const []}) {
  final index = jsonDecode(
    File('assets/ratecon_templates/index.json').readAsStringSync(),
  ) as Map<String, Object?>;
  final paths = [
    for (final f in (index['templates'] as List).cast<String>()) 'assets/ratecon_templates/$f',
    ...extra,
  ];
  return RateConTemplateSet([
    for (final p in paths)
      RateConTemplate.fromJson(jsonDecode(File(p).readAsStringSync()) as Map<String, Object?>),
  ]);
}

/// Reads fixture text instead of running OCR.
class FakeDocumentReader implements DocumentReader {
  FakeDocumentReader([this.text = '']);
  String text;

  @override
  Future<String> readImage(String path) async => text;

  @override
  Future<String> readPdf(String path) async => text;
}

/// Opens a private in-memory database. The no-isolate factory keeps every
/// call on the test's own event loop, so it also works inside testWidgets.
Future<Database> openTestDatabase() {
  sqfliteFfiInit();
  return databaseFactoryFfiNoIsolate.openDatabase(
    inMemoryDatabasePath,
    options: brokercutDatabaseOptions(singleInstance: false),
  );
}

Future<AppStore> makeStore({DateTime? now, bool sample = false, DocumentReader? reader}) async {
  final store = AppStore(
    repository: Repository(await openTestDatabase()),
    letters: loadLetters(),
    templates: loadRateConTemplates(),
    reader: reader ?? FakeDocumentReader(),
    clock: () => now ?? kTestNow,
  );
  await store.reload();
  if (sample) await store.loadSampleData();
  return store;
}
