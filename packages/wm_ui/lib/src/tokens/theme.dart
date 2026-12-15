import 'package:flutter/material.dart';

import 'colors.dart';
import 'tokens.dart';

/// Builds the app theme from tokens. Flutter widgets we still use directly
/// (Scaffold, AppBar, Switch, SnackBar, sheets) are themed here so they
/// follow the same tokens as our own components.
ThemeData buildWmTheme(Brightness brightness) {
  final c = brightness == Brightness.dark ? WmColors.dark : WmColors.light;

  final scheme = ColorScheme(
    brightness: brightness,
    primary: c.primary,
    onPrimary: c.onPrimary,
    secondary: c.primary,
    onSecondary: c.onPrimary,
    error: c.error,
    onError: c.surface,
    surface: c.surface,
    onSurface: c.textPrimary,
    onSurfaceVariant: c.textSecondary,
    outline: c.border,
    outlineVariant: c.divider,
  );

  TextStyle t(TextStyle s, [Color? color]) => s.copyWith(color: color ?? c.textPrimary);

  final textTheme = TextTheme(
    displayLarge: t(WmType.display),
    displayMedium: t(WmType.display),
    displaySmall: t(WmType.display),
    headlineLarge: t(WmType.title),
    headlineMedium: t(WmType.title),
    headlineSmall: t(WmType.title),
    titleLarge: t(WmType.title),
    titleMedium: t(WmType.heading),
    titleSmall: t(WmType.heading),
    bodyLarge: t(WmType.body),
    bodyMedium: t(WmType.body),
    bodySmall: t(WmType.caption, c.textSecondary),
    labelLarge: t(WmType.button),
    labelMedium: t(WmType.caption),
    labelSmall: t(WmType.caption),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: WmType.family,
    package: WmType.package,
    textTheme: textTheme,
    scaffoldBackgroundColor: c.background,
    canvasColor: c.background,
    dividerColor: c.divider,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    extensions: [c],
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      },
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: c.background,
      foregroundColor: c.textPrimary,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: 0,
      titleTextStyle: t(WmType.heading),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.onPrimary : c.border),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.primary : c.surfaceMuted),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? c.primary : c.border,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: c.textPrimary,
      contentTextStyle: t(WmType.body, c.background),
      actionTextColor: c.background,
      shape: const RoundedRectangleBorder(borderRadius: WmRadius.cardAll),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: c.border,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(WmRadius.card))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: WmRadius.cardAll),
      titleTextStyle: t(WmType.heading),
      contentTextStyle: t(WmType.body, c.textSecondary),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: c.primary,
      linearTrackColor: c.surfaceMuted,
      circularTrackColor: c.surfaceMuted,
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: c.primary,
      selectionColor: c.primary.withValues(alpha: 0.3),
      selectionHandleColor: c.primary,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: WmSpace.x12, vertical: WmSpace.x12),
      hintStyle: t(WmType.body, c.textSecondary),
      errorStyle: t(WmType.caption, c.error),
      border: OutlineInputBorder(
        borderRadius: WmRadius.inputAll,
        borderSide: BorderSide(color: c.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: WmRadius.inputAll,
        borderSide: BorderSide(color: c.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: WmRadius.inputAll,
        borderSide: BorderSide(color: c.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: WmRadius.inputAll,
        borderSide: BorderSide(color: c.error),
      ),
    ),
  );
}

extension WmThemeContext on BuildContext {
  /// The active semantic colours. `context.wm.primary`, etc.
  WmColors get wm => Theme.of(this).extension<WmColors>() ?? WmColors.light;
}
