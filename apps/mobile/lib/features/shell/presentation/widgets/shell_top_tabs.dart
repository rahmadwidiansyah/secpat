import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// Two top-level destinations with an animated underline. Replaces the old
/// bottom navigation.
class ShellTopTabs extends StatelessWidget {
  const ShellTopTabs({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  static const labels = ['Peta', 'Tugas'];

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 2, 12, 6),
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: glass.input,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: glass.border),
      ),
      child: Row(
        children: [
          for (var index = 0; index < labels.length; index++)
            Expanded(
              child: Semantics(
                selected: index == selectedIndex,
                button: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(9),
                  onTap: () => onSelected(index),
                  child: AnimatedContainer(
                    duration: reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 220),
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    decoration: BoxDecoration(
                      color: index == selectedIndex
                          ? glass.accentSoft
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color: index == selectedIndex
                            ? glass.accentBorder
                            : Colors.transparent,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      labels[index],
                      style: TextStyle(
                        color: index == selectedIndex
                            ? glass.accentText
                            : glass.textSecondary,
                        fontSize: 12,
                        fontWeight: index == selectedIndex
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
