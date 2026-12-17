import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/models.dart';
import '../../state/app_store.dart';
import '../../theme/app_theme.dart';

/// The carrier's details, used to sign letters.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.onboarding = false});

  /// When true, saving finishes onboarding instead of just popping.
  final bool onboarding;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _form = GlobalKey<FormState>();
  late final company = TextEditingController();
  late final contact = TextEditingController();
  late final mc = TextEditingController();
  late final dot = TextEditingController();
  late final email = TextEditingController();
  late final phone = TextEditingController();
  late final address = TextEditingController();

  @override
  void initState() {
    super.initState();
    final p = context.read<AppStore>().profile;
    company.text = p.companyName;
    contact.text = p.contactName;
    mc.text = p.mcNumber;
    dot.text = p.dotNumber;
    email.text = p.email;
    phone.text = p.phone;
    address.text = p.address;
  }

  @override
  void dispose() {
    for (final c in [company, contact, mc, dot, email, phone, address]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final store = context.read<AppStore>();
    final navigator = Navigator.of(context);
    await store.saveProfile(
      CarrierProfile(
        companyName: company.text.trim(),
        contactName: contact.text.trim(),
        mcNumber: mc.text.replaceAll(RegExp(r'\D'), ''),
        dotNumber: dot.text.replaceAll(RegExp(r'\D'), ''),
        email: email.text.trim(),
        phone: phone.text.trim(),
        address: address.text.trim(),
      ),
    );
    if (widget.onboarding) {
      await store.completeOnboarding();
      navigator.popUntil((r) => r.isFirst);
    } else {
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 12);
    String? need(String? v) => (v == null || v.trim().isEmpty) ? 'Required' : null;
    return Scaffold(
      appBar: AppBar(title: const Text('Your company')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
          children: [
            Text(
              'Letters are signed with these details, and your MC number is used to '
              'tell your own numbers apart from the broker\'s on rate confirmations. '
              'They never leave this phone except in letters you send.',
              style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: company,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Company name'),
              validator: need,
            ),
            gap,
            TextFormField(
              controller: contact,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Your name'),
              validator: need,
            ),
            gap,
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: mc,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'MC number', prefixText: 'MC '),
                    validator: (v) => (v ?? '').trim().isEmpty && dot.text.trim().isEmpty
                        ? 'MC or USDOT number'
                        : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: dot,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'USDOT number'),
                  ),
                ),
              ],
            ),
            gap,
            TextFormField(
              controller: email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            gap,
            TextFormField(
              controller: phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Phone'),
            ),
            gap,
            TextFormField(
              controller: address,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'City, state (optional)'),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(
            onPressed: _save,
            child: Text(widget.onboarding ? 'Start using Brokercut' : 'Save'),
          ),
        ),
      ),
    );
  }
}
