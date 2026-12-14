import 'package:flutter/material.dart';

/// Stitch `clinical_serenity/DESIGN.md` — Clinical Serenity.
abstract final class LulunaColors {
  static const primary = Color(0xFF26408A);
  static const onPrimary = Color(0xFFFFFFFF);
  static const primaryDeep = Color(0xFF1E293B);
  static const primaryContainer = Color(0xFF26408A);
  static const onPrimaryContainer = Color(0xFFA8C0F8);
  /// Logo crescent (açık mor / periwinkle).
  static const moon = Color(0xFFA8C0F8);
  /// Dolu buton — [moon] açık mavisinin koyu hali (metin rengi değil).
  static const button = Color(0xFF26408A);
  static const onButton = Color(0xFFFFFFFF);
  static const secondary = Color(0xFF5B6FC4);
  static const onSecondary = Color(0xFFFFFFFF);
  static const secondaryContainer = Color(0xFFA8C0F8);
  static const onSecondaryContainer = Color(0xFF2F3B73);
  static const tertiary = Color(0xFF3E1E01);
  static const onTertiary = Color(0xFFFFFFFF);
  static const tertiaryContainer = Color(0xFF583312);
  static const onTertiaryContainer = Color(0xFFD19B72);
  static const error = Color(0xFFBA1A1A);
  static const onError = Color(0xFFFFFFFF);
  static const errorContainer = Color(0xFFFFDAD6);
  static const onErrorContainer = Color(0xFF93000A);
  static const surface = Color(0xFFF8F9FA);
  static const atmosphericEnd = Color(0xFFF2F4FC);
  static const atmosphericStudent = Color(0xFFE8ECFB);
  static const onSurface = Color(0xFF191C1D);
  static const onSurfaceVariant = Color(0xFF40484A);
  static const surfaceContainerLowest = Color(0xFFFFFFFF);
  static const surfaceContainerLow = Color(0xFFF3F4F4);
  static const surfaceContainer = Color(0xFFEDEEEE);
  static const surfaceContainerHigh = Color(0xFFE7E8E8);
  static const surfaceContainerHighest = Color(0xFFE1E3E3);
  static const outline = Color(0xFF70797A);
  static const outlineVariant = Color(0xFFC0C8CA);
  static const syncBanner = Color(0xFFD9E1FA);
  static const badgeBg = Color(0xFFE7E9FF);
  static const badgeFg = Color(0xFF3F51B5);
  static const crisisRed = Color(0xFFE53935);

  /// LuLuna Standart Kart Gölgeleri (LulunaShadows üzerinden alınır)
  static List<BoxShadow> get softTealShadow => LulunaShadows.card;
  static List<BoxShadow> get cardTealShadow => LulunaShadows.hero;
}

/// LuLuna Standart 3 Köşe Kuralı:
/// 1. Küçük elemanlar (Çipler, etiketler, butonlar): 12px - 16px
/// 2. Ana Kartlar: 20px (standart) / 24px (hero / büyük kartlar)
/// 3. Alt Sayfalar & Modallar: 28px (yalnızca üst köşeler veya dialog)
abstract final class LulunaRadius {
  /// Çipler, küçük etiketler, bildirim rozetleri: 12px
  static const double chip = 12.0;
  static const BorderRadius chipBorder = BorderRadius.all(Radius.circular(chip));

  /// Butonlar & Form giriş alanları: 16px
  static const double button = 16.0;
  static const BorderRadius buttonBorder = BorderRadius.all(Radius.circular(button));

  /// Standart Ana Kartlar: 20px
  static const double card = 20.0;
  static const BorderRadius cardBorder = BorderRadius.all(Radius.circular(card));

  /// Büyük / Hero Kartlar: 24px
  static const double cardLarge = 24.0;
  static const BorderRadius cardLargeBorder = BorderRadius.all(Radius.circular(cardLarge));

  /// Alt Sayfalar (Bottom Sheet): 28px (yalnızca üst köşeler)
  static const double sheet = 28.0;
  static const BorderRadius sheetBorder = BorderRadius.vertical(top: Radius.circular(sheet));

  /// Modal & Dialog pencereler: 28px (tüm köşeler)
  static const BorderRadius modalBorder = BorderRadius.all(Radius.circular(sheet));
}

/// LuLuna Tek Tip Yumuşak & Modern Gölge Kuralı
abstract final class LulunaShadows {
  /// Standart yumuşak kart gölgesi (göz yormayan kurumsal lacivert derinliği)
  static List<BoxShadow> get card => [
        BoxShadow(
          color: const Color(0xFF26408A).withValues(alpha: 0.06),
          blurRadius: 18,
          offset: const Offset(0, 4),
        ),
        BoxShadow(
          color: const Color(0xFF1E293B).withValues(alpha: 0.02),
          blurRadius: 4,
          offset: const Offset(0, 1),
        ),
      ];

  /// Vurgulu / Hero / Yüzen kart gölgesi
  static List<BoxShadow> get hero => [
        BoxShadow(
          color: const Color(0xFF26408A).withValues(alpha: 0.09),
          blurRadius: 22,
          offset: const Offset(0, 6),
        ),
        BoxShadow(
          color: const Color(0xFF1E293B).withValues(alpha: 0.03),
          blurRadius: 6,
          offset: const Offset(0, 2),
        ),
      ];

  /// Alt sayfa (Bottom Sheet) tepe gölgesi
  static List<BoxShadow> get sheet => [
        BoxShadow(
          color: const Color(0xFF26408A).withValues(alpha: 0.10),
          blurRadius: 24,
          offset: const Offset(0, -4),
        ),
      ];

  /// Küçük buton / badge gölgesi
  static List<BoxShadow> get subtle => [
        BoxShadow(
          color: const Color(0xFF26408A).withValues(alpha: 0.05),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ];
}

abstract final class LulunaTheme {
  static const manrope = 'Manrope';

  static ThemeData? _lightCache;

  static ThemeData light() => _lightCache ??= _buildLight();

  static ColorScheme get _scheme => const ColorScheme(
        brightness: Brightness.light,
        primary: LulunaColors.primary,
        onPrimary: LulunaColors.onPrimary,
        primaryContainer: LulunaColors.primaryContainer,
        onPrimaryContainer: LulunaColors.onPrimaryContainer,
        secondary: LulunaColors.secondary,
        onSecondary: LulunaColors.onSecondary,
        secondaryContainer: LulunaColors.secondaryContainer,
        onSecondaryContainer: LulunaColors.onSecondaryContainer,
        tertiary: LulunaColors.tertiary,
        onTertiary: LulunaColors.onTertiary,
        tertiaryContainer: LulunaColors.tertiaryContainer,
        onTertiaryContainer: LulunaColors.onTertiaryContainer,
        error: LulunaColors.error,
        onError: LulunaColors.onError,
        errorContainer: LulunaColors.errorContainer,
        onErrorContainer: LulunaColors.onErrorContainer,
        surface: LulunaColors.surface,
        onSurface: LulunaColors.onSurface,
        onSurfaceVariant: LulunaColors.onSurfaceVariant,
        outline: LulunaColors.outline,
        outlineVariant: LulunaColors.outlineVariant,
        surfaceContainerLowest: LulunaColors.surfaceContainerLowest,
        surfaceContainerLow: LulunaColors.surfaceContainerLow,
        surfaceContainer: LulunaColors.surfaceContainer,
        surfaceContainerHigh: LulunaColors.surfaceContainerHigh,
        surfaceContainerHighest: LulunaColors.surfaceContainerHighest,
      );

  static ThemeData _buildLight() {
    final scheme = _scheme;
    const heading = TextStyle(
      fontFamily: manrope,
      color: LulunaColors.onSurface,
    );
    const body = TextStyle(
      fontFamily: manrope,
      color: LulunaColors.onSurface,
    );

    final textTheme = TextTheme(
      displaySmall: heading.copyWith(
        fontWeight: FontWeight.w700,
        fontSize: 32,
        letterSpacing: -0.02 * 32,
      ),
      headlineLarge: heading.copyWith(
        fontSize: 26,
        height: 32 / 26,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.01 * 26,
      ),
      headlineMedium: heading.copyWith(
        fontSize: 24,
        height: 32 / 24,
        fontWeight: FontWeight.w600,
      ),
      headlineSmall: heading.copyWith(
        fontWeight: FontWeight.w700,
      ),
      titleLarge: heading.copyWith(
        fontWeight: FontWeight.w600,
      ),
      titleMedium: body.copyWith(
        fontWeight: FontWeight.w500,
      ),
      bodyLarge: body.copyWith(
        fontSize: 18,
        height: 28 / 18,
      ),
      bodyMedium: body.copyWith(
        fontSize: 16,
        height: 24 / 16,
      ),
      bodySmall: body.copyWith(
        color: LulunaColors.onSurfaceVariant,
      ),
      labelLarge: body.copyWith(
        fontWeight: FontWeight.w500,
      ),
      labelMedium: body.copyWith(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.01 * 14,
      ),
      labelSmall: body.copyWith(
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.05 * 12,
        color: LulunaColors.onSurfaceVariant,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: manrope,
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.transparent,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        centerTitle: true,
        backgroundColor: Colors.transparent,
        foregroundColor: LulunaColors.primary,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: const IconThemeData(color: LulunaColors.primary),
        actionsIconTheme: const IconThemeData(color: LulunaColors.primary),
        titleTextStyle: heading.copyWith(
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: LulunaColors.surfaceContainerLowest,
        elevation: 0,
        shadowColor: LulunaColors.primary.withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(
          borderRadius: LulunaRadius.cardBorder,
          side: BorderSide(
            color: LulunaColors.outlineVariant.withValues(alpha: 0.3),
          ),
        ),
        margin: EdgeInsets.zero,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: LulunaRadius.sheetBorder,
        ),
        clipBehavior: Clip.antiAlias,
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: LulunaRadius.modalBorder,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: LulunaColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: LulunaColors.primary,
            width: 2,
          ),
        ),
        labelStyle: const TextStyle(color: LulunaColors.onSurfaceVariant),
        hintStyle: TextStyle(
          color: LulunaColors.onSurfaceVariant.withValues(alpha: 0.55),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: LulunaColors.button,
          foregroundColor: LulunaColors.onButton,
          minimumSize: const Size.fromHeight(56),
          elevation: 2,
          shadowColor: LulunaColors.button.withValues(alpha: 0.22),
          textStyle: heading.copyWith(
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: LulunaColors.button,
          minimumSize: const Size(48, 48),
          textStyle: heading.copyWith(
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
          side: const BorderSide(color: LulunaColors.outlineVariant),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: LulunaColors.button,
          minimumSize: const Size(48, 48),
          textStyle: body.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: LulunaColors.button,
        foregroundColor: LulunaColors.onButton,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: LulunaColors.button,
          foregroundColor: LulunaColors.onButton,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: LulunaColors.secondaryContainer,
        labelStyle: TextStyle(
          color: LulunaColors.onSecondaryContainer,
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
        side: BorderSide.none,
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      navigationBarTheme: NavigationBarThemeData(
        indicatorColor: LulunaColors.secondaryContainer.withValues(alpha: 0.55),
        elevation: 8,
        shadowColor: LulunaColors.primary.withValues(alpha: 0.1),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected
                ? LulunaColors.onSurface
                : LulunaColors.onSurfaceVariant,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected
                ? LulunaColors.primary
                : LulunaColors.onSurfaceVariant,
          );
        }),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return LulunaColors.onButton;
          }
          return LulunaColors.surfaceContainerLowest;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return LulunaColors.button;
          }
          return LulunaColors.surfaceContainerHighest;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return Colors.transparent;
          }
          return LulunaColors.outlineVariant;
        }),
      ),
      dividerTheme: const DividerThemeData(
        color: LulunaColors.outlineVariant,
        thickness: 1,
      ),
    );
  }
}
