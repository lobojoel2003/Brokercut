import 'dart:convert';

import 'package:flutter/services.dart';

import '../data/models.dart';

/// A layout template for reading rate confirmations.
///
/// Templates live in `assets/ratecon_templates/` as JSON. The `generic`
/// template holds the label wording most rate confirmations share and is
/// always applied. A broker template adds `match` phrases that identify the
/// broker's documents, optional fixed broker details, and extra label wording
/// that is merged on top of the generic labels.
class RateConTemplate {
  const RateConTemplate({
    required this.id,
    required this.name,
    required this.version,
    this.match = const [],
    this.brokerName,
    this.brokerMc,
    this.brokerEmail,
    this.labels = const {},
    this.extras = const {},
  });

  final String id;
  final String name;
  final String version;

  /// Lower-case phrases; a document containing any of them uses this template.
  final List<String> match;
  final String? brokerName;
  final String? brokerMc;
  final String? brokerEmail;

  /// Field name -> label phrases (lower case).
  final Map<String, List<String>> labels;

  /// Extra kind -> label phrases (lower case).
  final Map<ExtraKind, List<String>> extras;

  bool get isGeneric => match.isEmpty;

  factory RateConTemplate.fromJson(Map<String, Object?> json) {
    List<String> strings(Object? v) =>
        v is List ? v.map((e) => e.toString().toLowerCase().trim()).toList() : const [];
    final broker = json['broker'] as Map<String, Object?>? ?? const {};
    final labels = <String, List<String>>{};
    (json['labels'] as Map<String, Object?>? ?? const {}).forEach((k, v) {
      labels[k] = strings(v);
    });
    final extras = <ExtraKind, List<String>>{};
    (json['extras'] as Map<String, Object?>? ?? const {}).forEach((k, v) {
      final kind = ExtraKind.values.where((e) => e.name == k);
      if (kind.isNotEmpty) extras[kind.first] = strings(v);
    });
    return RateConTemplate(
      id: json['id'] as String,
      name: json['name'] as String? ?? json['id'] as String,
      version: json['version'] as String? ?? '1.0.0',
      match: strings(json['match']),
      brokerName: broker['name'] as String?,
      brokerMc: broker['mc'] as String?,
      brokerEmail: broker['email'] as String?,
      labels: labels,
      extras: extras,
    );
  }

  /// This template's labels laid over [base]'s: template phrases come first.
  RateConTemplate overlay(RateConTemplate base) {
    final mergedLabels = <String, List<String>>{
      for (final e in base.labels.entries) e.key: List.of(e.value),
    };
    labels.forEach((k, v) {
      mergedLabels[k] = [...v, ...?mergedLabels[k]?.where((x) => !v.contains(x))];
    });
    final mergedExtras = <ExtraKind, List<String>>{
      for (final e in base.extras.entries) e.key: List.of(e.value),
    };
    extras.forEach((k, v) {
      mergedExtras[k] = [...v, ...?mergedExtras[k]?.where((x) => !v.contains(x))];
    });
    return RateConTemplate(
      id: id,
      name: name,
      version: version,
      match: match,
      brokerName: brokerName,
      brokerMc: brokerMc,
      brokerEmail: brokerEmail,
      labels: mergedLabels,
      extras: mergedExtras,
    );
  }

  /// How many of this template's match phrases appear in [lowerText].
  int score(String lowerText) => match.where(lowerText.contains).length;
}

/// The set of bundled templates.
class RateConTemplateSet {
  RateConTemplateSet(List<RateConTemplate> templates)
    : generic = templates.firstWhere(
        (t) => t.isGeneric,
        orElse: () => throw StateError('A generic template is required.'),
      ),
      brokers = templates.where((t) => !t.isGeneric).toList();

  final RateConTemplate generic;
  final List<RateConTemplate> brokers;

  static const String indexAsset = 'assets/ratecon_templates/index.json';

  static Future<RateConTemplateSet> load(AssetBundle bundle) async {
    final index = jsonDecode(await bundle.loadString(indexAsset)) as Map<String, Object?>;
    final files = (index['templates'] as List).cast<String>();
    final templates = <RateConTemplate>[];
    for (final f in files) {
      final json = jsonDecode(await bundle.loadString('assets/ratecon_templates/$f'));
      templates.add(RateConTemplate.fromJson(json as Map<String, Object?>));
    }
    return RateConTemplateSet(templates);
  }

  /// The best matching broker template merged over generic, or generic.
  RateConTemplate resolve(String text) {
    final lower = text.toLowerCase();
    RateConTemplate? best;
    var bestScore = 0;
    for (final t in brokers) {
      final s = t.score(lower);
      if (s > bestScore) {
        best = t;
        bestScore = s;
      }
    }
    return best == null ? generic : best.overlay(generic);
  }
}
