import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:wm_ui/wm_ui.dart';

import '../features/shell/home_shell.dart';
import 'dependencies.dart';

class WiremitApp extends StatelessWidget {
  const WiremitApp({super.key, required this.deps, this.home});

  final AppDependencies deps;

  /// Tests can start on a specific screen.
  final Widget? home;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      deps: deps,
      child: ListenableBuilder(
        listenable: deps.settings,
        builder: (context, _) => MaterialApp(
          title: 'Wiremit',
          debugShowCheckedModeBanner: false,
          navigatorKey: deps.navigatorKey,
          theme: buildWmTheme(Brightness.light),
          darkTheme: buildWmTheme(Brightness.dark),
          themeMode: deps.settings.themeMode,
          themeAnimationDuration: WmMotion.duration,
          themeAnimationCurve: WmMotion.curve,
          builder: (context, child) => _PhoneFrame(child: PrivacyCover(child: child!)),
          home: home ?? const HomeShell(),
        ),
      ),
    );
  }
}

/// Browser preview only: on a wide desktop window, show the app at phone
/// width in the middle instead of stretching a phone layout to 1500 px.
/// Has no effect on Android or iOS.
class _PhoneFrame extends StatelessWidget {
  const _PhoneFrame({required this.child});

  final Widget child;
  static const _maxWidth = 430.0;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    if (!kIsWeb || size.width <= _maxWidth + 80) return child;
    return ColoredBox(
      color: context.wm.surfaceMuted,
      child: Center(
        child: Container(
          width: _maxWidth,
          margin: const EdgeInsets.symmetric(vertical: WmSpace.x16),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: context.wm.divider, width: 2),
          ),
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(size: Size(_maxWidth, size.height - WmSpace.x32)),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Covers the whole app when it leaves the foreground, so the app-switcher
/// snapshot never shows balances or card details (iOS takes the snapshot
/// on "inactive"; Android also gets FLAG_SECURE while details are shown).
class PrivacyCover extends StatefulWidget {
  const PrivacyCover({super.key, required this.child});

  final Widget child;

  @override
  State<PrivacyCover> createState() => _PrivacyCoverState();
}

class _PrivacyCoverState extends State<PrivacyCover> {
  late final AppLifecycleListener _listener;
  bool _covered = false;

  @override
  void initState() {
    super.initState();
    _listener = AppLifecycleListener(
      onInactive: () => _set(true),
      onHide: () => _set(true),
      onResume: () => _set(false),
    );
  }

  void _set(bool v) {
    // Browsers have no app switcher, and "inactive" there just means the
    // tab lost focus. Covering on every click into DevTools would only
    // get in the way of testing.
    if (kIsWeb) return;
    if (mounted && v != _covered) setState(() => _covered = v);
  }

  @override
  void dispose() {
    _listener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    return Stack(
      children: [
        widget.child,
        if (_covered)
          Positioned.fill(
            child: ColoredBox(
              color: c.background,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    WmIcon(WmIcons.lock, size: 40, color: c.primary),
                    const SizedBox(height: WmSpace.x12),
                    Text(
                      'wiremit',
                      style: WmType.title.copyWith(color: c.textPrimary, decoration: TextDecoration.none),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
