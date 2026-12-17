import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/business_days.dart';
import '../../data/models.dart';
import '../../letters/letter_library.dart';
import '../../letters/letter_template.dart';
import '../../state/app_store.dart';
import '../../theme/app_theme.dart';
import '../format.dart';
import '../widgets/widgets.dart';
import 'send_letter.dart';

/// Preview and edit a letter before sending it.
///
/// For a first request, sending logs the request and starts the clock. For a
/// follow-up it logs the follow-up on [originalRequestId].
class ComposeLetterScreen extends StatefulWidget {
  const ComposeLetterScreen({
    super.key,
    required this.loadId,
    required this.templateId,
    this.originalRequestId,
  });

  final int loadId;
  final String templateId;
  final int? originalRequestId;

  @override
  State<ComposeLetterScreen> createState() => _ComposeLetterScreenState();
}

class _ComposeLetterScreenState extends State<ComposeLetterScreen> {
  late final TextEditingController to;
  late final TextEditingController subject;
  late final TextEditingController body;
  late final Letter letter;
  late final LetterTemplate template;
  RecordRequest? original;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final store = context.read<AppStore>();
    final load = store.loadById(widget.loadId)!;
    final broker = store.brokerById(load.brokerId)!;
    if (widget.originalRequestId != null) {
      original = store.requests.where((r) => r.id == widget.originalRequestId).firstOrNull;
    }
    template = store.letterTemplate(widget.templateId);
    letter = store.buildLetter(load, widget.templateId, original: original);
    to = TextEditingController(text: broker.email ?? '');
    subject = TextEditingController(text: letter.subject);
    body = TextEditingController(text: letter.body);
  }

  @override
  void dispose() {
    to.dispose();
    subject.dispose();
    body.dispose();
    super.dispose();
  }

  Letter get _edited => Letter(
    templateId: letter.templateId,
    templateVersion: letter.templateVersion,
    subject: subject.text,
    body: body.text,
  );

  Future<void> _afterSent(String channel) async {
    final store = context.read<AppStore>();
    final load = store.loadById(widget.loadId)!;
    final broker = store.brokerById(load.brokerId)!;
    // Remember a new or corrected email address for next time.
    final email = to.text.trim();
    if (email.isNotEmpty && email != broker.email) {
      await store.saveBroker(broker.copyWith(email: email));
    }
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    if (widget.templateId == LetterIds.request) {
      final r = await store.logRequestSent(load, letter: _edited, channel: channel);
      messenger.showSnackBar(
        SnackBar(
          content: Text('Request logged. Clock started: due ${weekdayDay.format(r.dueAt)}.'),
        ),
      );
    } else if (original != null) {
      await store.logFollowUp(original!);
      messenger.showSnackBar(const SnackBar(content: Text('Follow-up logged.')));
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _sendEmail() async {
    setState(() => _busy = true);
    final ok = await openEmail(to: to.text, subject: subject.text, body: body.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      await _afterSent('email');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No email app found. Use Share or Copy instead.')),
      );
    }
  }

  Future<void> _share(BuildContext buttonContext) async {
    final box = buttonContext.findRenderObject() as RenderBox?;
    final origin = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
    await shareLetter(_edited, origin: origin);
    if (!mounted) return;
    final logged = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Did you send it?'),
        content: const Text('Log it as sent so Brokercut starts tracking the reply.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Not yet')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Log as sent'),
          ),
        ],
      ),
    );
    if (logged == true) await _afterSent('share');
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final due = original?.dueAt ?? addBusinessDays(store.now, store.windowDays);
    final isRequest = widget.templateId == LetterIds.request;
    return Scaffold(
      appBar: AppBar(
        title: Text(switch (widget.templateId) {
          LetterIds.request => 'Records request',
          LetterIds.followUp => 'Follow-up',
          LetterIds.waiverReply => 'Waiver reply',
          _ => template.title,
        }),
        actions: [
          IconButton(
            tooltip: 'Copy',
            icon: const Icon(Icons.copy_all_outlined),
            onPressed: () => copyLetter(context, _edited),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 140),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              StatusPill(
                label: 'Template v${template.version}',
                color: context.colors.secondary,
                icon: Icons.history_edu,
              ),
              if (template.basis.isNotEmpty)
                StatusPill(label: template.basis, color: context.semantic.muted, icon: Icons.gavel),
              if (isRequest)
                StatusPill(
                  label: 'Reply due ${weekdayDay.format(due)}',
                  color: context.semantic.warn,
                  icon: Icons.schedule,
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: to,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'To', hintText: 'broker@example.com'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: subject,
            maxLines: null,
            decoration: const InputDecoration(labelText: 'Subject'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: body,
            maxLines: null,
            minLines: 12,
            style: context.text.bodyMedium?.copyWith(height: 1.45),
            decoration: const InputDecoration(labelText: 'Letter', alignLabelWithHint: true),
          ),
          const SizedBox(height: 12),
          Text(
            'Brokercut is not a law firm and this is not legal advice. '
            'The letter cites 49 CFR 371.3, which lets each party to a brokered '
            'transaction review the broker\'s record of it.',
            style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            children: [
              Builder(
                builder: (bc) => OutlinedButton.icon(
                  onPressed: _busy ? null : () => _share(bc),
                  icon: const Icon(Icons.ios_share),
                  label: const Text('Share'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _busy ? null : _sendEmail,
                  icon: const Icon(Icons.send),
                  label: Text(isRequest ? 'Send request' : 'Send'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
