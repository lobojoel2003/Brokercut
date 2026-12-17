import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/money.dart';
import '../../data/models.dart';
import '../../domain/analytics.dart';
import '../../theme/app_theme.dart';

/// Horizontal bar splitting what the shipper paid into the truck's pay and
/// the broker's share.
class SplitBar extends StatelessWidget {
  const SplitBar({super.key, required this.carrier, required this.broker, this.height = 10});

  final int carrier;
  final int broker;
  final double height;

  @override
  Widget build(BuildContext context) {
    final s = context.semantic;
    final total = carrier + math.max(broker, 0);
    final brokerFlex = total <= 0 ? 0 : (math.max(broker, 0) * 1000 / total).round();
    final carrierFlex = 1000 - brokerFlex;
    return Semantics(
      label: 'Carrier ${formatCents(carrier)}, broker ${formatCents(broker)}',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(height),
        child: SizedBox(
          height: height,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (carrierFlex > 0)
                Expanded(
                  flex: carrierFlex,
                  child: ColoredBox(color: s.carrier),
                ),
              if (brokerFlex > 0 && carrierFlex > 0) SizedBox(width: height / 4),
              if (brokerFlex > 0)
                Expanded(
                  flex: brokerFlex,
                  child: ColoredBox(color: s.broker),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A small colored dot with a label, used in legends.
class LegendDot extends StatelessWidget {
  const LegendDot({super.key, required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
      ),
      const SizedBox(width: 6),
      Text(
        label,
        style: context.text.labelMedium?.copyWith(color: context.colors.onSurfaceVariant),
      ),
    ],
  );
}

/// Ring showing how much of the response window has passed.
class ClockRing extends StatelessWidget {
  const ClockRing({
    super.key,
    required this.elapsed,
    required this.window,
    required this.color,
    this.size = 48,
    this.label,
  });

  final int elapsed;
  final int window;
  final Color color;
  final double size;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final progress = window <= 0 ? 1.0 : (elapsed / window).clamp(0.0, 1.0);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RingPainter(
          progress: progress,
          color: color,
          track: context.colors.outlineVariant,
          stroke: size / 9,
        ),
        child: Center(
          child: Text(
            label ?? '${math.min(elapsed, 99)}/$window',
            style: context.text.labelSmall?.copyWith(
              fontWeight: FontWeight.w800,
              fontFeatures: tabular,
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.color,
    required this.track,
    required this.stroke,
  });
  final double progress;
  final Color color;
  final Color track;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final r = rect.deflate(stroke / 2);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = track;
    canvas.drawArc(r, 0, math.pi * 2, false, base);
    if (progress > 0) {
      final fg = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = color;
      canvas.drawArc(r, -math.pi / 2, math.pi * 2 * progress, false, fg);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.color != color || old.track != track;
}

/// Letter grade in a rounded square.
class GradeBadge extends StatelessWidget {
  const GradeBadge({super.key, required this.grade, this.size = 52});
  final Grade? grade;
  final double size;

  static Color colorFor(BuildContext context, Grade? g) {
    final s = context.semantic;
    return switch (g) {
      Grade.a => s.good,
      Grade.b => const Color(0xFF6FAF3A),
      Grade.c => s.warn,
      Grade.d => const Color(0xFFE77A2E),
      Grade.f => s.bad,
      null => s.muted,
    };
  }

  @override
  Widget build(BuildContext context) {
    final color = colorFor(context, grade);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(size * 0.3),
        border: Border.all(color: color.withValues(alpha: 0.5), width: 1.5),
      ),
      alignment: Alignment.center,
      child: Text(
        grade?.label ?? '–',
        style: TextStyle(
          color: color,
          fontSize: size * 0.48,
          fontWeight: FontWeight.w900,
          height: 1,
        ),
      ),
    );
  }
}

/// A label over a big number.
class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.label, required this.value, this.color, this.caption});
  final String label;
  final String value;
  final Color? color;
  final String? caption;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        label,
        style: context.text.labelMedium?.copyWith(color: context.colors.onSurfaceVariant),
      ),
      const SizedBox(height: 2),
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          value,
          style: context.text.titleLarge?.copyWith(
            color: color,
            fontWeight: FontWeight.w800,
            fontFeatures: tabular,
          ),
        ),
      ),
      if (caption != null)
        Text(
          caption!,
          style: context.text.labelSmall?.copyWith(color: context.colors.onSurfaceVariant),
        ),
    ],
  );
}

/// Card with an optional title row.
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    this.title,
    this.trailing,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.color,
  });

  final String? title;
  final Widget? trailing;
  final Widget child;
  final EdgeInsets padding;
  final Color? color;

  @override
  Widget build(BuildContext context) => Card(
    color: color,
    child: Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            Row(
              children: [
                Expanded(child: Text(title!, style: context.text.titleMedium)),
                ?trailing,
              ],
            ),
            const SizedBox(height: 14),
          ],
          child,
        ],
      ),
    ),
  );
}

/// Pill showing where a request stands.
class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.label, required this.color, this.icon});
  final String label;
  final Color color;
  final IconData? icon;

  static StatusPill forPhase(BuildContext context, RequestPhase? phase, String label) {
    final s = context.semantic;
    final (color, icon) = switch (phase) {
      null => (s.muted, Icons.mail_outline),
      RequestPhase.open => (s.warn, Icons.schedule),
      RequestPhase.dueToday => (s.warn, Icons.alarm),
      RequestPhase.overdue => (s.bad, Icons.hourglass_bottom),
      RequestPhase.answeredOnTime => (s.good, Icons.check_circle),
      RequestPhase.answeredLate => (s.warn, Icons.check_circle_outline),
      RequestPhase.waiver => (s.bad, Icons.gpp_maybe_outlined),
      RequestPhase.refused => (s.bad, Icons.block),
    };
    return StatusPill(label: label, color: color, icon: icon);
  }

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.13),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[Icon(icon, size: 14, color: color), const SizedBox(width: 5)],
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: context.text.labelMedium?.copyWith(color: color, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );
}

/// Friendly empty state with the brand mark.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    required this.message,
    this.icon,
    this.actions = const [],
  });

  final String title;
  final String message;
  final IconData? icon;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon == null)
          Image.asset('assets/branding/mark.png', width: 88, height: 88)
        else
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: context.colors.secondaryContainer,
              borderRadius: BorderRadius.circular(26),
            ),
            child: Icon(icon, size: 40, color: context.colors.onSecondaryContainer),
          ),
        const SizedBox(height: 20),
        Text(title, textAlign: TextAlign.center, style: context.text.titleLarge),
        const SizedBox(height: 8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
        ),
        if (actions.isNotEmpty) ...[
          const SizedBox(height: 22),
          ...actions.expand((a) => [a, const SizedBox(height: 10)]).take(actions.length * 2 - 1),
        ],
      ],
    ),
  );
}

/// Banner for something that needs the driver's attention.
class NoticeBanner extends StatelessWidget {
  const NoticeBanner({
    super.key,
    required this.icon,
    required this.text,
    this.action,
    this.onTap,
    this.color,
  });

  final IconData icon;
  final String text;
  final String? action;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.colors.secondary;
    return Material(
      color: c.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
          child: Row(
            children: [
              Icon(icon, color: c, size: 22),
              const SizedBox(width: 12),
              Expanded(child: Text(text, style: context.text.bodyMedium)),
              if (action != null) Text(action!, style: context.text.labelLarge?.copyWith(color: c)),
              if (onTap != null) Icon(Icons.chevron_right, color: c),
            ],
          ),
        ),
      ),
    );
  }
}

/// Simple label/value row for money breakdowns.
class AmountRow extends StatelessWidget {
  const AmountRow({
    super.key,
    required this.label,
    required this.value,
    this.strong = false,
    this.color,
    this.leading,
  });

  final String label;
  final String value;
  final bool strong;
  final Color? color;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final style = strong
        ? context.text.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
            fontFeatures: tabular,
            color: color,
          )
        : context.text.bodyLarge?.copyWith(fontFeatures: tabular, color: color);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 10)],
          Expanded(
            child: Text(
              label,
              style: strong
                  ? context.text.titleMedium
                  : context.text.bodyLarge?.copyWith(color: context.colors.onSurfaceVariant),
            ),
          ),
          Text(value, style: style),
        ],
      ),
    );
  }
}

/// Vertical stacked bars: carrier pay with the broker's share on top.
class MonthBars extends StatelessWidget {
  const MonthBars({super.key, required this.months, required this.labelFor, this.height = 150});

  final List<MonthStat> months;
  final String Function(DateTime) labelFor;
  final double height;

  @override
  Widget build(BuildContext context) {
    final s = context.semantic;
    final max = months.fold<int>(
      1,
      (m, x) => math.max(m, x.totals.carrierPay + math.max(0, x.totals.brokerKept)),
    );
    final bars = height - 4; // room for the gap between segments
    return SizedBox(
      height: height + 24,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final m in months)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (m.totals.brokerKept > 0)
                      Container(
                        height: bars * m.totals.brokerKept / max,
                        decoration: BoxDecoration(
                          color: s.broker,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                        ),
                      ),
                    if (m.totals.brokerKept > 0) const SizedBox(height: 2),
                    Container(
                      height: math.max(2, bars * m.totals.carrierPay / max),
                      decoration: BoxDecoration(
                        color: m.totals.carrierPay == 0 ? context.colors.outlineVariant : s.carrier,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(m.totals.brokerKept > 0 ? 2 : 6),
                          bottom: const Radius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      labelFor(m.month),
                      style: context.text.labelSmall?.copyWith(
                        color: context.colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A thin horizontal meter (0..1) with a trailing label.
class ShareMeter extends StatelessWidget {
  const ShareMeter({super.key, required this.ratio, required this.max, this.color});
  final double ratio;
  final double max;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.semantic.broker;
    final f = max <= 0 ? 0.0 : (ratio / max).clamp(0.0, 1.0);
    return LayoutBuilder(
      builder: (context, box) => Stack(
        children: [
          Container(
            height: 8,
            decoration: BoxDecoration(
              color: context.colors.outlineVariant,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          Container(
            width: box.maxWidth * f,
            height: 8,
            decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(8)),
          ),
        ],
      ),
    );
  }
}

/// "Atlanta, GA → Dallas, TX" with a drawn arrow, so it never depends on the
/// font having an arrow glyph.
class LaneText extends StatelessWidget {
  const LaneText({
    super.key,
    required this.from,
    required this.to,
    this.style,
    this.maxLines = 2,
    this.suffix,
  });

  /// From a state-level lane key such as `GA → TX`.
  factory LaneText.key(String key, {TextStyle? style}) {
    final parts = key.split(' → ');
    return LaneText(from: parts.first, to: parts.length > 1 ? parts[1] : '', style: style);
  }

  final String from;
  final String to;
  final TextStyle? style;
  final int maxLines;

  /// Extra text after the lane, e.g. a load number.
  final String? suffix;

  @override
  Widget build(BuildContext context) {
    final base = style ?? DefaultTextStyle.of(context).style;
    final size = (base.fontSize ?? 14) * 0.9;
    return Text.rich(
      TextSpan(
        style: base,
        children: [
          TextSpan(text: from),
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: size * 0.3),
              child: Icon(Icons.arrow_forward_rounded, size: size, color: context.semantic.carrier),
            ),
          ),
          TextSpan(text: to),
          if (suffix != null) TextSpan(text: suffix),
        ],
      ),
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
    );
  }
}
