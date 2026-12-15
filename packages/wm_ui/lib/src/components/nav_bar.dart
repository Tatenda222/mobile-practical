import 'package:flutter/material.dart';

import '../icons/wm_icon.dart';
import '../tokens/theme.dart';
import '../tokens/tokens.dart';

class WmNavItem {
  const WmNavItem({required this.icon, required this.label});

  final WmIcons icon;
  final String label;
}

/// Bottom navigation from wireframe 1: four outlined icons with labels.
/// The selected item uses the primary colour and a heavier label, so the
/// state isn't carried by colour alone.
class WmNavBar extends StatelessWidget {
  const WmNavBar({super.key, required this.items, required this.selected, required this.onSelected});

  final List<WmNavItem> items;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final c = context.wm;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.divider)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: WmSpace.x4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == selected,
                    label: '${items[i].label}, tab ${i + 1} of ${items.length}',
                    excludeSemantics: true,
                    child: InkResponse(
                      onTap: () => onSelected(i),
                      highlightColor: Colors.transparent,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 56),
                        child: Column(
                          // min: Scaffold gives the bottom bar the whole
                          // screen height as a loose limit; max would
                          // take all of it and leave the body 0 high.
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            WmIcon(items[i].icon, color: i == selected ? c.primary : c.textSecondary),
                            const SizedBox(height: WmSpace.x4),
                            Text(
                              items[i].label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              // Tab labels are capped at 1.5x: at 2x four
                              // labels can't fit a 360 wide phone. The
                              // screen reader label above is unaffected.
                              textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.5),
                              style: WmType.caption.copyWith(
                                color: i == selected ? c.primary : c.textSecondary,
                                fontWeight: i == selected ? FontWeight.w600 : FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
