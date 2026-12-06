import 'dart:ui';

import 'package:flutter/material.dart';
import '../theme/windeck_theme.dart';

/// A floating "liquid glass" bottom dock: translucent blurred pill, a hairline
/// rim, a specular top edge and one highlighted item.
///
/// It is deliberately stateless — the owning screen decides which tab is
/// selected and hides the dock entirely when it wants a clean canvas (for
/// example in fullscreen deck mode). Every colour comes from [Wd], so the same
/// dock reads correctly on the AMOLED-black and the light theme.
class DockItem {
  const DockItem({required this.icon, required this.label});

  final IconData icon;
  final String label;
}

class LiquidGlassDock extends StatelessWidget {
  const LiquidGlassDock({
    super.key,
    required this.items,
    required this.index,
    required this.onSelected,
    this.accent,
  });

  final List<DockItem> items;
  final int index;
  final ValueChanged<int> onSelected;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final tint = accent ?? Wd.accent;
    final isLight = Wd.isLight;

    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: BackdropFilter(
        filter:
            ImageFilter.blur(sigmaX: 26, sigmaY: 26, tileMode: TileMode.clamp),
        child: Container(
          height: 64,
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isLight
                  ? [
                      Colors.white.withValues(alpha: 0.88),
                      Colors.white.withValues(alpha: 0.62),
                    ]
                  : [
                      Colors.white.withValues(alpha: 0.10),
                      Colors.white.withValues(alpha: 0.035),
                    ],
            ),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: isLight
                  ? Colors.white.withValues(alpha: 0.9)
                  : Colors.white.withValues(alpha: 0.13),
            ),
            boxShadow: [
              BoxShadow(
                color: Wd.shadowA(0.55),
                blurRadius: 34,
                spreadRadius: -10,
                offset: const Offset(0, 14),
              ),
              // Specular top edge — the "liquid" highlight.
              BoxShadow(
                color: isLight
                    ? Colors.white.withValues(alpha: 0.9)
                    : Colors.white.withValues(alpha: 0.06),
                blurRadius: 8,
                spreadRadius: -6,
                offset: const Offset(0, -1),
              ),
            ],
          ),
          child: Row(
            children: List.generate(items.length, (i) {
              final selected = i == index;
              final item = items[i];
              return Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onSelected(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOut,
                    decoration: BoxDecoration(
                      color: selected
                          ? tint.withValues(alpha: isLight ? 0.14 : 0.16)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: selected
                            ? tint.withValues(alpha: isLight ? 0.45 : 0.38)
                            : Colors.transparent,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          item.icon,
                          size: 19,
                          color: selected ? tint : Wd.fgA(0.55),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                            color: selected ? tint : Wd.fgA(0.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
