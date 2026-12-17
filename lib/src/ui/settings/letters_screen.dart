import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../letters/letter_template.dart';
import '../../state/app_store.dart';
import '../../theme/app_theme.dart';
import '../widgets/widgets.dart';

/// Every bundled letter template and its versions. Drivers can pin a
/// version; by default the newest is used.
class LettersScreen extends StatelessWidget {
  const LettersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final ids = store.letters.ids.toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Letter templates')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
        children: [
          Text(
            'Letters are versioned files, so they can follow the rule as it changes. '
            'Each request remembers which version was sent.',
            style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          for (final id in ids) ...[_LetterCard(id: id), const SizedBox(height: 12)],
        ],
      ),
    );
  }
}

class _LetterCard extends StatelessWidget {
  const _LetterCard({required this.id});
  final String id;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final versions = store.letters.versions(id);
    final active = store.letterTemplate(id);
    final pinned = store.pinnedLetterVersion(id);
    return SectionCard(
      title: active.title,
      trailing: StatusPill(label: 'v${active.version}', color: context.colors.secondary),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (active.purpose.isNotEmpty)
            Text(
              active.purpose,
              style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
            ),
          const SizedBox(height: 10),
          for (final v in versions)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                v.version == active.version ? Icons.radio_button_checked : Icons.radio_button_off,
                color: v.version == active.version ? context.colors.secondary : null,
              ),
              title: Text('Version ${v.version}${v == versions.first ? ' (newest)' : ''}'),
              subtitle: Text([if (v.updated.isNotEmpty) v.updated, v.changes].join(' · ')),
              onTap: () => store.pinLetterVersion(id, v == versions.first ? null : v.version),
            ),
          if (pinned != null)
            Text(
              'Pinned to v$pinned. Tap the newest version to follow updates again.',
              style: context.text.bodySmall?.copyWith(color: context.semantic.warn),
            ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                builder: (_) => _Preview(template: active),
              ),
              icon: const Icon(Icons.visibility_outlined),
              label: const Text('Read the template'),
            ),
          ),
        ],
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({required this.template});
  final LetterTemplate template;

  @override
  Widget build(BuildContext context) => DraggableScrollableSheet(
    expand: false,
    initialChildSize: 0.8,
    maxChildSize: 0.95,
    builder: (context, controller) => ListView(
      controller: controller,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
      children: [
        Text(template.title, style: context.text.titleLarge),
        const SizedBox(height: 4),
        Text(
          '${template.id} · v${template.version} · ${template.basis}',
          style: context.text.labelMedium?.copyWith(color: context.colors.onSurfaceVariant),
        ),
        const SizedBox(height: 16),
        SelectableText(
          'Subject: ${template.subject}\n\n${template.body}',
          style: context.text.bodyMedium?.copyWith(height: 1.45),
        ),
      ],
    ),
  );
}
