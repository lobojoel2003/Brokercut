import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/money.dart';
import '../../domain/analytics.dart';
import '../../state/app_store.dart';
import '../../theme/app_theme.dart';
import '../format.dart';
import '../loads/load_detail_screen.dart';
import '../widgets/tab_scroll.dart';
import '../widgets/widgets.dart';

class InsightsTab extends StatelessWidget {
  const InsightsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final a = store.analytics;
    final t = a.totals;
    final s = context.semantic;
    final share = t.shareRatio;
    final lanes = a.lanes.where((l) => l.totals.shareRatio != null).toList();
    final maxLaneShare = lanes.fold<double>(0.0, (m, l) => math.max(m, l.totals.shareRatio!));
    final cuts = a.topCuts.take(5).toList();

    return TabScroll(
      title: 'Insights',
      slivers: [
        if (share == null)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: EmptyState(
                icon: Icons.pie_chart_outline,
                title: 'No broker records yet',
                message:
                    'When a broker sends its record of a load, log what the shipper paid. '
                    'Brokercut then shows what each broker kept, load by load and lane by lane.',
              ),
            ),
          )
        else ...[
          SliverPadded(
            child: SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Brokers kept',
                    style: context.text.labelLarge?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    formatPercent(share),
                    style: context.text.displaySmall?.copyWith(color: s.broker),
                  ),
                  Text(
                    'of what shippers paid on ${plural(t.withRecords, 'load')} with records',
                    style: context.text.bodyMedium?.copyWith(
                      color: context.colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SplitBar(carrier: t.carrierPayWithRecords, broker: t.brokerKept, height: 16),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: StatTile(
                          label: 'Shippers paid',
                          value: formatCentsCompact(t.shipperPaid),
                        ),
                      ),
                      Expanded(
                        child: StatTile(
                          label: 'You got',
                          value: formatCentsCompact(t.carrierPayWithRecords),
                          color: s.carrier,
                        ),
                      ),
                      Expanded(
                        child: StatTile(
                          label: 'Brokers kept',
                          value: formatCentsCompact(t.brokerKept),
                          color: s.broker,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          SliverPadded(
            child: SectionCard(
              title: 'Last six months',
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  LegendDot(color: s.carrier, label: 'You'),
                  const SizedBox(width: 10),
                  LegendDot(color: s.broker, label: 'Broker'),
                ],
              ),
              child: MonthBars(months: a.months(), labelFor: monthShort.format),
            ),
          ),
          SliverPadded(
            child: SectionCard(
              title: 'By lane',
              child: Column(
                children: [
                  for (final lane in lanes.take(8))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: LaneText.key(lane.key, style: context.text.titleSmall),
                              ),
                              Text(
                                formatPercent(lane.totals.shareRatio!),
                                style: context.text.titleSmall?.copyWith(
                                  color: s.broker,
                                  fontFeatures: tabular,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ShareMeter(
                            ratio: lane.totals.shareRatio!,
                            max: math.max(maxLaneShare, 0.3),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            [
                              plural(lane.loads, 'load'),
                              if (lane.shipperRatePerMile != null)
                                'shipper ${formatRatePerMile(lane.shipperRatePerMile!)}',
                              if (lane.carrierRatePerMile != null)
                                'you ${formatRatePerMile(lane.carrierRatePerMile!)}',
                            ].join('  ·  '),
                            style: context.text.labelSmall?.copyWith(
                              color: context.colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          SliverPadded(
            child: SectionCard(
              title: 'Biggest cuts',
              padding: const EdgeInsets.fromLTRB(8, 18, 8, 8),
              child: Column(children: [for (final v in cuts) _CutTile(view: v)]),
            ),
          ),
        ],
      ],
    );
  }
}

class _CutTile extends StatelessWidget {
  const _CutTile({required this.view});
  final LoadView view;

  @override
  Widget build(BuildContext context) => ListTile(
    onTap: () =>
        Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => LoadDetailScreen(loadId: view.load.id!))),
    title: LaneText(from: view.load.origin, to: view.load.destination, maxLines: 1),
    subtitle: Text('${view.broker.name}  ·  ${dayMonth.format(view.load.serviceDate)}'),
    trailing: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          formatPercent(view.shareRatio!),
          style: context.text.titleSmall?.copyWith(
            color: context.semantic.broker,
            fontFeatures: tabular,
          ),
        ),
        Text(
          formatCentsWhole(view.brokerShare!),
          style: context.text.labelSmall?.copyWith(color: context.colors.onSurfaceVariant),
        ),
      ],
    ),
  );
}
