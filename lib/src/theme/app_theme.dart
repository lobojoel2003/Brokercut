import 'package:material_ui/material_ui.dart';

/// Brand palette: asphalt, highway amber and a coral for the broker's cut.
abstract final class BrandColors {
  static const asphalt = Color(0xFF15171C);
  static const asphaltRaised = Color(0xFF1D2027);
  static const asphaltHigh = Color(0xFF262A32);
  static const amber = Color(0xFFFFB21E);
  static const amberDeep = Color(0xFFE29500);
  static const coral = Color(0xFFFF5B3A);
  static const coralDeep = Color(0xFFE2421F);
  static const green = Color(0xFF2FBF71);
  static const greenDeep = Color(0xFF178A4E);
  static const paper = Color(0xFFF6F4EF);
}

/// Colors with meaning, so every screen draws money the same way.
@immutable
class Semantic extends ThemeExtension<Semantic> {
  const Semantic({
    required this.carrier,
    required this.broker,
    required this.good,
    required this.warn,
    required this.bad,
    required this.muted,
  });

  /// What the truck was paid.
  final Color carrier;

  /// What the broker kept.
  final Color broker;
  final Color good;
  final Color warn;
  final Color bad;
  final Color muted;

  static const light = Semantic(
    carrier: BrandColors.amberDeep,
    broker: BrandColors.coralDeep,
    good: BrandColors.greenDeep,
    warn: Color(0xFFB87400),
    bad: BrandColors.coralDeep,
    muted: Color(0xFF6B6F78),
  );

  static const dark = Semantic(
    carrier: BrandColors.amber,
    broker: BrandColors.coral,
    good: BrandColors.green,
    warn: BrandColors.amber,
    bad: BrandColors.coral,
    muted: Color(0xFF9BA0AA),
  );

  @override
  Semantic copyWith({
    Color? carrier,
    Color? broker,
    Color? good,
    Color? warn,
    Color? bad,
    Color? muted,
  }) => Semantic(
    carrier: carrier ?? this.carrier,
    broker: broker ?? this.broker,
    good: good ?? this.good,
    warn: warn ?? this.warn,
    bad: bad ?? this.bad,
    muted: muted ?? this.muted,
  );

  @override
  Semantic lerp(Semantic? other, double t) {
    if (other == null) return this;
    return Semantic(
      carrier: Color.lerp(carrier, other.carrier, t)!,
      broker: Color.lerp(broker, other.broker, t)!,
      good: Color.lerp(good, other.good, t)!,
      warn: Color.lerp(warn, other.warn, t)!,
      bad: Color.lerp(bad, other.bad, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
    );
  }
}

extension SemanticContext on BuildContext {
  Semantic get semantic => Theme.of(this).extension<Semantic>()!;
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get text => Theme.of(this).textTheme;
}

/// Tabular figures keep columns of money aligned.
const List<FontFeature> tabular = [FontFeature.tabularFigures()];

abstract final class AppTheme {
  static ThemeData light() => _build(
    const ColorScheme(
      brightness: Brightness.light,
      primary: BrandColors.asphalt,
      onPrimary: Colors.white,
      primaryContainer: Color(0xFFFFE6B3),
      onPrimaryContainer: Color(0xFF3D2900),
      secondary: BrandColors.amberDeep,
      onSecondary: BrandColors.asphalt,
      secondaryContainer: Color(0xFFFFEDC7),
      onSecondaryContainer: Color(0xFF3D2900),
      tertiary: BrandColors.coralDeep,
      onTertiary: Colors.white,
      error: Color(0xFFBA1A1A),
      onError: Colors.white,
      surface: BrandColors.paper,
      onSurface: Color(0xFF17191E),
      onSurfaceVariant: Color(0xFF5B5F68),
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: Color(0xFFFBFAF7),
      surfaceContainer: Colors.white,
      surfaceContainerHigh: Color(0xFFEFECE5),
      surfaceContainerHighest: Color(0xFFE6E2D9),
      outline: Color(0xFFB9B5AC),
      outlineVariant: Color(0xFFE3DFD6),
      inverseSurface: BrandColors.asphalt,
      onInverseSurface: Colors.white,
      inversePrimary: BrandColors.amber,
    ),
    Semantic.light,
  );

  static ThemeData dark() => _build(
    const ColorScheme(
      brightness: Brightness.dark,
      primary: BrandColors.amber,
      onPrimary: BrandColors.asphalt,
      primaryContainer: Color(0xFF4A3300),
      onPrimaryContainer: Color(0xFFFFDEA6),
      secondary: BrandColors.amber,
      onSecondary: BrandColors.asphalt,
      secondaryContainer: Color(0xFF3A2C10),
      onSecondaryContainer: Color(0xFFFFDEA6),
      tertiary: BrandColors.coral,
      onTertiary: BrandColors.asphalt,
      error: Color(0xFFFFB4AB),
      onError: Color(0xFF690005),
      surface: BrandColors.asphalt,
      onSurface: Color(0xFFECEDEF),
      onSurfaceVariant: Color(0xFFA9AEB8),
      surfaceContainerLowest: Color(0xFF101216),
      surfaceContainerLow: Color(0xFF191B21),
      surfaceContainer: BrandColors.asphaltRaised,
      surfaceContainerHigh: BrandColors.asphaltHigh,
      surfaceContainerHighest: Color(0xFF30343D),
      outline: Color(0xFF5E636D),
      outlineVariant: Color(0xFF30343D),
      inverseSurface: Color(0xFFECEDEF),
      onInverseSurface: BrandColors.asphalt,
      inversePrimary: BrandColors.amberDeep,
    ),
    Semantic.dark,
  );

  static ThemeData _build(ColorScheme scheme, Semantic semantic) {
    final base = ThemeData(colorScheme: scheme, useMaterial3: true);
    final text = base.textTheme.copyWith(
      displaySmall: base.textTheme.displaySmall?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -1,
        fontFeatures: tabular,
      ),
      headlineMedium: base.textTheme.headlineMedium?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.6,
      ),
      headlineSmall: base.textTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
      ),
      titleLarge: base.textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
      ),
      titleMedium: base.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      titleSmall: base.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
      labelLarge: base.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
    );
    final radius = BorderRadius.circular(20);
    return base.copyWith(
      textTheme: text,
      scaffoldBackgroundColor: scheme.surface,
      extensions: [semantic],
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: scheme.surfaceContainer,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.brightness == Brightness.dark
            ? const Color(0xFF3A2C10)
            : const Color(0xFFFFE6B3),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => text.labelMedium?.copyWith(
            fontWeight: s.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w500,
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: BrandColors.amber,
        foregroundColor: BrandColors.asphalt,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        extendedTextStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w800),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          textStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w800, fontSize: 15),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          side: BorderSide(color: scheme.outline),
          textStyle: text.labelLarge?.copyWith(fontSize: 15),
        ),
      ),
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(textStyle: text.labelLarge)),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainer,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.secondary, width: 2),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: scheme.brightness == Brightness.dark
              ? const Color(0xFF3A2C10)
              : const Color(0xFFFFE6B3),
          selectedForegroundColor: scheme.onSurface,
          textStyle: text.labelLarge,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}
