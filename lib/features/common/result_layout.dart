import 'package:flutter/material.dart';
import 'package:wm_ui/wm_ui.dart';

/// One layout for every outcome screen (Card added, wallet failures,
/// Liveness failed, Submitted): badge, title, message, details, then the
/// actions pinned at the bottom within thumb reach. Using the same
/// skeleton for good and bad news is what makes the two undrawn screens
/// feel like part of the system.
class ResultLayout extends StatelessWidget {
  const ResultLayout({
    super.key,
    required this.badge,
    required this.title,
    required this.message,
    required this.primary,
    this.secondary,
    this.details = const [],
  });

  final Widget badge;
  final String title;
  final String message;
  final List<Widget> details;
  final Widget primary;
  final Widget? secondary;

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(WmSpace.screen, WmSpace.x32, WmSpace.screen, WmSpace.x16),
            children: [
              Center(child: badge),
              const SizedBox(height: WmSpace.x24),
              Semantics(
                header: true,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: WmType.title.copyWith(color: c.textPrimary),
                ),
              ),
              const SizedBox(height: WmSpace.x8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: WmType.body.copyWith(color: c.textSecondary),
              ),
              if (details.isNotEmpty) ...[const SizedBox(height: WmSpace.x24), ...details],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(WmSpace.screen, WmSpace.x8, WmSpace.screen, WmSpace.x8),
          child: Column(children: [primary, ?secondary]),
        ),
      ],
    );
  }
}
