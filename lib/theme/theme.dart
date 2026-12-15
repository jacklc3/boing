import 'package:material_ui/material_ui.dart';

import 'colors.dart';

const String bodyFont = "Inter";
const String headingFont = "Bricolage Grotesque";

TextStyle heading(double size, FontWeight weight, {double letterSpacing = 0,
    double? height}) {
  return TextStyle(
    fontFamily: headingFont,
    fontSize: size,
    fontWeight: weight,
    letterSpacing: letterSpacing,
    height: height,
    color: BoingColors.ink,
  );
}

TextStyle body(double size, FontWeight weight, {Color color = BoingColors.ink,
    double? height, double letterSpacing = 0}) {
  return TextStyle(
    fontFamily: bodyFont,
    fontSize: size,
    fontWeight: weight,
    height: height,
    letterSpacing: letterSpacing,
    color: color,
  );
}

final TextTheme textTheme = TextTheme(
  displayLarge: heading(56, FontWeight.w800, letterSpacing: -2, height: 1),
  displayMedium: heading(40, FontWeight.w800, letterSpacing: -1, height: 1.05),
  displaySmall: heading(36, FontWeight.w800, letterSpacing: -0.5, height: 1.1),
  headlineLarge: heading(32, FontWeight.w800, letterSpacing: -0.5, height: 1.1),
  headlineMedium: heading(30, FontWeight.w800, letterSpacing: -0.5, height: 1.1),
  headlineSmall: heading(24, FontWeight.w600, height: 1.2),
  titleLarge: heading(22, FontWeight.w600, height: 1.2),
  titleMedium: body(17, FontWeight.w600, height: 1.3),
  titleSmall: body(16, FontWeight.w600, height: 1.3),
  bodyLarge: body(16, FontWeight.w400, height: 1.45),
  bodyMedium: body(15, FontWeight.w400, height: 1.45),
  bodySmall: body(14, FontWeight.w400, color: BoingColors.muted, height: 1.4),
  labelLarge: body(16, FontWeight.w600),
  labelMedium: body(13, FontWeight.w600, color: BoingColors.inkSoft),
  labelSmall: body(12, FontWeight.w600, color: BoingColors.muted,
    letterSpacing: 0.6),
);

const ColorScheme colorScheme = ColorScheme(
  brightness: Brightness.light,
  primary: BoingColors.primary,
  onPrimary: Colors.white,
  primaryContainer: BoingColors.tint,
  onPrimaryContainer: BoingColors.primaryDeep,
  secondary: BoingColors.accent,
  onSecondary: Colors.white,
  secondaryContainer: BoingColors.tintStrong,
  onSecondaryContainer: BoingColors.primaryDeep,
  tertiary: BoingColors.accent,
  onTertiary: Colors.white,
  error: BoingColors.danger,
  onError: Colors.white,
  errorContainer: BoingColors.dangerTint,
  onErrorContainer: BoingColors.danger,
  surface: BoingColors.ground,
  onSurface: BoingColors.ink,
  onSurfaceVariant: BoingColors.muted,
  surfaceContainerLowest: BoingColors.surface,
  surfaceContainerLow: BoingColors.surface,
  surfaceContainer: BoingColors.surface,
  surfaceContainerHigh: BoingColors.surface,
  surfaceContainerHighest: BoingColors.tint,
  surfaceTint: Colors.transparent,
  outline: BoingColors.outline,
  outlineVariant: BoingColors.border,
  shadow: BoingColors.ink,
  scrim: BoingColors.ink,
  inverseSurface: BoingColors.ink,
  onInverseSurface: Colors.white,
  inversePrimary: BoingColors.accentSoft,
);

const StadiumBorder pill = StadiumBorder();
const EdgeInsets pagePadding = EdgeInsets.fromLTRB(20, 20, 20, 28);
const Size buttonSize = Size(64, 52);

OutlineInputBorder inputBorder(Color color, double width) {
  return OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: color, width: width),
  );
}

final ThemeData boingTheme = ThemeData(
  useMaterial3: true,
  colorScheme: colorScheme,
  fontFamily: bodyFont,
  textTheme: textTheme,
  scaffoldBackgroundColor: BoingColors.ground,
  splashFactory: InkSparkle.splashFactory,
  filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
    minimumSize: buttonSize,
    padding: const EdgeInsets.symmetric(horizontal: 24),
    shape: pill,
    textStyle: textTheme.labelLarge,
    elevation: 0,
  )),
  outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(
    minimumSize: buttonSize,
    padding: const EdgeInsets.symmetric(horizontal: 24),
    shape: pill,
    backgroundColor: BoingColors.surface,
    foregroundColor: BoingColors.ink,
    side: const BorderSide(color: BoingColors.outline, width: 1.5),
    textStyle: textTheme.labelLarge,
  )),
  textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(
    minimumSize: const Size(44, 44),
    foregroundColor: BoingColors.primary,
    textStyle: body(14, FontWeight.w600),
  )),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: BoingColors.surface,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    hintStyle: body(16, FontWeight.w400, color: BoingColors.muted),
    helperStyle: body(12, FontWeight.w500, color: BoingColors.muted),
    counterStyle: body(12, FontWeight.w500, color: BoingColors.muted),
    errorStyle: body(12, FontWeight.w500, color: BoingColors.danger),
    helperMaxLines: 2,
    floatingLabelBehavior: FloatingLabelBehavior.never,
    border: inputBorder(BoingColors.line, 1.5),
    enabledBorder: inputBorder(BoingColors.line, 1.5),
    focusedBorder: inputBorder(BoingColors.primary, 2),
    errorBorder: inputBorder(BoingColors.danger, 1.5),
    focusedErrorBorder: inputBorder(BoingColors.danger, 2),
  ),
  textSelectionTheme: const TextSelectionThemeData(
    cursorColor: BoingColors.primary,
    selectionColor: BoingColors.tintStrong,
    selectionHandleColor: BoingColors.primary,
  ),
  switchTheme: SwitchThemeData(
    thumbColor: const WidgetStatePropertyAll(Colors.white),
    thumbIcon: const WidgetStatePropertyAll(Icon(null)),
    trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    trackColor: WidgetStateProperty.resolveWith((states) =>
      states.contains(WidgetState.selected)
        ? BoingColors.primary
        : BoingColors.outline),
  ),
  cardTheme: CardThemeData(
    color: BoingColors.surface,
    elevation: 0,
    margin: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: const BorderSide(color: BoingColors.border),
    ),
  ),
  dividerTheme: const DividerThemeData(
    color: BoingColors.divider,
    thickness: 1,
    space: 1,
  ),
  bottomSheetTheme: const BottomSheetThemeData(
    backgroundColor: BoingColors.surface,
    surfaceTintColor: Colors.transparent,
    modalBarrierColor: Color(0x731C1530),
    showDragHandle: true,
    dragHandleColor: BoingColors.outline,
    dragHandleSize: Size(40, 5),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
  ),
  popupMenuTheme: PopupMenuThemeData(
    color: BoingColors.surface,
    surfaceTintColor: Colors.transparent,
    elevation: 6,
    shadowColor: BoingColors.primary.withValues(alpha: 0.2),
    position: PopupMenuPosition.under,
    menuPadding: const EdgeInsets.symmetric(vertical: 6),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: const BorderSide(color: BoingColors.border),
    ),
    labelTextStyle: WidgetStatePropertyAll(textTheme.titleSmall),
  ),
  badgeTheme: BadgeThemeData(
    backgroundColor: BoingColors.primary,
    textColor: Colors.white,
    textStyle: body(11, FontWeight.w600),
  ),
  navigationBarTheme: NavigationBarThemeData(
    backgroundColor: BoingColors.surface,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    height: 68,
    indicatorColor: BoingColors.tint,
    indicatorShape: pill,
    labelTextStyle: WidgetStateProperty.resolveWith((states) =>
      states.contains(WidgetState.selected)
        ? body(12, FontWeight.w600, color: BoingColors.primary)
        : body(12, FontWeight.w500, color: BoingColors.muted)),
    iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
      size: 22,
      color: states.contains(WidgetState.selected)
        ? BoingColors.primary
        : BoingColors.muted)),
  ),
  snackBarTheme: SnackBarThemeData(
    behavior: SnackBarBehavior.floating,
    backgroundColor: BoingColors.ink,
    contentTextStyle: body(14, FontWeight.w500, color: Colors.white),
    actionTextColor: BoingColors.accentSoft,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
  ),
  chipTheme: ChipThemeData(
    backgroundColor: BoingColors.surface,
    selectedColor: BoingColors.tint,
    checkmarkColor: BoingColors.primaryDeep,
    labelStyle: body(14, FontWeight.w600),
    side: const BorderSide(color: BoingColors.outline, width: 1.5),
    shape: pill,
  ),
  progressIndicatorTheme: const ProgressIndicatorThemeData(
    color: BoingColors.primary,
  ),
);
