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
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: glass.border)),
      ),
      child: Row(
        children: [
          for (var index = 0; index < labels.length; index++)
            Expanded(
              child: Semantics(
                selected: index == selectedIndex,
                button: true,
                child: InkWell(
                  onTap: () => onSelected(index),
                  child: AnimatedContainer(
                    duration: reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 220),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          width: 2.5,
                          color: index == selectedIndex
                              ? glass.accent
                              : Colors.transparent,
                        ),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      labels[index],
                      style: TextStyle(
                        color: index == selectedIndex
                            ? glass.accentText
                            : glass.textSecondary,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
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
