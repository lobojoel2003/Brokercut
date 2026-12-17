// Renders the README screenshots from the real widgets with sample data.
//
//   BROKERCUT_SCREENSHOTS=1 flutter test test/screenshots_test.dart
//
// Images are written to docs/images/screenshots/. Skipped in normal runs.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:brokercut/src/app.dart';
import 'package:brokercut/src/data/models.dart';
import 'package:brokercut/src/data/sample_data.dart';
import 'package:brokercut/src/letters/letter_library.dart';
import 'package:brokercut/src/ratecon/ratecon_parser.dart';
import 'package:brokercut/src/state/app_store.dart';
import 'package:brokercut/src/ui/home_shell.dart';
import 'package:brokercut/src/ui/loads/load_detail_screen.dart';
import 'package:brokercut/src/ui/loads/load_form_screen.dart';
import 'package:brokercut/src/ui/requests/compose_letter_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

final bool _enabled = Platform.environment['BROKERCUT_SCREENSHOTS'] == '1';
const _out = 'docs/images/screenshots';

String _flutterRoot() {
  final env = Platform.environment['FLUTTER_ROOT'];
  if (env != null) return env;
  // .../flutter/bin/cache/dart-sdk/bin/dart
  return File(Platform.resolvedExecutable).parent.parent.parent.parent.parent.path;
}

Future<void> _loadFonts() async {
  final fonts = '${_flutterRoot()}/bin/cache/artifacts/material_fonts';
  final roboto = FontLoader('Roboto');
  for (final f in ['Regular', 'Medium', 'Bold', 'Black', 'Light']) {
    final bytes = File('$fonts/Roboto-$f.ttf').readAsBytesSync();
    roboto.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await roboto.load();
  final icons = FontLoader('MaterialIcons');
  icons.addFont(
    Future.value(ByteData.view(File('$fonts/MaterialIcons-Regular.otf').readAsBytesSync().buffer)),
  );
  await icons.load();
}

Future<void> _shoot(WidgetTester tester, String name) async {
  await tester.pumpAndSettle();
  final element = find.byType(MaterialApp).evaluate().single;
  await tester.runAsync(() async {
    final image = await captureImage(element);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    Directory(_out).createSync(recursive: true);
    File('$_out/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}

Future<void> _pump(WidgetTester tester, AppStore store, Widget home, {bool dark = false}) async {
  await tester.pumpWidget(
    BrokercutApp(
      store: store,
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      initialTab: home is HomeShell ? home.initialTab : 0,
    ),
  );
  await tester.pumpAndSettle();
  if (home is! HomeShell) {
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(PageRouteBuilder<void>(pageBuilder: (_, _, _) => home));
  }
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    if (_enabled) await _loadFonts();
  });

  void shot(String name, Future<void> Function(WidgetTester t) body) {
    testWidgets(name, (tester) async {
      tester.view.physicalSize = const Size(1170, 2532); // 390 x 844 at 3x
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await body(tester);
      await _shoot(tester, name);
    }, skip: !_enabled);
  }

  shot('01-welcome', (t) async {
    final store = await makeStore();
    await t.pumpWidget(BrokercutApp(store: store));
  });

  shot('02-loads', (t) async {
    final store = await makeStore(sample: true);
    await store.repository.setSetting(SettingKeys.sample, null);
    await store.reload();
    await _pump(t, store, const HomeShell());
  });

  shot('03-scan-review', (t) async {
    final store = await makeStore(sample: true);
    final parsed = store.parser.parse(
      File('test/fixtures/ratecons/keyvalue.txt').readAsStringSync(),
      carrier: SampleData.profile,
    );
    // Show one field flagged for review, as a real scan often does.
    parsed.confidence[RateConField.brokerContact] = 0.6;
    await _pump(t, store, LoadFormScreen(scanned: parsed, sourceText: 'scan'));
  });

  shot('04-load-detail', (t) async {
    final store = await makeStore(sample: true);
    final view = store.analytics.views.firstWhere(
      (v) => v.hasRecord && v.broker.name.startsWith('Ironbark') && v.load.extras.length > 1,
    );
    await _pump(t, store, LoadDetailScreen(loadId: view.load.id!));
  });

  shot('05-records-request', (t) async {
    final store = await makeStore(sample: true);
    final view = store.analytics.views.firstWhere((v) => v.requests.isEmpty);
    await _pump(
      t,
      store,
      ComposeLetterScreen(loadId: view.load.id!, templateId: LetterIds.request),
    );
  });

  shot('06-requests', (t) async {
    final store = await makeStore(sample: true);
    await _pump(t, store, const HomeShell(initialTab: 1));
  });

  shot('07-insights', (t) async {
    final store = await makeStore(sample: true);
    await _pump(t, store, const HomeShell(initialTab: 2));
  });

  shot('08-scorecard', (t) async {
    final store = await makeStore(sample: true);
    await _pump(t, store, const HomeShell(initialTab: 3));
  });

  shot('09-loads-dark', (t) async {
    final store = await makeStore(sample: true);
    await store.repository.setSetting(SettingKeys.sample, null);
    await store.reload();
    await _pump(t, store, const HomeShell(), dark: true);
  });

  shot('10-detail-dark', (t) async {
    final store = await makeStore(sample: true);
    final view = store.analytics.views.firstWhere(
      (v) => v.latestRequest?.phaseAt(store.now) == RequestPhase.overdue,
    );
    await _pump(t, store, LoadDetailScreen(loadId: view.load.id!), dark: true);
  });
}
