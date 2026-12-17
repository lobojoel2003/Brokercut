import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../core/money.dart';
import '../data/models.dart';
import 'letter_template.dart';

/// Template ids the app knows how to use.
abstract final class LetterIds {
  static const request = 'records-request';
  static const followUp = 'records-follow-up';
  static const waiverReply = 'waiver-reply';
}

/// All bundled letter templates, every version.
class LetterLibrary {
  LetterLibrary(Iterable<LetterTemplate> templates) {
    for (final t in templates) {
      final list = _byId.putIfAbsent(t.id, () => []);
      if (list.any((x) => x.version == t.version)) {
        throw LetterTemplateException('Duplicate template ${t.key}');
      }
      list.add(t);
    }
    for (final list in _byId.values) {
      list.sort((a, b) => compareVersions(b.version, a.version));
    }
  }

  final Map<String, List<LetterTemplate>> _byId = {};

  static const String indexAsset = 'assets/letters/index.json';

  /// Loads the templates listed in `assets/letters/index.json`.
  static Future<LetterLibrary> load(AssetBundle bundle) async {
    final index = jsonDecode(await bundle.loadString(indexAsset)) as Map<String, Object?>;
    final files = (index['templates'] as List).cast<String>();
    final templates = <LetterTemplate>[];
    for (final f in files) {
      templates.add(LetterTemplate.parse(await bundle.loadString('assets/letters/$f')));
    }
    return LetterLibrary(templates);
  }

  Iterable<String> get ids => _byId.keys;

  /// Versions of [id], newest first.
  List<LetterTemplate> versions(String id) => List.unmodifiable(_byId[id] ?? const []);

  /// The newest version of [id], or the pinned [version] when given and found.
  LetterTemplate template(String id, {String? version}) {
    final list = _byId[id];
    if (list == null || list.isEmpty) {
      throw LetterTemplateException('No template named "$id"');
    }
    if (version != null) {
      for (final t in list) {
        if (t.version == version) return t;
      }
    }
    return list.first;
  }
}

final DateFormat _letterDate = DateFormat('EEEE, MMMM d, y', 'en_US');
final DateFormat _shortDate = DateFormat('MMM d, y', 'en_US');

/// Placeholder values for a letter about [load].
Map<String, String> letterValues({
  required CarrierProfile carrier,
  required Broker broker,
  required Load load,
  required DateTime today,
  required DateTime dueDate,
  required int windowDays,
  RecordRequest? original,
}) {
  return {
    'carrier.company': carrier.companyName,
    'carrier.contact': carrier.contactName,
    'carrier.mc': carrier.mcNumber,
    'carrier.dot': carrier.dotNumber,
    'carrier.email': carrier.email,
    'carrier.phone': carrier.phone,
    'carrier.address': carrier.address,
    'broker.name': broker.name,
    'broker.mc': broker.mcNumber ?? '',
    'broker.contact': broker.contactName ?? '',
    'broker.email': broker.email ?? '',
    'load.reference': load.reference ?? '',
    'load.origin': load.origin,
    'load.destination': load.destination,
    'load.lane': load.laneLabel,
    'load.pickup': load.pickupDate == null ? '' : _shortDate.format(load.pickupDate!),
    'load.delivery': load.deliveryDate == null ? '' : _shortDate.format(load.deliveryDate!),
    'load.carrierPay': formatCents(load.carrierPay),
    'request.date': _letterDate.format(today),
    'request.due': _letterDate.format(dueDate),
    'request.days': '$windowDays',
    'request.sentOn': original == null ? '' : _letterDate.format(original.sentAt),
    'request.originalDue': original == null ? '' : _letterDate.format(original.dueAt),
  };
}
