import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/money.dart';
import '../../domain/analytics.dart';
import '../../state/app_store.dart';
import '../../theme/app_theme.dart';
import '../widgets/tab_scroll.dart';
import '../widgets/widgets.dart';
import 'broker_screen.dart';

class ScorecardTab extends StatelessWidget {
  const ScorecardTab({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final scores = store.analytics.scores;
    return TabScroll(
      title: 'Scorecard',
      slivers: [
        if (scores.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: EmptyState(
                icon: Icons.leaderboard_outlined,
                title: 'Brokers show up here',
                message:
                    'Each broker gets a grade for how it handles records requests: '
                    'who answers on time, who stalls, and who asks for a waiver.',
              ),
            ),
          )
        else ...[
          SliverPadded(
            child: Text(
              'Graded on records requests: on time earns full marks; late, partial, '
              'waiver requests, refusals and overdue requests cost points.',
              style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
            ),
          ),
          SliverPadding(
            padding: kPagePadding,
            sliver: SliverList.separated(
              itemCount: scores.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, i) => BrokerScoreCard(score: scores[i]),
            ),
          ),
        ],
      ],
    );
  }
}

class BrokerScoreCard extends StatelessWidget {
  const BrokerScoreCard({super.key, required this.score});
  final BrokerScore score;

  @override
  Widget build(BuildContext context) {
    final s = context.semantic;
    final share = score.totals.shareRatio;
    final verdictColor = GradeBadge.colorFor(context, score.grade);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => BrokerScreen(brokerId: score.broker.id!))),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  GradeBadge(grade: score.grade),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          score.broker.name,
                          style: context.text.titleMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          score.verdict,
                          style: context.text.labelLarge?.copyWith(color: verdictColor),
                        ),
                      ],
                    ),
                  ),
                  if (share != null)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          formatPercent(share),
                          style: context.text.titleMedium?.copyWith(
                            color: s.broker,
                            fontFeatures: tabular,
                          ),
                        ),
                        Text(
                          'avg cut',
                          style: context.text.labelSmall?.copyWith(
                            color: context.colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _Metric(
                    icon: Icons.check_circle_outline,
                    text: 'Answered ${score.answered}/${score.requests.length}',
                    color: score.answered > 0 ? s.good : null,
                  ),
                  if (score.avgResponseDays != null)
                    _Metric(
                      icon: Icons.timer_outlined,
                      text: 'Avg ${score.avgResponseDays!.toStringAsFixed(1)} business days',
                    ),
                  if (score.stalled > 0)
                    _Metric(
                      icon: Icons.hourglass_bottom,
                      text: 'Stalled ${score.stalled}',
                      color: s.bad,
                    ),
                  if (score.waivers > 0)
                    _Metric(
                      icon: Icons.gpp_maybe_outlined,
                      text: 'Waiver asks ${score.waivers}',
                      color: s.bad,
                    ),
                  if (score.refused > 0)
                    _Metric(icon: Icons.block, text: 'Refused ${score.refused}', color: s.bad),
                  if (score.open > 0)
                    _Metric(icon: Icons.schedule, text: 'Waiting ${score.open}', color: s.warn),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.icon, required this.text, this.color});
  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.colors.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: context.colors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: c),
          const SizedBox(width: 6),
          Text(text, style: context.text.labelMedium?.copyWith(color: color == null ? null : c)),
        ],
      ),
    );
  }
}
