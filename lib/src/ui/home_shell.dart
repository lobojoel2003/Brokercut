import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/app_store.dart';
import 'insights/insights_tab.dart';
import 'loads/add_load_sheet.dart';
import 'loads/loads_tab.dart';
import 'requests/requests_tab.dart';
import 'scorecard/scorecard_tab.dart';

/// Bottom-navigation shell with the four main tabs.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, this.initialTab = 0});

  final int initialTab;

  static HomeShellState? of(BuildContext context) =>
      context.findAncestorStateOfType<HomeShellState>();

  @override
  State<HomeShell> createState() => HomeShellState();
}

class HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  late int _tab = widget.initialTab;

  void goTo(int tab) => setState(() => _tab = tab);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Clocks move while the app sits in the background.
    if (state == AppLifecycleState.resumed) {
      context.read<AppStore>().refreshClock();
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final overdue = store.analytics.overdueCount(store.requests);
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: const [LoadsTab(), RequestsTab(), InsightsTab(), ScorecardTab()],
      ),
      floatingActionButton: _tab == 0
          ? FloatingActionButton.extended(
              onPressed: () => showAddLoadSheet(context),
              icon: const Icon(Icons.document_scanner_outlined),
              label: const Text('Add load'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: goTo,
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.local_shipping_outlined),
            selectedIcon: Icon(Icons.local_shipping),
            label: 'Loads',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: overdue > 0,
              label: Text('$overdue'),
              child: const Icon(Icons.outgoing_mail),
            ),
            selectedIcon: Badge(
              isLabelVisible: overdue > 0,
              label: Text('$overdue'),
              child: const Icon(Icons.mark_email_read),
            ),
            label: 'Requests',
          ),
          const NavigationDestination(
            icon: Icon(Icons.pie_chart_outline),
            selectedIcon: Icon(Icons.pie_chart),
            label: 'Insights',
          ),
          const NavigationDestination(
            icon: Icon(Icons.leaderboard_outlined),
            selectedIcon: Icon(Icons.leaderboard),
            label: 'Scorecard',
          ),
        ],
      ),
    );
  }
}
