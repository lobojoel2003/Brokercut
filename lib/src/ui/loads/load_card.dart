import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/money.dart';
import '../../domain/analytics.dart';
import '../../state/app_store.dart';
import '../../theme/app_theme.dart';
import '../format.dart';
import '../widgets/widgets.dart';
import 'load_detail_screen.dart';

/// One load in a list: lane, broker, pay and where the broker's record stands.
class LoadCard extends StatelessWidget {
  const LoadCard({super.key, required this.view});
  final LoadView view;

  @override
  Widget build(BuildContext context) {
    final now = context.select<AppStore, DateTime>((s) => s.analytics.now);
    final load = view.load;
    final s = context.semantic;
    final req = view.latestRequest;

    final Widget footer;
    if (view.hasRecord) {
      footer = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SplitBar(carrier: view.carrierPay, broker: view.brokerShare!),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                'Broker kept ${formatPercent(view.shareRatio!)}',
                style: context.text.labelLarge?.copyWith(color: s.broker),
              ),
              const Spacer(),
              Text(
                '${formatCentsWhole(view.brokerShare!)} of ${formatCentsWhole(view.shipperTotal!)}',
                style: context.text.labelMedium?.copyWith(
                  color: context.colors.onSurfaceVariant,
                  fontFeatures: tabular,
                ),
              ),
            ],
          ),
        ],
      );
    } else if (req != null) {
      footer = Align(
        alignment: Alignment.centerLeft,
        child: StatusPill.forPhase(context, req.phaseAt(now), requestStatus(req, now)),
      );
    } else {
      footer = Align(
        alignment: Alignment.centerLeft,
        child: StatusPill.forPhase(context, null, 'No records request yet'),
      );
    }

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () =>
            Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => LoadDetailScreen(loadId: load.id!))),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: LaneText(
                      from: load.origin,
                      to: load.destination,
                      style: context.text.titleMedium,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    formatCentsWhole(view.carrierPay),
                    style: context.text.titleMedium?.copyWith(fontFeatures: tabular),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                [
                  view.broker.name,
                  dayMonth.format(load.serviceDate),
                  if (load.reference != null) '#${load.reference}',
                ].join('  ·  '),
                style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 12),
              footer,
            ],
          ),
        ),
      ),
    );
  }
}
