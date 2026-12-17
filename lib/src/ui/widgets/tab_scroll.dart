import 'package:material_ui/material_ui.dart';

import '../settings/settings_screen.dart';

/// Scroll view with a large collapsing title and a settings button, shared by
/// the main tabs.
class TabScroll extends StatelessWidget {
  const TabScroll({super.key, required this.title, required this.slivers, this.subtitle});

  final String title;
  final String? subtitle;
  final List<Widget> slivers;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverAppBar.large(
          title: Text(title),
          actions: [
            IconButton(
              tooltip: 'Settings',
              icon: const Icon(Icons.settings_outlined),
              onPressed: () =>
                  Navigator.of(context)
                      .push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen())),
            ),
            const SizedBox(width: 4),
          ],
        ),
        ...slivers,
        const SliverToBoxAdapter(child: SizedBox(height: 120)),
      ],
    );
  }
}

/// Horizontal padding used by every tab.
const EdgeInsets kPagePadding = EdgeInsets.symmetric(horizontal: 16);

class SliverPadded extends StatelessWidget {
  const SliverPadded({super.key, required this.child, this.top = 0, this.bottom = 12});
  final Widget child;
  final double top;
  final double bottom;

  @override
  Widget build(BuildContext context) => SliverPadding(
    padding: EdgeInsets.fromLTRB(16, top, 16, bottom),
    sliver: SliverToBoxAdapter(child: child),
  );
}
