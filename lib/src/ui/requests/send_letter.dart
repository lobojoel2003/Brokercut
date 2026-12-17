import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/models.dart';
import '../../letters/letter_library.dart';
import '../../letters/letter_template.dart';
import '../../state/app_store.dart';
import '../format.dart';
import 'compose_letter_screen.dart';

/// Opens the phone's email app with the letter filled in.
Future<bool> openEmail({required String to, required String subject, required String body}) async {
  final uri = Uri(
    scheme: 'mailto',
    path: to.trim(),
    query: 'subject=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(body)}',
  );
  try {
    return await launchUrl(uri);
  } on PlatformException {
    return false;
  }
}

Future<void> shareLetter(Letter letter, {Rect? origin}) async {
  await SharePlus.instance.share(
    ShareParams(
      text: '${letter.subject}\n\n${letter.body}',
      subject: letter.subject,
      sharePositionOrigin: origin,
    ),
  );
}

Future<void> copyLetter(BuildContext context, Letter letter) async {
  await Clipboard.setData(ClipboardData(text: '${letter.subject}\n\n${letter.body}'));
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Letter copied. Paste it into an email or message.')),
    );
  }
}

/// One tap: build the records request, open email, start the clock.
///
/// Falls back to the composer when the broker has no email on file or no
/// email app could be opened.
Future<void> sendRecordsRequest(BuildContext context, Load load) async {
  final store = context.read<AppStore>();
  final broker = store.brokerById(load.brokerId)!;
  final messenger = ScaffoldMessenger.of(context);
  final letter = store.buildLetter(load, LetterIds.request);

  final email = broker.email?.trim() ?? '';
  final opened =
      email.isNotEmpty && await openEmail(to: email, subject: letter.subject, body: letter.body);
  if (!context.mounted) return;
  if (!opened) {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ComposeLetterScreen(loadId: load.id!, templateId: LetterIds.request),
      ),
    );
    return;
  }
  final request = await store.logRequestSent(load, letter: letter);
  messenger.showSnackBar(
    SnackBar(
      duration: const Duration(seconds: 6),
      content: Text('Request logged. Clock started: due ${weekdayDay.format(request.dueAt)}.'),
      action: SnackBarAction(label: 'Undo', onPressed: () => store.deleteRequest(request.id!)),
    ),
  );
}
