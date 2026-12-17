import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../../ratecon/ratecon_parser.dart';
import '../../state/app_store.dart';
import '../../theme/app_theme.dart';
import 'load_form_screen.dart';

enum _Source { camera, gallery, file, manual }

/// Bottom sheet offering the ways to add a load.
Future<void> showAddLoadSheet(BuildContext context) async {
  final source = await showModalBottomSheet<_Source>(
    context: context,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Add a load', style: context.text.titleLarge),
            const SizedBox(height: 4),
            Text(
              'Scan the rate confirmation and Brokercut fills in the rest. '
              'Text is read on this phone; nothing is uploaded.',
              style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            _Option(
              icon: Icons.photo_camera_outlined,
              title: 'Snap the rate confirmation',
              subtitle: 'Use the camera',
              onTap: () => Navigator.pop(context, _Source.camera),
            ),
            _Option(
              icon: Icons.picture_as_pdf_outlined,
              title: 'Import a PDF or image',
              subtitle: 'From email attachments, Files or Drive',
              onTap: () => Navigator.pop(context, _Source.file),
            ),
            _Option(
              icon: Icons.photo_library_outlined,
              title: 'Choose a photo',
              subtitle: 'A screenshot or saved picture',
              onTap: () => Navigator.pop(context, _Source.gallery),
            ),
            _Option(
              icon: Icons.edit_note,
              title: 'Enter it by hand',
              onTap: () => Navigator.pop(context, _Source.manual),
            ),
          ],
        ),
      ),
    ),
  );
  if (source == null || !context.mounted) return;

  switch (source) {
    case _Source.manual:
      await Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const LoadFormScreen()));
    case _Source.camera:
    case _Source.gallery:
      final image = await ImagePicker().pickImage(
        source: source == _Source.camera ? ImageSource.camera : ImageSource.gallery,
        maxWidth: 2600,
        imageQuality: 92,
      );
      if (image == null || !context.mounted) return;
      await scanAndReview(context, image.path, isPdf: false);
    case _Source.file:
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png', 'heic', 'webp'],
      );
      if (files.isEmpty || !context.mounted) return;
      final picked = files.first;
      final tmp = await getTemporaryDirectory();
      final local = p.join(
        tmp.path,
        'import_${DateTime.now().millisecondsSinceEpoch}_${picked.name}',
      );
      await picked.xFile.saveTo(local);
      if (!context.mounted) return;
      final isPdf = picked.name.toLowerCase().endsWith('.pdf');
      await scanAndReview(context, local, isPdf: isPdf);
  }
}

/// Copies the document into the app's private storage, reads it and opens
/// the form pre-filled for review.
Future<void> scanAndReview(BuildContext context, String path, {required bool isPdf}) async {
  final store = context.read<AppStore>();
  final navigator = Navigator.of(context);
  final messenger = ScaffoldMessenger.of(context);

  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _ReadingDialog(),
  );

  String? kept;
  String text = '';
  ParsedRateCon? parsed;
  Object? error;
  try {
    kept = await _keepDocument(path);
    final result = await store.scanDocument(kept, isPdf: isPdf);
    text = result.text;
    parsed = result.parsed;
  } catch (e) {
    error = e;
  } finally {
    navigator.pop();
  }

  if (error != null || parsed == null || parsed.isEmpty) {
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          error != null
              ? 'Couldn\'t read that document. You can fill the load in by hand.'
              : 'No rate confirmation details found. You can fill the load in by hand.',
        ),
      ),
    );
  }
  await navigator.push(
    MaterialPageRoute<void>(
      builder: (_) => LoadFormScreen(
        scanned: (parsed == null || parsed.isEmpty) ? null : parsed,
        sourceText: text.isEmpty ? null : text,
        sourceFile: kept,
      ),
    ),
  );
}

Future<String> _keepDocument(String path) async {
  final docs = await getApplicationDocumentsDirectory();
  final dir = Directory(p.join(docs.path, 'ratecons'));
  await dir.create(recursive: true);
  final ext = p.extension(path).isEmpty ? '.jpg' : p.extension(path);
  final dest = p.join(dir.path, 'ratecon_${DateTime.now().millisecondsSinceEpoch}$ext');
  await File(path).copy(dest);
  return dest;
}

class _Option extends StatelessWidget {
  const _Option({required this.icon, required this.title, this.subtitle, required this.onTap});
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: ListTile(
      onTap: onTap,
      tileColor: context.colors.surfaceContainer,
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: context.colors.secondaryContainer,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(icon, color: context.colors.onSecondaryContainer),
      ),
      title: Text(title, style: context.text.titleSmall),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: const Icon(Icons.chevron_right),
    ),
  );
}

class _ReadingDialog extends StatelessWidget {
  const _ReadingDialog();

  @override
  Widget build(BuildContext context) => const PopScope(
    canPop: false,
    child: AlertDialog(
      content: Row(
        children: [
          SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 3)),
          SizedBox(width: 20),
          Expanded(child: Text('Reading the rate confirmation…')),
        ],
      ),
    ),
  );
}
