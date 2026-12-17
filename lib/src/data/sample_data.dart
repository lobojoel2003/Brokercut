import 'dart:convert';

import '../core/business_days.dart';
import 'models.dart';
import 'repository.dart';

/// Fictional sample data for exploring the app (and for README screenshots).
///
/// Every broker, carrier and person here is made up. Email addresses use the
/// reserved `.example` domain and MC numbers are zero-padded placeholders.
class SampleData {
  SampleData({required this.now});

  final DateTime now;

  static const CarrierProfile profile = CarrierProfile(
    companyName: 'Lone Pine Trucking LLC',
    contactName: 'Sam Rivera',
    mcNumber: '000123',
    dotNumber: '0001234',
    email: 'sam@lonepine.example',
    phone: '(555) 010-4477',
    address: 'Amarillo, TX',
  );

  static final List<Broker> _brokers = [
    Broker(
      name: 'Ironbark Freight Partners',
      mcNumber: '000412',
      email: 'carriers@ironbark.example',
      contactName: 'Dana Okafor',
      createdAt: DateTime(2026),
    ),
    Broker(
      name: 'Marigold Logistics',
      mcNumber: '000538',
      email: 'loads@marigold.example',
      contactName: 'Priya Shah',
      createdAt: DateTime(2026),
    ),
    Broker(
      name: 'Cobaltline Brokerage',
      mcNumber: '000671',
      email: 'dispatch@cobaltline.example',
      contactName: 'Rick Mercer',
      createdAt: DateTime(2026),
    ),
    Broker(
      name: 'Juniper & Vale Freight',
      mcNumber: '000795',
      email: 'ops@junipervale.example',
      createdAt: DateTime(2026),
    ),
    Broker(
      name: 'Tallow Creek Logistics',
      mcNumber: '000863',
      email: 'team@tallowcreek.example',
      contactName: 'Mo Haddad',
      createdAt: DateTime(2026),
    ),
  ];

  static const List<(String, String, String, String, int)> _lanes = [
    ('Atlanta', 'GA', 'Dallas', 'TX', 781),
    ('Laredo', 'TX', 'Chicago', 'IL', 1365),
    ('Fresno', 'CA', 'Phoenix', 'AZ', 587),
    ('Columbus', 'OH', 'Charlotte', 'NC', 430),
    ('Savannah', 'GA', 'Nashville', 'TN', 495),
    ('Memphis', 'TN', 'Indianapolis', 'IN', 465),
    ('Ontario', 'CA', 'Salt Lake City', 'UT', 655),
    ('Joliet', 'IL', 'Kansas City', 'MO', 505),
  ];

  // (daysAgo, broker, lane, carrier cents/mi, extras, broker share %, request)
  static const List<(int, int, int, int, List<(ExtraKind, int)>, double?, String)> _loads = [
    (3, 4, 0, 255, [(ExtraKind.fuel, 18000)], null, 'none'),
    (5, 1, 4, 262, [], null, 'open'),
    (8, 0, 0, 248, [(ExtraKind.fuel, 21000), (ExtraKind.detention, 7500)], 0.152, 'onTime'),
    (11, 2, 1, 231, [(ExtraKind.lumper, 9500)], null, 'overdue'),
    (14, 3, 2, 268, [], null, 'waiver'),
    (19, 1, 5, 241, [(ExtraKind.fuel, 12000)], 0.174, 'onTime'),
    (24, 4, 7, 236, [], null, 'open'),
    (30, 2, 3, 259, [(ExtraKind.stopOff, 7500)], null, 'overdue'),
    (37, 0, 6, 244, [(ExtraKind.fuel, 16500)], 0.138, 'onTime'),
    (44, 2, 1, 226, [], 0.318, 'late'),
    (52, 1, 0, 252, [(ExtraKind.detention, 10000)], 0.221, 'late'),
    (60, 3, 5, 249, [], null, 'refused'),
    (68, 0, 4, 261, [], 0.129, 'onTime'),
    (77, 1, 2, 270, [(ExtraKind.fuel, 14000)], 0.166, 'onTime'),
    (88, 3, 2, 255, [(ExtraKind.lumper, 8000)], null, 'waiver'),
    (97, 0, 7, 238, [], null, 'none'),
    (110, 2, 6, 233, [(ExtraKind.tonu, 25000)], 0.284, 'partial'),
    (126, 1, 3, 264, [], 0.195, 'onTime'),
  ];

  Future<void> writeTo(Repository repo) async {
    final settings = await repo.readAll();
    if (!(settings.settings.containsKey('profile'))) {
      await repo.setSetting('profile', _profileJson());
    }
    await repo.setSetting('onboarded', '1');
    await repo.setSetting('sample', '1');

    final brokerIds = <int>[];
    for (final b in _brokers) {
      brokerIds.add((await repo.saveBroker(b)).id!);
    }

    final today = dateOnly(now);
    for (var i = 0; i < _loads.length; i++) {
      final (daysAgo, bi, li, rpm, extras, share, request) = _loads[i];
      final (oc, os, dc, ds, miles) = _lanes[li];
      final pickup = today.subtract(Duration(days: daysAgo));
      final delivery = pickup.add(Duration(days: miles > 900 ? 2 : 1));
      final extrasList = [for (final (k, c) in extras) LoadExtra(kind: k, amount: c)];
      final linehaul = (miles * rpm / 100).round() * 100; // round to dollars
      final load = await repo.saveLoad(
        Load(
          brokerId: brokerIds[bi],
          reference: '${['IB', 'MG', 'CB', 'JV', 'TC'][bi]}-${(48210 + i * 137).toString()}',
          originCity: oc,
          originState: os,
          destCity: dc,
          destState: ds,
          pickupDate: pickup,
          deliveryDate: delivery,
          linehaul: linehaul,
          extras: extrasList,
          miles: miles,
          equipment: i % 4 == 2 ? 'Reefer' : 'Dry Van',
          commodity: ['Packaged foods', 'Auto parts', 'Produce', 'Paper goods'][i % 4],
          weightLbs: 38000 + (i * 1370) % 6000,
          createdAt: delivery,
          updatedAt: delivery,
        ),
      );

      if (request == 'none') continue;
      final sent = switch (request) {
        'open' => _businessDaysBefore(today, 2).add(const Duration(hours: 9)),
        'overdue' => _businessDaysBefore(today, 8 + i % 3).add(const Duration(hours: 10)),
        _ => addBusinessDays(delivery, 1).add(const Duration(hours: 8)),
      };
      final due = addBusinessDays(sent, 5);
      final outcome = switch (request) {
        'onTime' || 'late' => RequestOutcome.received,
        'partial' => RequestOutcome.partial,
        'waiver' => RequestOutcome.waiver,
        'refused' => RequestOutcome.refused,
        _ => RequestOutcome.pending,
      };
      DateTime? responded;
      if (outcome != RequestOutcome.pending) {
        final days = switch (request) {
          'onTime' => 2 + i % 3,
          'late' => 9,
          'partial' => 4,
          _ => 1,
        };
        responded = addBusinessDays(sent, days).add(const Duration(hours: 14));
        if (responded.isAfter(now)) responded = now;
      }
      final saved = await repo.saveRequest(
        RecordRequest(
          loadId: load.id!,
          brokerId: brokerIds[bi],
          templateId: 'records-request',
          templateVersion: '1.0.0',
          sentAt: sent,
          dueAt: due,
          outcome: outcome,
          respondedAt: responded,
          followUps: request == 'overdue' ? 1 : 0,
          lastFollowUpAt: request == 'overdue' ? _businessDaysBefore(today, 1) : null,
          notes: request == 'waiver'
              ? 'Broker says clause 14 of the carrier agreement waives 371.3 review.'
              : null,
        ),
      );
      if (share != null && responded != null) {
        final carrierPay = linehaul + extrasList.fold<int>(0, (s, e) => s + e.amount);
        final shipper = (carrierPay / (1 - share)).round();
        await repo.saveRecord(
          BrokerRecord(
            loadId: load.id!,
            requestId: saved.id,
            shipperPaid: (shipper / 100).round() * 100,
            carrierPaidOn: delivery.add(const Duration(days: 30)),
            receivedAt: responded,
          ),
        );
      }
    }
  }

  DateTime _businessDaysBefore(DateTime day, int n) {
    var d = day;
    var left = n;
    while (left > 0) {
      d = DateTime(d.year, d.month, d.day - 1);
      if (isBusinessDay(d)) left--;
    }
    return d;
  }

  String _profileJson() => jsonEncode(profile.toJson());
}
