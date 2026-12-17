import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/money.dart';
import '../../domain/analytics.dart';
import '../../state/app_store.dart';
import '../../theme/app_theme.dart';
import '../format.dart';
import '../home_shell.dart';
import '../settings/profile_screen.dart';
import '../widgets/tab_scroll.dart';
import '../widgets/widgets.dart';
import 'add_load_sheet.dart';
import 'load_card.dart';

class LoadsTab extends StatelessWidget {
  const LoadsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final a = store.analytics;
    final views = a.views;
    final overdue = a.overdueCount(store.requests);
    final unrequested = views.where((v) => v.requests.isEmpty && !v.hasRecord).length;

    // Group loads by month of service.
    final groups = <DateTime, List<LoadView>>{};
    for (final v in views) {
      final d = v.load.serviceDate;
      groups.putIfAbsent(DateTime(d.year, d.month), () => []).add(v);
    }

    return TabScroll(
      title: 'Loads',
      slivers: [
        if (views.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: EmptyState(
                title: 'Snap your first rate confirmation',
                message:
                    'Brokercut reads the broker, lane, rate and extras for you. '
                    'Everything stays on this phone.',
                actions: [
                  FilledButton.icon(
                    onPressed: () => showAddLoadSheet(context),
                    icon: const Icon(Icons.document_scanner_outlined),
                    label: const Text('Add a load'),
                  ),
                  if (!store.showingSampleData)
                    TextButton(
                      onPressed: store.loadSampleData,
                      child: const Text('Explore with sample data'),
                    ),
                ],
              ),
            ),
          )
        else ...[
          if (store.showingSampleData)
            SliverPadded(
              child: NoticeBanner(
                icon: Icons.science_outlined,
                text: 'You are looking at sample data. Erase it in Settings when you are ready.',
              ),
            ),
          if (!store.profile.isComplete)
            SliverPadded(
              child: NoticeBanner(
                icon: Icons.badge_outlined,
                text: 'Add your company and MC number so letters are signed correctly.',
                onTap: () =>
                    Navigator.of(context)
                        .push(MaterialPageRoute<void>(builder: (_) => const ProfileScreen())),
              ),
            ),
          SliverPadded(
            child: _MonthSummary(totals: a.thisMonth, overall: a.totals),
          ),
          if (overdue > 0 || unrequested > 0)
            SliverPadded(
              child: NoticeBanner(
                icon: overdue > 0 ? Icons.hourglass_bottom : Icons.outgoing_mail,
                color: overdue > 0 ? context.semantic.bad : null,
                text: overdue > 0
                    ? '${plural(overdue, 'records request')} overdue. Time to follow up.'
                    : '${plural(unrequested, 'load')} without a records request.',
                onTap: overdue > 0 ? () => HomeShell.of(context)?.goTo(1) : null,
              ),
            ),
          for (final entry in groups.entries) ...[
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    Text(
                      monthYear.format(entry.key),
                      style: context.text.titleSmall?.copyWith(
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      formatCentsWhole(entry.value.fold(0, (s, v) => s + v.carrierPay)),
                      style: context.text.labelLarge?.copyWith(
                        color: context.colors.onSurfaceVariant,
                        fontFeatures: tabular,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: kPagePadding,
              sliver: SliverList.separated(
                itemCount: entry.value.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, i) => LoadCard(view: entry.value[i]),
              ),
            ),
          ],
        ],
      ],
    );
  }
}

class _MonthSummary extends StatelessWidget {
  const _MonthSummary({required this.totals, required this.overall});
  final ShareTotals totals;
  final ShareTotals overall;

  @override
  Widget build(BuildContext context) {
    final s = context.semantic;
    final share = overall.shareRatio;
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'This month',
            style: context.text.labelLarge?.copyWith(color: context.colors.onSurfaceVariant),
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(formatCentsWhole(totals.carrierPay), style: context.text.displaySmall),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  plural(totals.loads, 'load'),
                  style: context.text.titleSmall?.copyWith(color: context.colors.onSurfaceVariant),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (share != null) ...[
            SplitBar(
              carrier: overall.carrierPayWithRecords,
              broker: overall.brokerKept,
              height: 12,
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 14,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                LegendDot(color: s.carrier, label: 'You ${formatPercent(1 - share)}'),
                LegendDot(color: s.broker, label: 'Broker ${formatPercent(share)}'),
                Text(
                  'across ${plural(overall.withRecords, 'load')} with records',
                  style: context.text.labelSmall?.copyWith(color: context.colors.onSurfaceVariant),
                ),
              ],
            ),
          ] else
            Text(
              'Request broker records to see how much of the shipper\'s money reached your truck.',
              style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
            ),
        ],
      ),
    );
  }
}
