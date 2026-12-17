import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/money.dart';
import '../../data/models.dart';
import '../../state/app_store.dart';
import '../../theme/app_theme.dart';
import '../format.dart';
import '../widgets/widgets.dart';

/// Log how the broker answered and, when records arrived, what they show.
///
/// Without a [requestId] this records numbers the broker shared some other
/// way (for example on a settlement statement).
class LogReplyScreen extends StatefulWidget {
  const LogReplyScreen({super.key, required this.loadId, this.requestId});

  final int loadId;
  final int? requestId;

  @override
  State<LogReplyScreen> createState() => _LogReplyScreenState();
}

class _LogReplyScreenState extends State<LogReplyScreen> {
  final _form = GlobalKey<FormState>();
  final shipperPaid = TextEditingController();
  final brokerComp = TextEditingController();
  final notes = TextEditingController();
  late RequestOutcome outcome;
  late DateTime repliedOn;
  DateTime? carrierPaidOn;
  RecordRequest? request;

  @override
  void initState() {
    super.initState();
    final store = context.read<AppStore>();
    request = widget.requestId == null
        ? null
        : store.requests.where((r) => r.id == widget.requestId).firstOrNull;
    outcome = request == null || request!.outcome == RequestOutcome.pending
        ? RequestOutcome.received
        : request!.outcome;
    repliedOn = request?.respondedAt ?? store.now;
    final existing = store.recordForLoad(widget.loadId);
    if (existing != null) {
      shipperPaid.text = centsToInput(existing.shipperPaid);
      brokerComp.text = centsToInput(existing.brokerCompensation);
      carrierPaidOn = existing.carrierPaidOn;
      notes.text = existing.notes ?? '';
    } else {
      notes.text = request?.notes ?? '';
    }
    for (final c in [shipperPaid, brokerComp]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    shipperPaid.dispose();
    brokerComp.dispose();
    notes.dispose();
    super.dispose();
  }

  bool get _hasRecords => outcome.isAnswered || request == null;

  BrokerRecord? _record(int? requestId) {
    if (!_hasRecords) return null;
    final paid = parseCents(shipperPaid.text);
    final comp = parseCents(brokerComp.text);
    if (paid == null && comp == null) return null;
    return BrokerRecord(
      loadId: widget.loadId,
      requestId: requestId,
      shipperPaid: paid,
      brokerCompensation: comp,
      carrierPaidOn: carrierPaidOn,
      receivedAt: repliedOn,
      notes: notes.text,
    );
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final store = context.read<AppStore>();
    final navigator = Navigator.of(context);
    if (request != null) {
      await store.logResponse(
        request!,
        outcome: outcome,
        respondedAt: repliedOn,
        record: _record(request!.id),
        notes: notes.text,
      );
    } else {
      final r = _record(null);
      if (r != null) await store.saveRecord(r);
    }
    navigator.pop();
  }

  Future<void> _pickDate({required bool reply}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: (reply ? repliedOn : carrierPaidOn) ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => reply ? repliedOn = picked : carrierPaidOn = picked);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final load = store.loadById(widget.loadId)!;
    final preview = _record(null);
    final share = preview?.brokerShare(load.carrierPay);
    final total = preview?.shipperTotal(load.carrierPay);
    final s = context.semantic;

    return Scaffold(
      appBar: AppBar(title: Text(request == null ? 'Add broker record' : 'Log broker reply')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
          children: [
            LaneText(from: load.origin, to: load.destination, style: context.text.titleMedium),
            Text(
              'You were paid ${formatCents(load.carrierPay)}',
              style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
            ),
            if (request != null) ...[
              const SizedBox(height: 20),
              Text('What happened?', style: context.text.titleSmall),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final o in [
                    RequestOutcome.received,
                    RequestOutcome.partial,
                    RequestOutcome.waiver,
                    RequestOutcome.refused,
                    RequestOutcome.pending,
                  ])
                    ChoiceChip(
                      label: Text(o == RequestOutcome.pending ? 'Still waiting' : o.label),
                      selected: outcome == o,
                      onSelected: (_) => setState(() => outcome = o),
                    ),
                ],
              ),
              if (outcome != RequestOutcome.pending) ...[
                const SizedBox(height: 16),
                InkWell(
                  onTap: () => _pickDate(reply: true),
                  borderRadius: BorderRadius.circular(14),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Broker replied on',
                      suffixIcon: Icon(Icons.event_outlined),
                    ),
                    child: Text(
                      '${dayMonthYear.format(repliedOn)}  ·  '
                      '${businessDays(request!.copyWith(respondedAt: repliedOn).businessDaysElapsed(repliedOn))} after the request',
                    ),
                  ),
                ),
              ],
            ],
            if (_hasRecords) ...[
              const SizedBox(height: 24),
              Text('What the record shows', style: context.text.titleSmall),
              const SizedBox(height: 4),
              Text(
                'Enter what the shipper paid. If the record only lists the broker\'s '
                'compensation, enter that instead.',
                style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: shipperPaid,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Shipper paid (freight charges collected)',
                  prefixText: r'$ ',
                ),
                validator: (v) {
                  if (!outcome.isAnswered && request != null) return null;
                  if (parseCents(v) == null && parseCents(brokerComp.text) == null) {
                    return 'Enter the shipper amount or the broker\'s compensation';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: brokerComp,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Broker compensation (if listed)',
                  prefixText: r'$ ',
                ),
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: () => _pickDate(reply: false),
                borderRadius: BorderRadius.circular(14),
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Date the broker paid you (if listed)',
                    suffixIcon: Icon(Icons.event_outlined),
                  ),
                  child: Text(
                    carrierPaidOn == null ? 'Not listed' : dayMonthYear.format(carrierPaidOn!),
                  ),
                ),
              ),
              if (share != null && total != null && total > 0) ...[
                const SizedBox(height: 20),
                SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SplitBar(carrier: load.carrierPay, broker: share, height: 14),
                      const SizedBox(height: 12),
                      AmountRow(label: 'Shipper paid', value: formatCents(total)),
                      AmountRow(
                        label: 'You got',
                        value: formatCents(load.carrierPay),
                        leading: LegendDot(color: s.carrier, label: ''),
                      ),
                      AmountRow(
                        label: 'Broker kept',
                        value: '${formatCents(share)}  ·  ${formatPercent(share / total)}',
                        strong: true,
                        color: s.broker,
                        leading: LegendDot(color: s.broker, label: ''),
                      ),
                      if (preview?.shipperPaid != null &&
                          preview?.brokerCompensation != null &&
                          preview!.shipperPaid! - load.carrierPay != preview.brokerCompensation)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            'The broker\'s listed compensation doesn\'t match shipper paid minus '
                            'your pay. Worth asking about.',
                            style: context.text.bodySmall?.copyWith(color: s.warn),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ],
            const SizedBox(height: 16),
            TextFormField(
              controller: notes,
              minLines: 2,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Notes',
                hintText: outcome == RequestOutcome.waiver
                    ? 'Which clause did they cite?'
                    : 'Anything worth remembering',
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(onPressed: _save, child: const Text('Save')),
        ),
      ),
    );
  }
}
