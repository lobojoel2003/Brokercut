import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/money.dart';
import '../../data/models.dart';
import '../../ratecon/ratecon_parser.dart';
import '../../state/app_store.dart';
import '../../theme/app_theme.dart';
import '../format.dart';
import '../widgets/widgets.dart';
import 'load_detail_screen.dart';

/// Create or edit a load. When [scanned] is given the fields start filled in
/// and anything the parser was unsure about is highlighted.
class LoadFormScreen extends StatefulWidget {
  const LoadFormScreen({super.key, this.existing, this.scanned, this.sourceText, this.sourceFile});

  final Load? existing;
  final ParsedRateCon? scanned;
  final String? sourceText;
  final String? sourceFile;

  @override
  State<LoadFormScreen> createState() => _LoadFormScreenState();
}

class _ExtraRow {
  _ExtraRow(this.kind, Cents? amount) : amount = TextEditingController(text: centsToInput(amount));
  ExtraKind kind;
  final TextEditingController amount;
}

class _LoadFormScreenState extends State<LoadFormScreen> {
  final _form = GlobalKey<FormState>();
  final _brokerFocus = FocusNode();
  final brokerName = TextEditingController();
  final brokerMc = TextEditingController();
  final brokerEmail = TextEditingController();
  final brokerContact = TextEditingController();
  final reference = TextEditingController();
  final originCity = TextEditingController();
  final originState = TextEditingController();
  final destCity = TextEditingController();
  final destState = TextEditingController();
  final linehaul = TextEditingController();
  final miles = TextEditingController();
  final equipment = TextEditingController();
  final commodity = TextEditingController();
  final weight = TextEditingController();
  final notes = TextEditingController();
  DateTime? pickup;
  DateTime? delivery;
  final List<_ExtraRow> extras = [];
  bool _saving = false;

  Set<RateConField> get _review => widget.scanned?.needsReview ?? const {};
  Set<RateConField> get _found => widget.scanned?.found ?? const {};

  @override
  void initState() {
    super.initState();
    final store = context.read<AppStore>();
    final e = widget.existing;
    final s = widget.scanned;
    if (e != null) {
      final b = store.brokerById(e.brokerId);
      brokerName.text = b?.name ?? '';
      brokerMc.text = b?.mcNumber ?? '';
      brokerEmail.text = b?.email ?? '';
      brokerContact.text = b?.contactName ?? '';
      reference.text = e.reference ?? '';
      originCity.text = e.originCity;
      originState.text = e.originState;
      destCity.text = e.destCity;
      destState.text = e.destState;
      linehaul.text = centsToInput(e.linehaul);
      miles.text = e.miles?.toString() ?? '';
      equipment.text = e.equipment ?? '';
      commodity.text = e.commodity ?? '';
      weight.text = e.weightLbs?.toString() ?? '';
      notes.text = e.notes ?? '';
      pickup = e.pickupDate;
      delivery = e.deliveryDate;
      extras.addAll(e.extras.map((x) => _ExtraRow(x.kind, x.amount)));
    } else if (s != null) {
      brokerName.text = s.brokerName ?? '';
      brokerMc.text = s.brokerMc ?? '';
      brokerEmail.text = s.brokerEmail ?? '';
      brokerContact.text = s.brokerContact ?? '';
      reference.text = s.reference ?? '';
      originCity.text = s.originCity ?? '';
      originState.text = s.originState ?? '';
      destCity.text = s.destCity ?? '';
      destState.text = s.destState ?? '';
      linehaul.text = centsToInput(s.linehaul);
      miles.text = s.miles?.toString() ?? '';
      equipment.text = s.equipment ?? '';
      commodity.text = s.commodity ?? '';
      weight.text = s.weightLbs?.toString() ?? '';
      pickup = s.pickupDate;
      delivery = s.deliveryDate;
      extras.addAll(s.extras.map((x) => _ExtraRow(x.kind, x.amount)));
      // Use what we already know about a matching broker.
      final known = store.brokers.where(
        (b) =>
            (s.brokerMc != null && b.mcNumber == s.brokerMc) ||
            b.name.toLowerCase() == (s.brokerName ?? '').toLowerCase(),
      );
      if (known.isNotEmpty) {
        final b = known.first;
        brokerName.text = b.name;
        if (brokerEmail.text.isEmpty) brokerEmail.text = b.email ?? '';
        if (brokerContact.text.isEmpty) brokerContact.text = b.contactName ?? '';
        if (brokerMc.text.isEmpty) brokerMc.text = b.mcNumber ?? '';
      }
    }
    for (final c in [linehaul, miles]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    for (final c in [
      brokerName,
      brokerMc,
      brokerEmail,
      brokerContact,
      reference,
      originCity,
      originState,
      destCity,
      destState,
      linehaul,
      miles,
      equipment,
      commodity,
      weight,
      notes,
    ]) {
      c.dispose();
    }
    for (final x in extras) {
      x.amount.dispose();
    }
    _brokerFocus.dispose();
    super.dispose();
  }

  Cents get _extrasTotal => extras.fold(0, (s, x) => s + (parseCents(x.amount.text) ?? 0));
  Cents get _total => (parseCents(linehaul.text) ?? 0) + _extrasTotal;

  InputDecoration _dec(
    String label, {
    RateConField? field,
    String? hint,
    String? prefix,
    Widget? suffix,
    bool compact = false,
  }) {
    final review = field != null && _review.contains(field);
    final found = field != null && _found.contains(field) && !review && !compact;
    final warn = context.semantic.warn;
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixText: prefix,
      helperText: review ? 'Check this one' : null,
      helperStyle: review ? TextStyle(color: warn, fontWeight: FontWeight.w600) : null,
      enabledBorder: review
          ? OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: warn, width: 1.6),
            )
          : null,
      suffixIcon:
          suffix ??
          (found
              ? Tooltip(
                  message: 'Read from the rate confirmation',
                  child: Icon(Icons.auto_awesome, size: 18, color: context.colors.secondary),
                )
              : null),
    );
  }

  Future<void> _pickDate(bool isPickup) async {
    final initial = (isPickup ? pickup : delivery) ?? pickup ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => isPickup ? pickup = picked : delivery = picked);
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final store = context.read<AppStore>();
    final navigator = Navigator.of(context);
    try {
      final broker = await store.findOrCreateBroker(
        name: brokerName.text,
        mcNumber: brokerMc.text,
        email: brokerEmail.text.trim().isEmpty ? null : brokerEmail.text.trim(),
        contactName: brokerContact.text.trim().isEmpty ? null : brokerContact.text.trim(),
        phone: widget.scanned?.brokerPhone,
      );
      // An edit can correct the broker's details too.
      if (widget.existing != null) {
        await store.saveBroker(
          broker.copyWith(
            email: brokerEmail.text.trim(),
            contactName: brokerContact.text.trim(),
            mcNumber: brokerMc.text.replaceAll(RegExp(r'\D'), ''),
          ),
        );
      }
      final now = store.now;
      final base = widget.existing;
      final load = Load(
        id: base?.id,
        brokerId: broker.id!,
        reference: reference.text.trim(),
        originCity: originCity.text,
        originState: originState.text,
        destCity: destCity.text,
        destState: destState.text,
        pickupDate: pickup,
        deliveryDate: delivery,
        linehaul: parseCents(linehaul.text) ?? 0,
        extras: [
          for (final x in extras)
            if ((parseCents(x.amount.text) ?? 0) != 0)
              LoadExtra(kind: x.kind, amount: parseCents(x.amount.text)!),
        ],
        miles: int.tryParse(miles.text.replaceAll(',', '')),
        equipment: equipment.text,
        commodity: commodity.text,
        weightLbs: int.tryParse(weight.text.replaceAll(',', '')),
        notes: notes.text,
        sourceFile: base?.sourceFile ?? widget.sourceFile,
        sourceText: base?.sourceText ?? widget.sourceText,
        createdAt: base?.createdAt ?? now,
        updatedAt: now,
      );
      final saved = await store.saveLoad(load);
      if (base == null) {
        navigator.pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => LoadDetailScreen(loadId: saved.id!, justAdded: true),
          ),
        );
      } else {
        navigator.pop();
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String? _required(String? v) => (v == null || v.trim().isEmpty) ? 'Required' : null;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final scanned = widget.scanned;
    final milesValue = int.tryParse(miles.text.replaceAll(',', ''));
    const gap = SizedBox(height: 12);

    return Scaffold(
      appBar: AppBar(title: Text(widget.existing == null ? 'New load' : 'Edit load')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
          children: [
            if (scanned != null) ...[
              NoticeBanner(
                icon: Icons.auto_awesome,
                text: _review.isEmpty
                    ? 'Filled in from your rate confirmation. Give it a quick look.'
                    : 'Filled in from your rate confirmation. '
                          '${plural(_review.length, 'field')} highlighted for a second look.',
              ),
              const SizedBox(height: 16),
            ],
            _Header('Broker'),
            RawAutocomplete<Broker>(
              textEditingController: brokerName,
              focusNode: _brokerFocus,
              optionsBuilder: (v) {
                final q = v.text.toLowerCase().trim();
                if (q.isEmpty) return const Iterable<Broker>.empty();
                return store.brokers.where((b) => b.name.toLowerCase().contains(q)).take(5);
              },
              displayStringForOption: (b) => b.name,
              onSelected: (b) {
                brokerMc.text = b.mcNumber ?? brokerMc.text;
                brokerEmail.text = b.email ?? brokerEmail.text;
                brokerContact.text = b.contactName ?? brokerContact.text;
              },
              fieldViewBuilder: (context, controller, focus, onSubmit) => TextFormField(
                controller: controller,
                focusNode: focus,
                textCapitalization: TextCapitalization.words,
                decoration: _dec('Broker name', field: RateConField.brokerName),
                validator: _required,
              ),
              optionsViewBuilder: (context, onSelected, options) => Align(
                alignment: Alignment.topLeft,
                child: Material(
                  elevation: 4,
                  borderRadius: BorderRadius.circular(14),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 240, maxWidth: 360),
                    child: ListView(
                      padding: EdgeInsets.zero,
                      shrinkWrap: true,
                      children: [
                        for (final b in options)
                          ListTile(
                            title: Text(b.name),
                            subtitle: b.mcNumber == null ? null : Text(b.displayMc),
                            onTap: () => onSelected(b),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            gap,
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: brokerMc,
                    keyboardType: TextInputType.number,
                    decoration: _dec('MC number', field: RateConField.brokerMc, prefix: 'MC '),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: brokerContact,
                    textCapitalization: TextCapitalization.words,
                    decoration: _dec('Contact', field: RateConField.brokerContact),
                  ),
                ),
              ],
            ),
            gap,
            TextFormField(
              controller: brokerEmail,
              keyboardType: TextInputType.emailAddress,
              decoration: _dec('Email for records requests', field: RateConField.brokerEmail),
            ),
            const SizedBox(height: 24),
            _Header('Lane'),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    controller: originCity,
                    textCapitalization: TextCapitalization.words,
                    decoration: _dec('Pickup city', field: RateConField.origin),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: originState,
                    textCapitalization: TextCapitalization.characters,
                    maxLength: 2,
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[A-Za-z]'))],
                    decoration: _dec(
                      'State',
                      field: RateConField.origin,
                      compact: true,
                    ).copyWith(counterText: ''),
                    validator: (v) => (v ?? '').trim().isEmpty && originCity.text.trim().isEmpty
                        ? 'Required'
                        : null,
                  ),
                ),
              ],
            ),
            gap,
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    controller: destCity,
                    textCapitalization: TextCapitalization.words,
                    decoration: _dec('Delivery city', field: RateConField.destination),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: destState,
                    textCapitalization: TextCapitalization.characters,
                    maxLength: 2,
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[A-Za-z]'))],
                    decoration: _dec(
                      'State',
                      field: RateConField.destination,
                      compact: true,
                    ).copyWith(counterText: ''),
                    validator: (v) => (v ?? '').trim().isEmpty && destCity.text.trim().isEmpty
                        ? 'Required'
                        : null,
                  ),
                ),
              ],
            ),
            gap,
            Row(
              children: [
                Expanded(
                  child: _DateField(
                    label: 'Pickup',
                    value: pickup,
                    onTap: () => _pickDate(true),
                    review: _review.contains(RateConField.pickupDate),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _DateField(
                    label: 'Delivery',
                    value: delivery,
                    onTap: () => _pickDate(false),
                    review: _review.contains(RateConField.deliveryDate),
                  ),
                ),
              ],
            ),
            gap,
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: reference,
                    textCapitalization: TextCapitalization.characters,
                    decoration: _dec('Load number', field: RateConField.reference),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: miles,
                    keyboardType: TextInputType.number,
                    decoration: _dec('Miles', field: RateConField.miles),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            _Header('Pay'),
            TextFormField(
              controller: linehaul,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: _dec('Linehaul', field: RateConField.linehaul, prefix: r'$ '),
              validator: (v) => parseCents(v) == null ? 'Enter the rate' : null,
            ),
            for (final (i, x) in extras.indexed) ...[
              gap,
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: DropdownButtonFormField<ExtraKind>(
                      initialValue: x.kind,
                      decoration: _dec('Extra', field: RateConField.extras),
                      items: [
                        for (final k in ExtraKind.values)
                          DropdownMenuItem(value: k, child: Text(k.label)),
                      ],
                      onChanged: (k) => setState(() => x.kind = k ?? x.kind),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: x.amount,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: _dec('Amount', prefix: r'$ '),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Remove',
                    icon: const Icon(Icons.remove_circle_outline),
                    onPressed: () => setState(() => extras.removeAt(i).amount.dispose()),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => setState(() => extras.add(_ExtraRow(ExtraKind.fuel, null))),
                icon: const Icon(Icons.add),
                label: const Text('Add extra pay (fuel, detention, lumper…)'),
              ),
            ),
            const SizedBox(height: 8),
            SectionCard(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              child: Column(
                children: [
                  AmountRow(label: 'Total carrier pay', value: formatCents(_total), strong: true),
                  if (milesValue != null && milesValue > 0)
                    AmountRow(
                      label: 'Rate per mile',
                      value: formatRatePerMile(_total / milesValue),
                    ),
                  if (scanned?.total != null && scanned!.total != _total)
                    AmountRow(
                      label: 'Total on the rate confirmation',
                      value: formatCents(scanned.total!),
                      color: context.semantic.warn,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            _Header('Details'),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: equipment,
                    textCapitalization: TextCapitalization.words,
                    decoration: _dec('Equipment', field: RateConField.equipment),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: weight,
                    keyboardType: TextInputType.number,
                    decoration: _dec('Weight (lbs)', field: RateConField.weight),
                  ),
                ),
              ],
            ),
            gap,
            TextFormField(
              controller: commodity,
              textCapitalization: TextCapitalization.sentences,
              decoration: _dec('Commodity', field: RateConField.commodity),
            ),
            gap,
            TextFormField(
              controller: notes,
              minLines: 2,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              decoration: _dec('Notes'),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(widget.existing == null ? 'Save load' : 'Save changes'),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10, left: 4),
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

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.onTap,
    this.review = false,
  });
  final String label;
  final DateTime? value;
  final VoidCallback onTap;
  final bool review;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(14),
    child: InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        suffixIcon: const Icon(Icons.event_outlined),
        enabledBorder: review
            ? OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: context.semantic.warn, width: 1.6),
              )
            : null,
      ),
      child: Text(value == null ? 'Add date' : dayMonthYear.format(value!)),
    ),
  );
}
