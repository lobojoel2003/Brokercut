import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/models.dart';
import '../../state/app_store.dart';
import '../../theme/app_theme.dart';
import '../format.dart';
import '../loads/load_detail_screen.dart';
import '../widgets/tab_scroll.dart';
import '../widgets/widgets.dart';

enum _Filter { open, overdue, answered, all }

class RequestsTab extends StatefulWidget {
  const RequestsTab({super.key});

  @override
  State<RequestsTab> createState() => _RequestsTabState();
}

class _RequestsTabState extends State<RequestsTab> {
  _Filter _filter = _Filter.open;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final now = store.now;
    final all = store.requests;

    bool keep(RecordRequest r) {
      final phase = r.phaseAt(now);
      return switch (_filter) {
        _Filter.open => r.outcome == RequestOutcome.pending,
        _Filter.overdue => phase == RequestPhase.overdue,
        _Filter.answered => r.outcome.isClosed,
        _Filter.all => true,
      };
    }

    final shown = all.where(keep).toList()
      ..sort((a, b) {
        if (_filter == _Filter.open || _filter == _Filter.overdue) {
          return a.dueAt.compareTo(b.dueAt);
        }
        return b.sentAt.compareTo(a.sentAt);
      });

    final open = all.where((r) => r.outcome == RequestOutcome.pending).length;
    final overdue = all.where((r) => r.phaseAt(now) == RequestPhase.overdue).length;
    final answered = all.where((r) => r.outcome.isAnswered).length;

    return TabScroll(
      title: 'Requests',
      slivers: [
        if (all.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: EmptyState(
                icon: Icons.outgoing_mail,
                title: 'No records requests yet',
                message:
                    'Open a load and tap “Send records request”. Brokercut emails a polite '
                    'letter citing 49 CFR 371.3 and counts down the five business days '
                    'FMCSA has proposed for a reply.',
              ),
            ),
          )
        else ...[
          SliverPadded(
            child: SectionCard(
              child: Row(
                children: [
                  Expanded(
                    child: StatTile(label: 'Waiting', value: '$open', color: context.semantic.warn),
                  ),
                  Expanded(
                    child: StatTile(
                      label: 'Overdue',
                      value: '$overdue',
                      color: context.semantic.bad,
                    ),
                  ),
                  Expanded(
                    child: StatTile(
                      label: 'Answered',
                      value: '$answered',
                      color: context.semantic.good,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SegmentedButton<_Filter>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: _Filter.open, label: Text('Open')),
                  ButtonSegment(value: _Filter.overdue, label: Text('Overdue')),
                  ButtonSegment(value: _Filter.answered, label: Text('Closed')),
                  ButtonSegment(value: _Filter.all, label: Text('All')),
                ],
                selected: {_filter},
                onSelectionChanged: (s) => setState(() => _filter = s.first),
              ),
            ),
          ),
          if (shown.isEmpty)
            SliverPadded(
              top: 24,
              child: Text(
                switch (_filter) {
                  _Filter.open => 'Nothing waiting. Every request has an answer.',
                  _Filter.overdue => 'No overdue requests. Brokers are answering on time.',
                  _Filter.answered => 'No replies logged yet.',
                  _Filter.all => '',
                },
                textAlign: TextAlign.center,
                style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
              ),
            )
          else
            SliverPadding(
              padding: kPagePadding,
              sliver: SliverList.separated(
                itemCount: shown.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, i) => _RequestTile(request: shown[i], now: now),
              ),
            ),
        ],
      ],
    );
  }
}

class _RequestTile extends StatelessWidget {
  const _RequestTile({required this.request, required this.now});
  final RecordRequest request;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final store = context.read<AppStore>();
    final load = store.loadById(request.loadId);
    final broker = store.brokerById(request.brokerId);
    if (load == null || broker == null) return const SizedBox.shrink();
    final phase = request.phaseAt(now);
    final s = context.semantic;
    final color = switch (phase) {
      RequestPhase.open || RequestPhase.dueToday => s.warn,
      RequestPhase.answeredOnTime => s.good,
      RequestPhase.answeredLate => s.warn,
      _ => s.bad,
    };
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () =>
            Navigator.of(context)
                .push(MaterialPageRoute<void>(builder: (_) => LoadDetailScreen(loadId: load.id!))),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              ClockRing(
                elapsed: request.businessDaysElapsed(now),
                window: store.windowDays,
                color: color,
                size: 52,
                label: switch (phase) {
                  RequestPhase.waiver || RequestPhase.refused => '!',
                  RequestPhase.answeredOnTime || RequestPhase.answeredLate => '✓',
                  _ => null,
                },
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      broker.name,
                      style: context.text.titleSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    LaneText(
                      from: load.origin,
                      to: load.destination,
                      suffix: load.reference == null ? null : '  ·  #${load.reference}',
                      style: context.text.bodySmall?.copyWith(
                        color: context.colors.onSurfaceVariant,
                      ),
                      maxLines: 1,
                    ),
                    const SizedBox(height: 8),
                    StatusPill.forPhase(context, phase, requestStatus(request, now)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
