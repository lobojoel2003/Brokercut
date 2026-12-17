import '../core/business_days.dart';
import '../core/money.dart';

DateTime? _date(Object? v) => v == null ? null : DateTime.fromMillisecondsSinceEpoch(v as int);
int? _millis(DateTime? d) => d?.millisecondsSinceEpoch;
String? _blank(String? s) => (s == null || s.trim().isEmpty) ? null : s.trim();

/// The owner-operator or small fleet using the app.
class CarrierProfile {
  const CarrierProfile({
    this.companyName = '',
    this.contactName = '',
    this.mcNumber = '',
    this.dotNumber = '',
    this.email = '',
    this.phone = '',
    this.address = '',
  });

  final String companyName;
  final String contactName;
  final String mcNumber;
  final String dotNumber;
  final String email;
  final String phone;
  final String address;

  bool get isComplete =>
      companyName.trim().isNotEmpty &&
      contactName.trim().isNotEmpty &&
      (mcNumber.trim().isNotEmpty || dotNumber.trim().isNotEmpty);

  CarrierProfile copyWith({
    String? companyName,
    String? contactName,
    String? mcNumber,
    String? dotNumber,
    String? email,
    String? phone,
    String? address,
  }) => CarrierProfile(
    companyName: companyName ?? this.companyName,
    contactName: contactName ?? this.contactName,
    mcNumber: mcNumber ?? this.mcNumber,
    dotNumber: dotNumber ?? this.dotNumber,
    email: email ?? this.email,
    phone: phone ?? this.phone,
    address: address ?? this.address,
  );

  Map<String, Object?> toJson() => {
    'companyName': companyName,
    'contactName': contactName,
    'mcNumber': mcNumber,
    'dotNumber': dotNumber,
    'email': email,
    'phone': phone,
    'address': address,
  };

  factory CarrierProfile.fromJson(Map<String, Object?> json) => CarrierProfile(
    companyName: (json['companyName'] as String?) ?? '',
    contactName: (json['contactName'] as String?) ?? '',
    mcNumber: (json['mcNumber'] as String?) ?? '',
    dotNumber: (json['dotNumber'] as String?) ?? '',
    email: (json['email'] as String?) ?? '',
    phone: (json['phone'] as String?) ?? '',
    address: (json['address'] as String?) ?? '',
  );
}

/// A freight broker the carrier hauls for.
class Broker {
  const Broker({
    this.id,
    required this.name,
    this.mcNumber,
    this.email,
    this.phone,
    this.contactName,
    this.notes,
    required this.createdAt,
  });

  final int? id;
  final String name;
  final String? mcNumber;
  final String? email;
  final String? phone;
  final String? contactName;
  final String? notes;
  final DateTime createdAt;

  String get displayMc => mcNumber == null ? '' : 'MC $mcNumber';

  Broker copyWith({
    int? id,
    String? name,
    String? mcNumber,
    String? email,
    String? phone,
    String? contactName,
    String? notes,
  }) => Broker(
    id: id ?? this.id,
    name: name ?? this.name,
    mcNumber: mcNumber ?? this.mcNumber,
    email: email ?? this.email,
    phone: phone ?? this.phone,
    contactName: contactName ?? this.contactName,
    notes: notes ?? this.notes,
    createdAt: createdAt,
  );

  Map<String, Object?> toRow() => {
    if (id != null) 'id': id,
    'name': name.trim(),
    'mc_number': _blank(mcNumber),
    'email': _blank(email),
    'phone': _blank(phone),
    'contact_name': _blank(contactName),
    'notes': _blank(notes),
    'created_at': _millis(createdAt),
  };

  factory Broker.fromRow(Map<String, Object?> r) => Broker(
    id: r['id'] as int?,
    name: r['name'] as String,
    mcNumber: r['mc_number'] as String?,
    email: r['email'] as String?,
    phone: r['phone'] as String?,
    contactName: r['contact_name'] as String?,
    notes: r['notes'] as String?,
    createdAt: _date(r['created_at'])!,
  );
}

/// Kinds of extra pay (accessorials) on top of the linehaul.
enum ExtraKind {
  fuel('Fuel surcharge'),
  detention('Detention'),
  lumper('Lumper'),
  layover('Layover'),
  stopOff('Extra stop'),
  tonu('TONU'),
  driverAssist('Driver assist'),
  tarp('Tarp'),
  other('Other');

  const ExtraKind(this.label);
  final String label;

  static ExtraKind fromName(String? name) =>
      ExtraKind.values.firstWhere((k) => k.name == name, orElse: () => other);
}

/// One accessorial or extra line on a load.
class LoadExtra {
  const LoadExtra({this.id, required this.kind, this.customLabel, required this.amount});

  final int? id;
  final ExtraKind kind;

  /// Label typed by the driver or read from the document, if any.
  final String? customLabel;
  final Cents amount;

  String get label => _blank(customLabel) ?? kind.label;

  LoadExtra copyWith({int? id, ExtraKind? kind, String? customLabel, Cents? amount}) => LoadExtra(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    customLabel: customLabel ?? this.customLabel,
    amount: amount ?? this.amount,
  );

  Map<String, Object?> toRow(int loadId) => {
    'load_id': loadId,
    'kind': kind.name,
    'label': _blank(customLabel),
    'amount_cents': amount,
  };

  factory LoadExtra.fromRow(Map<String, Object?> r) => LoadExtra(
    id: r['id'] as int?,
    kind: ExtraKind.fromName(r['kind'] as String?),
    customLabel: r['label'] as String?,
    amount: r['amount_cents'] as int,
  );
}

/// A brokered load the carrier hauled (or will haul).
class Load {
  const Load({
    this.id,
    required this.brokerId,
    this.reference,
    required this.originCity,
    required this.originState,
    required this.destCity,
    required this.destState,
    this.pickupDate,
    this.deliveryDate,
    required this.linehaul,
    this.extras = const [],
    this.miles,
    this.equipment,
    this.commodity,
    this.weightLbs,
    this.notes,
    this.sourceFile,
    this.sourceText,
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final int brokerId;
  final String? reference;
  final String originCity;
  final String originState;
  final String destCity;
  final String destState;
  final DateTime? pickupDate;
  final DateTime? deliveryDate;
  final Cents linehaul;
  final List<LoadExtra> extras;
  final int? miles;
  final String? equipment;
  final String? commodity;
  final int? weightLbs;
  final String? notes;
  final String? sourceFile;
  final String? sourceText;
  final DateTime createdAt;
  final DateTime updatedAt;

  Cents get extrasTotal => extras.fold(0, (sum, e) => sum + e.amount);

  /// Everything the truck is paid for this load.
  Cents get carrierPay => linehaul + extrasTotal;

  double? get carrierRatePerMile => (miles == null || miles == 0) ? null : carrierPay / miles!;

  String get origin => _place(originCity, originState);
  String get destination => _place(destCity, destState);
  String get laneLabel => '$origin → $destination';

  /// State-level lane key, e.g. `GA → TX`.
  String get laneKey => '${_stateOr(originState, originCity)} → ${_stateOr(destState, destCity)}';

  /// The date the load is best known by.
  DateTime get serviceDate => pickupDate ?? deliveryDate ?? createdAt;

  static String _place(String city, String state) {
    final c = city.trim();
    final s = state.trim().toUpperCase();
    if (c.isEmpty) return s.isEmpty ? '—' : s;
    return s.isEmpty ? c : '$c, $s';
  }

  static String _stateOr(String state, String city) {
    final s = state.trim().toUpperCase();
    if (s.isNotEmpty) return s;
    final c = city.trim();
    return c.isEmpty ? '?' : c;
  }

  Load copyWith({
    int? id,
    int? brokerId,
    String? reference,
    String? originCity,
    String? originState,
    String? destCity,
    String? destState,
    DateTime? pickupDate,
    DateTime? deliveryDate,
    Cents? linehaul,
    List<LoadExtra>? extras,
    int? miles,
    String? equipment,
    String? commodity,
    int? weightLbs,
    String? notes,
    String? sourceFile,
    String? sourceText,
    DateTime? updatedAt,
  }) => Load(
    id: id ?? this.id,
    brokerId: brokerId ?? this.brokerId,
    reference: reference ?? this.reference,
    originCity: originCity ?? this.originCity,
    originState: originState ?? this.originState,
    destCity: destCity ?? this.destCity,
    destState: destState ?? this.destState,
    pickupDate: pickupDate ?? this.pickupDate,
    deliveryDate: deliveryDate ?? this.deliveryDate,
    linehaul: linehaul ?? this.linehaul,
    extras: extras ?? this.extras,
    miles: miles ?? this.miles,
    equipment: equipment ?? this.equipment,
    commodity: commodity ?? this.commodity,
    weightLbs: weightLbs ?? this.weightLbs,
    notes: notes ?? this.notes,
    sourceFile: sourceFile ?? this.sourceFile,
    sourceText: sourceText ?? this.sourceText,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, Object?> toRow() => {
    if (id != null) 'id': id,
    'broker_id': brokerId,
    'reference': _blank(reference),
    'origin_city': originCity.trim(),
    'origin_state': originState.trim().toUpperCase(),
    'dest_city': destCity.trim(),
    'dest_state': destState.trim().toUpperCase(),
    'pickup_date': _millis(pickupDate),
    'delivery_date': _millis(deliveryDate),
    'linehaul_cents': linehaul,
    'miles': miles,
    'equipment': _blank(equipment),
    'commodity': _blank(commodity),
    'weight_lbs': weightLbs,
    'notes': _blank(notes),
    'source_file': sourceFile,
    'source_text': sourceText,
    'created_at': _millis(createdAt),
    'updated_at': _millis(updatedAt),
  };

  factory Load.fromRow(Map<String, Object?> r, List<LoadExtra> extras) => Load(
    id: r['id'] as int?,
    brokerId: r['broker_id'] as int,
    reference: r['reference'] as String?,
    originCity: (r['origin_city'] as String?) ?? '',
    originState: (r['origin_state'] as String?) ?? '',
    destCity: (r['dest_city'] as String?) ?? '',
    destState: (r['dest_state'] as String?) ?? '',
    pickupDate: _date(r['pickup_date']),
    deliveryDate: _date(r['delivery_date']),
    linehaul: r['linehaul_cents'] as int,
    extras: extras,
    miles: r['miles'] as int?,
    equipment: r['equipment'] as String?,
    commodity: r['commodity'] as String?,
    weightLbs: r['weight_lbs'] as int?,
    notes: r['notes'] as String?,
    sourceFile: r['source_file'] as String?,
    sourceText: r['source_text'] as String?,
    createdAt: _date(r['created_at'])!,
    updatedAt: _date(r['updated_at'])!,
  );
}

/// How a broker answered a records request.
enum RequestOutcome {
  pending('Awaiting reply'),
  received('Records received'),
  partial('Partial records'),
  waiver('Asked for a waiver'),
  refused('Refused');

  const RequestOutcome(this.label);
  final String label;

  bool get isAnswered => this == received || this == partial;
  bool get isClosed => this != pending;

  static RequestOutcome fromName(String? name) =>
      RequestOutcome.values.firstWhere((o) => o.name == name, orElse: () => pending);
}

/// Where a request currently stands, including the clock.
enum RequestPhase { open, dueToday, overdue, answeredOnTime, answeredLate, waiver, refused }

/// A records request sent to a broker for one load under 49 CFR 371.3.
class RecordRequest {
  const RecordRequest({
    this.id,
    required this.loadId,
    required this.brokerId,
    required this.templateId,
    required this.templateVersion,
    required this.sentAt,
    required this.dueAt,
    this.channel = 'email',
    this.outcome = RequestOutcome.pending,
    this.respondedAt,
    this.followUps = 0,
    this.lastFollowUpAt,
    this.notes,
  });

  final int? id;
  final int loadId;
  final int brokerId;
  final String templateId;
  final String templateVersion;
  final DateTime sentAt;

  /// Last business day for a timely response (date only).
  final DateTime dueAt;
  final String channel;
  final RequestOutcome outcome;
  final DateTime? respondedAt;
  final int followUps;
  final DateTime? lastFollowUpAt;
  final String? notes;

  /// Classifies the request at [now].
  RequestPhase phaseAt(DateTime now) {
    switch (outcome) {
      case RequestOutcome.pending:
        final today = dateOnly(now);
        if (today.isAfter(dueAt)) return RequestPhase.overdue;
        if (today == dateOnly(dueAt)) return RequestPhase.dueToday;
        return RequestPhase.open;
      case RequestOutcome.received:
      case RequestOutcome.partial:
        final at = dateOnly(respondedAt ?? now);
        return at.isAfter(dueAt) ? RequestPhase.answeredLate : RequestPhase.answeredOnTime;
      case RequestOutcome.waiver:
        return RequestPhase.waiver;
      case RequestOutcome.refused:
        return RequestPhase.refused;
    }
  }

  /// Business days the broker took (or has taken so far) to respond.
  int businessDaysElapsed(DateTime now) => businessDaysBetween(sentAt, respondedAt ?? now);

  /// Business days left before the due date (negative when overdue).
  int businessDaysLeft(DateTime now) => businessDaysBetween(now, dueAt);

  RecordRequest copyWith({
    int? id,
    DateTime? sentAt,
    DateTime? dueAt,
    String? channel,
    RequestOutcome? outcome,
    DateTime? respondedAt,
    bool clearRespondedAt = false,
    int? followUps,
    DateTime? lastFollowUpAt,
    String? notes,
  }) => RecordRequest(
    id: id ?? this.id,
    loadId: loadId,
    brokerId: brokerId,
    templateId: templateId,
    templateVersion: templateVersion,
    sentAt: sentAt ?? this.sentAt,
    dueAt: dueAt ?? this.dueAt,
    channel: channel ?? this.channel,
    outcome: outcome ?? this.outcome,
    respondedAt: clearRespondedAt ? null : (respondedAt ?? this.respondedAt),
    followUps: followUps ?? this.followUps,
    lastFollowUpAt: lastFollowUpAt ?? this.lastFollowUpAt,
    notes: notes ?? this.notes,
  );

  Map<String, Object?> toRow() => {
    if (id != null) 'id': id,
    'load_id': loadId,
    'broker_id': brokerId,
    'template_id': templateId,
    'template_version': templateVersion,
    'sent_at': _millis(sentAt),
    'due_at': _millis(dueAt),
    'channel': channel,
    'outcome': outcome.name,
    'responded_at': _millis(respondedAt),
    'follow_ups': followUps,
    'last_follow_up_at': _millis(lastFollowUpAt),
    'notes': _blank(notes),
  };

  factory RecordRequest.fromRow(Map<String, Object?> r) => RecordRequest(
    id: r['id'] as int?,
    loadId: r['load_id'] as int,
    brokerId: r['broker_id'] as int,
    templateId: r['template_id'] as String,
    templateVersion: r['template_version'] as String,
    sentAt: _date(r['sent_at'])!,
    dueAt: _date(r['due_at'])!,
    channel: (r['channel'] as String?) ?? 'email',
    outcome: RequestOutcome.fromName(r['outcome'] as String?),
    respondedAt: _date(r['responded_at']),
    followUps: (r['follow_ups'] as int?) ?? 0,
    lastFollowUpAt: _date(r['last_follow_up_at']),
    notes: r['notes'] as String?,
  );
}

/// What the broker's record of the transaction showed.
///
/// 49 CFR 371.3(a) requires the record to show, among other things, the
/// compensation the broker received and any freight charges it collected.
class BrokerRecord {
  const BrokerRecord({
    this.id,
    required this.loadId,
    this.requestId,
    this.shipperPaid,
    this.brokerCompensation,
    this.carrierPaidOn,
    required this.receivedAt,
    this.notes,
  });

  final int? id;
  final int loadId;
  final int? requestId;

  /// Freight charges the broker collected from the shipper or payer.
  final Cents? shipperPaid;

  /// Compensation the broker reports for its brokerage service.
  final Cents? brokerCompensation;

  /// Date the broker shows it paid the carrier.
  final DateTime? carrierPaidOn;
  final DateTime receivedAt;
  final String? notes;

  /// Total the shipper paid, derived when only the broker's fee is known.
  Cents? shipperTotal(Cents carrierPay) {
    if (shipperPaid != null) return shipperPaid;
    if (brokerCompensation != null) return carrierPay + brokerCompensation!;
    return null;
  }

  /// What the broker kept: shipper paid minus everything the truck was paid.
  Cents? brokerShare(Cents carrierPay) {
    if (shipperPaid != null) return shipperPaid! - carrierPay;
    return brokerCompensation;
  }

  /// Broker share as a fraction of what the shipper paid.
  double? brokerShareRatio(Cents carrierPay) {
    final total = shipperTotal(carrierPay);
    final share = brokerShare(carrierPay);
    if (total == null || share == null || total <= 0) return null;
    return share / total;
  }

  Map<String, Object?> toRow() => {
    if (id != null) 'id': id,
    'load_id': loadId,
    'request_id': requestId,
    'shipper_paid_cents': shipperPaid,
    'broker_comp_cents': brokerCompensation,
    'carrier_paid_on': _millis(carrierPaidOn),
    'received_at': _millis(receivedAt),
    'notes': _blank(notes),
  };

  factory BrokerRecord.fromRow(Map<String, Object?> r) => BrokerRecord(
    id: r['id'] as int?,
    loadId: r['load_id'] as int,
    requestId: r['request_id'] as int?,
    shipperPaid: r['shipper_paid_cents'] as int?,
    brokerCompensation: r['broker_comp_cents'] as int?,
    carrierPaidOn: _date(r['carrier_paid_on']),
    receivedAt: _date(r['received_at'])!,
    notes: r['notes'] as String?,
  );
}
