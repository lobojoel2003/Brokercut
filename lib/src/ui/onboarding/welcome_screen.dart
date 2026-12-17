import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../state/app_store.dart';
import '../../theme/app_theme.dart';
import '../settings/profile_screen.dart';

/// First-run screen.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.read<AppStore>();
    return Scaffold(
      backgroundColor: BrandColors.asphalt,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight - 48),
              child: Theme(
                data: AppTheme.dark(),
                child: Builder(
                  builder: (context) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 24),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Image.asset('assets/branding/mark.png', width: 76, height: 76),
                      ),
                      const SizedBox(height: 28),
                      Text(
                        'See what your\nbroker kept.',
                        style: context.text.displaySmall?.copyWith(
                          color: Colors.white,
                          height: 1.05,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Federal rule 49 CFR 371.3 lets you review the broker\'s record of every '
                        'load you haul. Brokercut makes asking for it one tap.',
                        style: context.text.bodyLarge?.copyWith(
                          color: const Color(0xFFB9BDC6),
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 32),
                      const _Point(
                        icon: Icons.document_scanner_outlined,
                        title: 'Snap the rate con',
                        text: 'Broker, MC, lane, rate and extras fill themselves in.',
                      ),
                      const _Point(
                        icon: Icons.outgoing_mail,
                        title: 'Request the records',
                        text: 'A polite letter citing the rule, with a five-business-day clock.',
                      ),
                      const _Point(
                        icon: Icons.pie_chart_outline,
                        title: 'See the cut',
                        text: 'Broker share per load and lane, and a scorecard of who answers.',
                      ),
                      const SizedBox(height: 32),
                      FilledButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const ProfileScreen(onboarding: true),
                          ),
                        ),
                        child: const Text('Set up my company'),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton(
                        onPressed: store.loadSampleData,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Color(0xFF3A3F49)),
                        ),
                        child: const Text('Explore with sample data'),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Your data stays on this phone. No account needed.',
                        textAlign: TextAlign.center,
                        style: context.text.bodySmall?.copyWith(color: const Color(0xFF8A8F99)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Point extends StatelessWidget {
  const _Point({required this.icon, required this.title, required this.text});
  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: const Color(0xFF262A32),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: BrandColors.amber),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: context.text.titleMedium?.copyWith(color: Colors.white)),
              const SizedBox(height: 2),
              Text(text, style: context.text.bodyMedium?.copyWith(color: const Color(0xFFB9BDC6))),
            ],
          ),
        ),
      ],
    ),
  );
}
