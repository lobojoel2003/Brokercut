import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/repository.dart';
import '../../state/app_store.dart';
import '../../theme/app_theme.dart';
import 'letters_screen.dart';
import 'profile_screen.dart';

const String kSourceUrl = 'https://github.com/lobojoel2003/Brokercut';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _shareFile(BuildContext context, String name, String contents, String mime) async {
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, name));
    await file.writeAsString(contents, flush: true);
    if (!context.mounted) return;
    final box = context.findRenderObject() as RenderBox?;
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: mime)],
        subject: name,
        sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size,
      ),
    );
  }

  String _stamp(DateTime d) =>
      '${d.year}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';

  Future<void> _export(BuildContext context) async {
    final store = context.read<AppStore>();
    final json = await store.exportBackup();
    if (!context.mounted) return;
    await _shareFile(
      context,
      'brokercut-backup-${_stamp(store.now)}.json',
      json,
      'application/json',
    );
  }

  Future<void> _exportCsv(BuildContext context) async {
    final store = context.read<AppStore>();
    await _shareFile(
      context,
      'brokercut-loads-${_stamp(store.now)}.csv',
      store.exportCsv(),
      'text/csv',
    );
  }

  Future<void> _import(BuildContext context) async {
    final store = context.read<AppStore>();
    final messenger = ScaffoldMessenger.of(context);
    final ok = await _confirm(
      context,
      'Restore from a backup?',
      'Everything currently in Brokercut is replaced by the backup.',
      'Choose backup',
    );
    if (!ok) return;
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    if (files.isEmpty) return;
    try {
      final text = await files.first.xFile.readAsString();
      await store.importBackup(text);
      messenger.showSnackBar(const SnackBar(content: Text('Backup restored.')));
    } on BackupFormatException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _erase(BuildContext context) async {
    final store = context.read<AppStore>();
    final ok = await _confirm(
      context,
      'Erase everything?',
      'Loads, brokers, requests, records and your profile are deleted from this phone. '
          'Export a backup first if you might want them back.',
      'Erase',
    );
    if (ok) {
      await store.eraseAll();
      if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    }
  }

  Future<bool> _confirm(BuildContext context, String title, String body, String action) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(action)),
          ],
        ),
      ) ??
      false;

  Future<void> _windowDays(BuildContext context) async {
    final store = context.read<AppStore>();
    var days = store.windowDays;
    final result = await showDialog<int>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Reply window'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Business days a broker has to answer before Brokercut marks the '
                'request overdue. FMCSA proposed five in December 2026.',
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton.filledTonal(
                    onPressed: days > 1 ? () => setState(() => days--) : null,
                    icon: const Icon(Icons.remove),
                  ),
                  SizedBox(
                    width: 72,
                    child: Text(
                      '$days',
                      textAlign: TextAlign.center,
                      style: context.text.headlineMedium,
                    ),
                  ),
                  IconButton.filledTonal(
                    onPressed: days < 30 ? () => setState(() => days++) : null,
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, AppStore.defaultWindowDays),
              child: const Text('Reset to 5'),
            ),
            FilledButton(onPressed: () => Navigator.pop(context, days), child: const Text('Save')),
          ],
        ),
      ),
    );
    if (result != null) await store.setWindowDays(result);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final profile = store.profile;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 40),
        children: [
          const _Header('Your company'),
          ListTile(
            leading: const Icon(Icons.badge_outlined),
            title: Text(profile.companyName.isEmpty ? 'Add your company' : profile.companyName),
            subtitle: Text(
              profile.isComplete
                  ? [
                      if (profile.mcNumber.isNotEmpty) 'MC ${profile.mcNumber}',
                      if (profile.dotNumber.isNotEmpty) 'USDOT ${profile.dotNumber}',
                      profile.contactName,
                    ].join(' · ')
                  : 'Needed to sign records requests',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () =>
                Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: (_) => const ProfileScreen())),
          ),
          const _Header('Records requests'),
          ListTile(
            leading: const Icon(Icons.timer_outlined),
            title: const Text('Reply window'),
            subtitle: Text(
              '${store.windowDays} business days, not counting weekends or federal holidays',
            ),
            onTap: () => _windowDays(context),
          ),
          ListTile(
            leading: const Icon(Icons.history_edu),
            title: const Text('Letter templates'),
            subtitle: const Text('Versioned letters citing 49 CFR 371.3'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () =>
                Navigator.of(context)
                    .push(MaterialPageRoute<void>(builder: (_) => const LettersScreen())),
          ),
          const _Header('Your data'),
          const ListTile(
            leading: Icon(Icons.lock_outline),
            title: Text('Stored only on this phone'),
            subtitle: Text(
              'No account, no cloud, no analytics. Rate confirmations are read on-device.',
            ),
          ),
          Builder(
            builder: (context) => ListTile(
              leading: const Icon(Icons.save_alt),
              title: const Text('Export a backup'),
              subtitle: const Text('A JSON file you can save anywhere'),
              onTap: () => _export(context),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.restore),
            title: const Text('Restore from a backup'),
            onTap: () => _import(context),
          ),
          Builder(
            builder: (context) => ListTile(
              leading: const Icon(Icons.table_view_outlined),
              title: const Text('Export loads as CSV'),
              subtitle: const Text('For spreadsheets or your accountant'),
              onTap: () => _exportCsv(context),
            ),
          ),
          if (store.loads.isEmpty)
            ListTile(
              leading: const Icon(Icons.science_outlined),
              title: const Text('Load sample data'),
              subtitle: const Text('Explore the app with made-up loads and brokers'),
              onTap: () async {
                final navigator = Navigator.of(context);
                await store.loadSampleData();
                navigator.popUntil((r) => r.isFirst);
              },
            ),
          ListTile(
            leading: Icon(Icons.delete_forever_outlined, color: context.colors.error),
            title: Text(
              store.showingSampleData ? 'Erase sample data' : 'Erase everything',
              style: TextStyle(color: context.colors.error),
            ),
            onTap: () => _erase(context),
          ),
          const _Header('About'),
          FutureBuilder<PackageInfo>(
            future: PackageInfo.fromPlatform(),
            builder: (context, snap) => ListTile(
              leading: Image.asset('assets/branding/mark.png', width: 28, height: 28),
              title: const Text('Brokercut'),
              subtitle: Text(
                snap.hasData
                    ? 'Version ${snap.data!.version} (build ${snap.data!.buildNumber})'
                    : 'Broker pay transparency for owner-operators',
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.code),
            title: const Text('Source code'),
            subtitle: const Text('Free software under the GNU GPL v3'),
            trailing: const Icon(Icons.open_in_new, size: 18),
            onTap: () => launchUrl(Uri.parse(kSourceUrl), mode: LaunchMode.externalApplication),
          ),
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: const Text('Open-source licenses'),
            onTap: () => showLicensePage(
              context: context,
              applicationName: 'Brokercut',
              applicationLegalese: 'Copyright (C) 2026 Brokercut contributors. GPL-3.0-or-later.',
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Text(
              'Brokercut helps you exercise the right to review broker records in '
              '49 CFR 371.3. It is not a law firm and does not give legal advice. '
              'The five-business-day window follows FMCSA\'s December 2026 supplemental '
              'proposal, which is not final.',
              style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 6),
    child: Text(
      text.toUpperCase(),
      style: context.text.labelMedium?.copyWith(
        color: context.colors.onSurfaceVariant,
        letterSpacing: 1.1,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}
