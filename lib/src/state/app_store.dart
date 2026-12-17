import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../core/business_days.dart';
import '../data/models.dart';
import '../data/repository.dart';
import '../data/sample_data.dart';
import '../domain/analytics.dart';
import '../letters/letter_library.dart';
import '../letters/letter_template.dart';
import '../ratecon/document_reader.dart';
import '../ratecon/ratecon_parser.dart';
import '../ratecon/ratecon_template.dart';

typedef Clock = DateTime Function();

/// Setting keys stored in the `settings` table.
abstract final class SettingKeys {
  static const profile = 'profile';
  static const onboarded = 'onboarded';
  static const windowDays = 'request.windowDays';
  static const sample = 'sample';
  static String letterVersion(String id) => 'letter.$id.version';
}

/// App state: the local store loaded into memory, plus the actions that
/// change it. Owner-operators keep hundreds to a few thousand loads, which
/// fit comfortably in memory, so screens read synchronously from here.
class AppStore extends ChangeNotifier {
  AppStore({
    required this.repository,
    required this.letters,
    required this.templates,
    required this.reader,
    Clock? clock,
  }) : clock = clock ?? DateTime.now,
       parser = RateConParser(templates);

  final Repository repository;
  final LetterLibrary letters;
  final RateConTemplateSet templates;
  final RateConParser parser;
  final DocumentReader reader;
  final Clock clock;

  /// Default response window: five business days, as FMCSA proposed in
  /// December 2026.
  static const int defaultWindowDays = 5;

  bool _ready = false;
  bool get ready => _ready;

  Map<String, String> _settings = const {};
  List<Broker> _brokers = const [];
  List<Load> _loads = const [];
  List<RecordRequest> _requests = const [];
  List<BrokerRecord> _records = const [];
  Analytics? _analytics;

  CarrierProfile get profile {
    final raw = _settings[SettingKeys.profile];
    if (raw == null) return const CarrierProfile();
    return CarrierProfile.fromJson(jsonDecode(raw) as Map<String, Object?>);
  }

  bool get onboarded => _settings[SettingKeys.onboarded] == '1';

  /// True after [loadSampleData] until the data is erased.
  bool get showingSampleData => _settings[SettingKeys.sample] == '1';

  int get windowDays => int.tryParse(_settings[SettingKeys.windowDays] ?? '') ?? defaultWindowDays;

  List<Broker> get brokers => _brokers;
  List<Load> get loads => _loads;
  List<RecordRequest> get requests => _requests;
  List<BrokerRecord> get records => _records;

  DateTime get now => clock();

  Analytics get analytics => _analytics ??= Analytics(
    brokers: _brokers,
    loads: _loads,
    requests: _requests,
    records: _records,
    now: now,
  );

  Broker? brokerById(int id) {
    for (final b in _brokers) {
      if (b.id == id) return b;
    }
    return null;
  }

  Load? loadById(int id) {
    for (final l in _loads) {
      if (l.id == id) return l;
    }
    return null;
  }

  LoadView? viewFor(int loadId) => analytics.viewByLoadId[loadId];

  Future<void> reload() async {
    final s = await repository.readAll();
    _settings = s.settings;
    _brokers = s.brokers;
    _loads = s.loads;
    _requests = s.requests;
    _records = s.records;
    _analytics = null;
    _ready = true;
    notifyListeners();
  }

  /// Recomputes time-based views (overdue clocks) without touching storage.
  void refreshClock() {
    _analytics = null;
    notifyListeners();
  }

  // ------------------------------------------------------------- settings

  Future<void> saveProfile(CarrierProfile profile) async {
    await repository.setSetting(SettingKeys.profile, jsonEncode(profile.toJson()));
    await reload();
  }

  Future<void> completeOnboarding() async {
    await repository.setSetting(SettingKeys.onboarded, '1');
    await reload();
  }

  Future<void> setWindowDays(int days) async {
    await repository.setSetting(SettingKeys.windowDays, '$days');
    await reload();
  }

  /// Pins a letter to a specific version, or follows the newest when null.
  Future<void> pinLetterVersion(String id, String? version) async {
    await repository.setSetting(SettingKeys.letterVersion(id), version);
    await reload();
  }

  String? pinnedLetterVersion(String id) => _settings[SettingKeys.letterVersion(id)];

  LetterTemplate letterTemplate(String id) =>
      letters.template(id, version: pinnedLetterVersion(id));

  // -------------------------------------------------------------- brokers

  /// Finds a broker by MC number, then by name, or creates one.
  Future<Broker> findOrCreateBroker({
    required String name,
    String? mcNumber,
    String? email,
    String? phone,
    String? contactName,
  }) async {
    final mc = mcNumber?.replaceAll(RegExp(r'\D'), '');
    Broker? match;
    if (mc != null && mc.isNotEmpty) {
      match = _brokers.where((b) => b.mcNumber == mc).firstOrNull;
    }
    match ??= _brokers
        .where((b) => b.name.toLowerCase().trim() == name.toLowerCase().trim())
        .firstOrNull;
    if (match != null) {
      // Fill in details we didn't have before, never overwrite.
      final updated = match.copyWith(
        mcNumber: match.mcNumber ?? ((mc?.isEmpty ?? true) ? null : mc),
        email: match.email ?? email,
        phone: match.phone ?? phone,
        contactName: match.contactName ?? contactName,
      );
      return repository.saveBroker(updated);
    }
    return repository.saveBroker(
      Broker(
        name: name.trim(),
        mcNumber: (mc?.isEmpty ?? true) ? null : mc,
        email: email,
        phone: phone,
        contactName: contactName,
        createdAt: now,
      ),
    );
  }

  Future<Broker> saveBroker(Broker broker) async {
    final saved = await repository.saveBroker(broker);
    await reload();
    return saved;
  }

  Future<void> deleteBroker(int id) async {
    await repository.deleteBroker(id);
    await reload();
  }

  // ---------------------------------------------------------------- loads

  Future<Load> saveLoad(Load load) async {
    final saved = await repository.saveLoad(load.copyWith(updatedAt: now));
    await reload();
    return saved;
  }

  Future<void> deleteLoad(int id) async {
    await repository.deleteLoad(id);
    await reload();
  }

  /// Reads a rate confirmation file and parses it.
  Future<({String text, ParsedRateCon parsed})> scanDocument(
    String path, {
    required bool isPdf,
  }) async {
    final text = isPdf ? await reader.readPdf(path) : await reader.readImage(path);
    return (text: text, parsed: parser.parse(text, carrier: profile));
  }

  // ------------------------------------------------------------- requests

  /// Renders [templateId] for [load]. For follow-ups and waiver replies pass
  /// the [original] request.
  Letter buildLetter(Load load, String templateId, {RecordRequest? original}) {
    final broker = brokerById(load.brokerId)!;
    final today = now;
    final due = original?.dueAt ?? addBusinessDays(today, windowDays);
    return letterTemplate(templateId).render(
      letterValues(
        carrier: profile,
        broker: broker,
        load: load,
        today: today,
        dueDate: due,
        windowDays: windowDays,
        original: original,
      ),
    );
  }

  /// Logs a first request for [load] and starts the clock.
  Future<RecordRequest> logRequestSent(
    Load load, {
    required Letter letter,
    String channel = 'email',
  }) async {
    final sent = now;
    final request = await repository.saveRequest(
      RecordRequest(
        loadId: load.id!,
        brokerId: load.brokerId,
        templateId: letter.templateId,
        templateVersion: letter.templateVersion,
        sentAt: sent,
        dueAt: addBusinessDays(sent, windowDays),
        channel: channel,
      ),
    );
    await reload();
    return request;
  }

  Future<void> logFollowUp(RecordRequest request) async {
    await repository.saveRequest(
      request.copyWith(followUps: request.followUps + 1, lastFollowUpAt: now),
    );
    await reload();
  }

  /// Records the broker's answer. When records arrived, pass [record].
  Future<void> logResponse(
    RecordRequest request, {
    required RequestOutcome outcome,
    DateTime? respondedAt,
    BrokerRecord? record,
    String? notes,
  }) async {
    final at = respondedAt ?? now;
    await repository.saveRequest(
      request.copyWith(
        outcome: outcome,
        respondedAt: outcome == RequestOutcome.pending ? null : at,
        clearRespondedAt: outcome == RequestOutcome.pending,
        notes: notes,
      ),
    );
    if (record != null) {
      await repository.saveRecord(record);
    }
    await reload();
  }

  /// Saves a broker record without a request (e.g. the broker volunteered it).
  Future<void> saveRecord(BrokerRecord record) async {
    await repository.saveRecord(record);
    await reload();
  }

  Future<void> deleteRecordForLoad(int loadId) async {
    await repository.deleteRecordForLoad(loadId);
    await reload();
  }

  Future<void> deleteRequest(int id) async {
    await repository.deleteRequest(id);
    await reload();
  }

  BrokerRecord? recordForLoad(int loadId) => _records.where((r) => r.loadId == loadId).firstOrNull;

  List<RecordRequest> requestsForLoad(int loadId) =>
      _requests.where((r) => r.loadId == loadId).toList()
        ..sort((a, b) => b.sentAt.compareTo(a.sentAt));

  // ----------------------------------------------------------------- data

  Future<String> exportBackup() => repository.exportBackup(now: now);

  Future<void> importBackup(String json) async {
    await repository.importBackup(json);
    await reload();
  }

  Future<void> eraseAll() async {
    await repository.eraseAll();
    await reload();
  }

  /// Fills an empty store with sample loads so the app can be explored.
  Future<void> loadSampleData() async {
    await SampleData(now: now).writeTo(repository);
    await reload();
  }

  /// CSV of every load, for spreadsheets and accountants.
  String exportCsv() {
    String esc(Object? v) {
      final s = v?.toString() ?? '';
      return s.contains(RegExp(r'[",\n]')) ? '"${s.replaceAll('"', '""')}"' : s;
    }

    String money(int? cents) => cents == null ? '' : (cents / 100).toStringAsFixed(2);
    String day(DateTime? d) => d == null ? '' : d.toIso8601String().substring(0, 10);

    final rows = <List<Object?>>[
      [
        'load_id',
        'reference',
        'broker',
        'broker_mc',
        'pickup_date',
        'delivery_date',
        'origin',
        'destination',
        'miles',
        'linehaul',
        'extras',
        'carrier_pay',
        'shipper_paid',
        'broker_kept',
        'broker_share_pct',
        'request_sent',
        'request_due',
        'request_outcome',
      ],
    ];
    for (final v in analytics.views) {
      final req = v.latestRequest;
      rows.add([
        v.load.id,
        v.load.reference,
        v.broker.name,
        v.broker.mcNumber,
        day(v.load.pickupDate),
        day(v.load.deliveryDate),
        v.load.origin,
        v.load.destination,
        v.load.miles,
        money(v.load.linehaul),
        money(v.load.extrasTotal),
        money(v.carrierPay),
        money(v.shipperTotal),
        money(v.brokerShare),
        v.shareRatio == null ? '' : (v.shareRatio! * 100).toStringAsFixed(1),
        day(req?.sentAt),
        day(req?.dueAt),
        req?.outcome.name,
      ]);
    }
    return rows.map((r) => r.map(esc).join(',')).join('\n');
  }
}
