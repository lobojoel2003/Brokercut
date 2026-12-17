import 'package:brokercut/src/app.dart';
import 'package:brokercut/src/ui/loads/load_detail_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

void main() {
  testWidgets('first run shows the welcome screen', (tester) async {
    final store = await makeStore();
    await tester.pumpWidget(BrokercutApp(store: store));
    await tester.pumpAndSettle();
    expect(find.text('Set up my company'), findsOneWidget);
    expect(find.text('Explore with sample data'), findsOneWidget);
  });

  testWidgets('sample data fills every tab', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final store = await makeStore();
    await tester.pumpWidget(BrokercutApp(store: store));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Explore with sample data'));
    await tester.tap(find.text('Explore with sample data'));
    await tester.pumpAndSettle();

    expect(find.text('Loads'), findsWidgets);
    expect(find.text('Add load'), findsOneWidget);
    expect(find.textContaining('sample data'), findsOneWidget);

    await tester.tap(find.text('Requests').last);
    await tester.pumpAndSettle();
    expect(find.text('Waiting'), findsOneWidget);

    await tester.tap(find.text('Insights').last);
    await tester.pumpAndSettle();
    expect(find.text('Brokers kept'), findsWidgets);
    expect(find.text('By lane'), findsOneWidget);

    await tester.tap(find.text('Scorecard').last);
    await tester.pumpAndSettle();
    expect(find.text('Ironbark Freight Partners'), findsOneWidget);
    expect(find.text('Answers on time'), findsOneWidget);
  });

  testWidgets('a load with a record shows the broker cut', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final store = await makeStore(sample: true);
    final view = store.analytics.views.firstWhere((v) => v.hasRecord);
    await tester.pumpWidget(BrokercutApp(store: store));
    await tester.pumpAndSettle();
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.push(MaterialPageRoute<void>(builder: (_) => LoadDetailScreen(loadId: view.load.id!)));
    await tester.pumpAndSettle();
    expect(find.text("The broker's cut"), findsOneWidget);
    expect(find.text('Broker kept'), findsOneWidget);
    expect(find.text('Records request'), findsOneWidget);
  });
}
