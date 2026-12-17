import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/money.dart';
import '../../data/models.dart';
import '../../state/app_store.dart';
import '../../theme/app_theme.dart';
import '../loads/load_card.dart';
import '../widgets/widgets.dart';

class BrokerScreen extends StatelessWidget {
  const BrokerScreen({super.key, required this.brokerId});
  final int brokerId;

  Future<void> _edit(BuildContext context, Broker broker) async {
    final name = TextEditingController(text: broker.name);
    final mc = TextEditingController(text: broker.mcNumber ?? '');
    final email = TextEditingController(text: broker.email ?? '');
    final contact = TextEditingController(text: broker.contactName ?? '');
    final phone = TextEditingController(text: broker.phone ?? '');
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Broker details'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Name'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: mc,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'MC number', prefixText: 'MC '),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email for records requests'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: contact,
                decoration: const InputDecoration(labelText: 'Contact'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Phone'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
        ],
      ),
    );
    if (saved == true && context.mounted && name.text.trim().isNotEmpty) {
      await context.read<AppStore>().saveBroker(
        broker.copyWith(
          name: name.text.trim(),
          mcNumber: mc.text.replaceAll(RegExp(r'\D'), ''),
          email: email.text.trim(),
          contactName: contact.text.trim(),
          phone: phone.text.trim(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final score = store.analytics.scores.where((s) => s.broker.id == brokerId).firstOrNull;
    if (score == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Broker not found.')),
      );
    }
    final b = score.broker;
    final s = context.semantic;
    final share = score.totals.shareRatio;
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: 'Edit broker',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _edit(context, b),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
        children: [
          Row(
            children: [
              GradeBadge(grade: score.grade, size: 64),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(b.name, style: context.text.headlineSmall),
                    Text(
                      [if (b.mcNumber != null) b.displayMc, score.verdict].join('  ·  '),
                      style: context.text.titleSmall?.copyWith(
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SectionCard(
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: StatTile(
                        label: 'Score',
                        value: score.score == null ? '–' : '${score.score}',
                      ),
                    ),
                    Expanded(
                      child: StatTile(label: 'Loads', value: '${score.views.length}'),
                    ),
                    Expanded(
                      child: StatTile(
                        label: 'Avg cut',
                        value: share == null ? '–' : formatPercent(share),
                        color: share == null ? null : s.broker,
                      ),
                    ),
                  ],
                ),
                const Divider(height: 28),
                AmountRow(label: 'Requests sent', value: '${score.requests.length}'),
                AmountRow(
                  label: 'Answered on time',
                  value: '${score.answeredOnTime}',
                  color: s.good,
                ),
                AmountRow(label: 'Answered late', value: '${score.answeredLate}'),
                AmountRow(
                  label: 'Overdue now',
                  value: '${score.overdue}',
                  color: score.overdue > 0 ? s.bad : null,
                ),
                AmountRow(
                  label: 'Asked for a waiver',
                  value: '${score.waivers}',
                  color: score.waivers > 0 ? s.bad : null,
                ),
                AmountRow(
                  label: 'Refused',
                  value: '${score.refused}',
                  color: score.refused > 0 ? s.bad : null,
                ),
                if (score.avgResponseDays != null)
                  AmountRow(
                    label: 'Average reply',
                    value: '${score.avgResponseDays!.toStringAsFixed(1)} business days',
                  ),
                if (score.totals.brokerKept > 0)
                  AmountRow(
                    label: 'Kept on your loads',
                    value: formatCents(score.totals.brokerKept),
                    color: s.broker,
                  ),
              ],
            ),
          ),
          if (b.email != null || b.contactName != null || b.phone != null) ...[
            const SizedBox(height: 12),
            SectionCard(
              title: 'Contact',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (b.contactName != null) Text(b.contactName!, style: context.text.bodyLarge),
                  if (b.email != null) SelectableText(b.email!),
                  if (b.phone != null) SelectableText(b.phone!),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
          Text('Loads', style: context.text.titleMedium),
          const SizedBox(height: 10),
          for (final v in score.views) ...[LoadCard(view: v), const SizedBox(height: 10)],
        ],
      ),
    );
  }
}
