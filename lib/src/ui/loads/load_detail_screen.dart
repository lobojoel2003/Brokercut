import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/money.dart';
import '../../data/models.dart';
import '../../domain/analytics.dart';
import '../../letters/letter_library.dart';
import '../../state/app_store.dart';
import '../../theme/app_theme.dart';
import '../format.dart';
import '../requests/compose_letter_screen.dart';
import '../requests/log_reply_screen.dart';
import '../requests/send_letter.dart';
import '../widgets/widgets.dart';
import 'load_form_screen.dart';

class LoadDetailScreen extends StatelessWidget {
  const LoadDetailScreen({super.key, required this.loadId, this.justAdded = false});

  final int loadId;
  final bool justAdded;

  Future<void> _delete(BuildContext context) async {
    final store = context.read<AppStore>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this load?'),
        content: const Text('Its records requests and broker record are deleted too.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      Navigator.of(context).pop();
      await store.deleteLoad(loadId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final view = store.viewFor(loadId);
    if (view == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('This load was deleted.')),
      );
    }
    final load = view.load;
    final now = store.now;

    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: 'Edit',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () =>
                Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: (_) => LoadFormScreen(existing: load))),
          ),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'delete') _delete(context);
              if (v == 'record') {
                Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: (_) => LogReplyScreen(loadId: loadId)));
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'record', child: Text('Enter broker numbers')),
              const PopupMenuItem(value: 'delete', child: Text('Delete load')),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
        children: [
          if (justAdded && view.requests.isEmpty) ...[
            NoticeBanner(
              icon: Icons.check_circle_outline,
              color: context.semantic.good,
              text: 'Load saved. Next: ask the broker for its record of it.',
            ),
            const SizedBox(height: 16),
          ],
          LaneText(
            from: load.origin,
            to: load.destination,
            style: context.text.headlineSmall,
            maxLines: 3,
          ),
          const SizedBox(height: 6),
          Text(
            [
              view.broker.name,
              if (view.broker.mcNumber != null) view.broker.displayMc,
            ].join('  ·  '),
            style: context.text.titleSmall?.copyWith(color: context.colors.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (load.pickupDate != null)
                _Fact(
                  icon: Icons.upload_outlined,
                  text: 'Picked up ${dayMonth.format(load.pickupDate!)}',
                ),
              if (load.deliveryDate != null)
                _Fact(
                  icon: Icons.download_outlined,
                  text: 'Delivered ${dayMonth.format(load.deliveryDate!)}',
                ),
              if (load.reference != null) _Fact(icon: Icons.tag, text: load.reference!),
              if (load.miles != null) _Fact(icon: Icons.route_outlined, text: '${load.miles} mi'),
              if (load.equipment != null)
                _Fact(icon: Icons.rv_hookup_outlined, text: load.equipment!),
            ],
          ),
          const SizedBox(height: 20),
          _CutCard(view: view),
          const SizedBox(height: 12),
          _RequestCard(view: view, now: now, windowDays: store.windowDays),
          const SizedBox(height: 12),
          _PayCard(load: load),
          if (load.sourceText != null) ...[
            const SizedBox(height: 12),
            Card(
              child: ExpansionTile(
                shape: const Border(),
                leading: const Icon(Icons.document_scanner_outlined),
                title: const Text('Scanned text'),
                subtitle: const Text('What Brokercut read from the rate confirmation'),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [
                  SelectableText(
                    load.sourceText!,
                    style: context.text.bodySmall?.copyWith(fontFamily: 'monospace'),
                  ),
                ],
              ),
            ),
          ],
          if (load.notes != null) ...[
            const SizedBox(height: 12),
            SectionCard(title: 'Notes', child: Text(load.notes!)),
          ],
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: context.colors.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: context.colors.onSurfaceVariant),
        const SizedBox(width: 6),
        Text(text, style: context.text.labelMedium),
      ],
    ),
  );
}

class _CutCard extends StatelessWidget {
  const _CutCard({required this.view});
  final LoadView view;

  @override
  Widget build(BuildContext context) {
    final s = context.semantic;
    if (!view.hasRecord) {
      return SectionCard(
        title: 'The broker\'s cut',
        child: Text(
          view.requests.isEmpty
              ? 'Ask the broker for its record of this load. Once it arrives, '
                    'you\'ll see exactly what the shipper paid and what the broker kept.'
              : 'Waiting on the broker\'s record. When it arrives, log the reply '
                    'and the split shows up here.',
          style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
        ),
      );
    }
    final share = view.brokerShare!;
    final total = view.shipperTotal!;
    final ratio = view.shareRatio!;
    return SectionCard(
      title: 'The broker\'s cut',
      trailing: Text(
        formatPercent(ratio),
        style: context.text.headlineSmall?.copyWith(color: s.broker, fontFeatures: tabular),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SplitBar(carrier: view.carrierPay, broker: share, height: 16),
          const SizedBox(height: 14),
          AmountRow(label: 'Shipper paid', value: formatCents(total)),
          AmountRow(
            label: 'You got',
            value: formatCents(view.carrierPay),
            leading: LegendDot(color: s.carrier, label: ''),
          ),
          AmountRow(
            label: 'Broker kept',
            value: formatCents(share),
            strong: true,
            color: s.broker,
            leading: LegendDot(color: s.broker, label: ''),
          ),
          if (view.shipperRatePerMile != null && view.load.carrierRatePerMile != null) ...[
            const Divider(height: 24),
            AmountRow(label: 'Shipper rate', value: formatRatePerMile(view.shipperRatePerMile!)),
            AmountRow(label: 'Your rate', value: formatRatePerMile(view.load.carrierRatePerMile!)),
          ],
          if (view.record?.carrierPaidOn != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Broker\'s record shows you were paid on ${dayMonthYear.format(view.record!.carrierPaidOn!)}.',
                style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
              ),
            ),
        ],
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({required this.view, required this.now, required this.windowDays});
  final LoadView view;
  final DateTime now;
  final int windowDays;

  @override
  Widget build(BuildContext context) {
    final req = view.latestRequest;
    final s = context.semantic;
    final load = view.load;

    if (req == null) {
      return SectionCard(
        title: 'Records request',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '49 CFR 371.3 lets you review the broker\'s record of this load. '
              'One tap emails a polite request and starts a $windowDays-business-day clock.',
              style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => sendRecordsRequest(context, load),
              icon: const Icon(Icons.send),
              label: const Text('Send records request'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      ComposeLetterScreen(loadId: load.id!, templateId: LetterIds.request),
                ),
              ),
              child: const Text('Preview the letter first'),
            ),
          ],
        ),
      );
    }

    final phase = req.phaseAt(now);
    final elapsed = req.businessDaysElapsed(now);
    final ringColor = switch (phase) {
      RequestPhase.open || RequestPhase.dueToday => s.warn,
      RequestPhase.answeredOnTime => s.good,
      RequestPhase.answeredLate => s.warn,
      _ => s.bad,
    };

    return SectionCard(
      title: 'Records request',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ClockRing(
                elapsed: elapsed,
                window: windowDays,
                color: ringColor,
                size: 56,
                label:
                    req.outcome.isClosed &&
                        phase != RequestPhase.answeredLate &&
                        phase != RequestPhase.answeredOnTime
                    ? '!'
                    : null,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StatusPill.forPhase(context, phase, requestStatus(req, now)),
                    const SizedBox(height: 6),
                    Text(
                      'Sent ${weekdayDay.format(req.sentAt)} · due ${weekdayDay.format(req.dueAt)}',
                      style: context.text.bodySmall?.copyWith(
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _Timeline(req: req),
          if (req.notes != null) ...[
            const SizedBox(height: 8),
            Text(
              '“${req.notes}”',
              style: context.text.bodySmall?.copyWith(fontStyle: FontStyle.italic),
            ),
          ],
          const SizedBox(height: 14),
          if (req.outcome == RequestOutcome.pending)
            FilledButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => LogReplyScreen(loadId: load.id!, requestId: req.id),
                ),
              ),
              icon: const Icon(Icons.mark_email_read_outlined),
              label: const Text('Log the broker\'s reply'),
            ),
          if (phase == RequestPhase.overdue) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ComposeLetterScreen(
                    loadId: load.id!,
                    templateId: LetterIds.followUp,
                    originalRequestId: req.id,
                  ),
                ),
              ),
              icon: const Icon(Icons.forward_to_inbox),
              label: const Text('Send a follow-up'),
            ),
          ],
          if (phase == RequestPhase.waiver) ...[
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ComposeLetterScreen(
                    loadId: load.id!,
                    templateId: LetterIds.waiverReply,
                    originalRequestId: req.id,
                  ),
                ),
              ),
              icon: const Icon(Icons.reply),
              label: const Text('Reply to the waiver'),
            ),
          ],
          if (req.outcome.isClosed)
            TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => LogReplyScreen(loadId: load.id!, requestId: req.id),
                ),
              ),
              child: const Text('Edit reply'),
            ),
        ],
      ),
    );
  }
}

class _Timeline extends StatelessWidget {
  const _Timeline({required this.req});
  final RecordRequest req;

  @override
  Widget build(BuildContext context) {
    final items = <(IconData, String)>[
      (
        Icons.outgoing_mail,
        'Request sent ${dayMonthYear.format(req.sentAt)} · letter v${req.templateVersion}',
      ),
      if (req.followUps > 0)
        (
          Icons.forward_to_inbox,
          '${plural(req.followUps, 'follow-up')} sent'
              '${req.lastFollowUpAt == null ? '' : ', last ${dayMonthYear.format(req.lastFollowUpAt!)}'}',
        ),
      if (req.respondedAt != null)
        (
          Icons.mark_email_read_outlined,
          '${req.outcome.label} ${dayMonthYear.format(req.respondedAt!)}',
        ),
    ];
    return Column(
      children: [
        for (final (icon, text) in items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Icon(icon, size: 18, color: context.colors.onSurfaceVariant),
                const SizedBox(width: 10),
                Expanded(child: Text(text, style: context.text.bodyMedium)),
              ],
            ),
          ),
      ],
    );
  }
}

class _PayCard extends StatelessWidget {
  const _PayCard({required this.load});
  final Load load;

  @override
  Widget build(BuildContext context) => SectionCard(
    title: 'Your pay',
    child: Column(
      children: [
        AmountRow(label: 'Linehaul', value: formatCents(load.linehaul)),
        for (final e in load.extras) AmountRow(label: e.label, value: formatCents(e.amount)),
        const Divider(height: 20),
        AmountRow(label: 'Total', value: formatCents(load.carrierPay), strong: true),
        if (load.carrierRatePerMile != null)
          AmountRow(label: 'Per mile', value: formatRatePerMile(load.carrierRatePerMile!)),
      ],
    ),
  );
}
