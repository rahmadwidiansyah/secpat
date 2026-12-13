import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Frosted surface used across the app, matching the HTML `.card`:
/// radius 15, 14px padding, hairline border, specular top edge and soft shadow.
///
/// [blurSigma] defaults to 0 (a cheap translucent surface). Blur is opt-in and
/// reserved for fixed layers such as navigation, the top bar, and sheets.
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double radius;
  final double blurSigma;
  final bool elevated;
  final VoidCallback? onTap;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.margin,
    this.radius = 15,
    this.blurSigma = 0,
    this.elevated = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final glass = GlassColors.of(context);
    final content = Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: elevated ? glass.elevated : glass.card,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: glass.border),
        boxShadow: [
          BoxShadow(
            color: glass.shadow,
            blurRadius: elevated ? 44 : 30,
            offset: Offset(0, elevated ? 18 : 8),
          ),
        ],
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: const Alignment(0, 0.18),
          colors: [glass.specular, glass.specular.withValues(alpha: 0)],
        ),
      ),
      child: child,
    );

    Widget result = blurSigma > 0
        ? ClipRRect(
            borderRadius: BorderRadius.circular(radius),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
              child: content,
            ),
          )
        : content;

    if (onTap != null) {
      result = _Pressable(onTap: onTap!, radius: radius, child: result);
    }

    // Isolates glass repaints from the scrolling content below.
    return RepaintBoundary(child: result);
  }
}

class _Pressable extends StatefulWidget {
  final VoidCallback onTap;
  final double radius;
  final Widget child;

  const _Pressable({
    required this.onTap,
    required this.radius,
    required this.child,
  });

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return GestureDetector(
      onTap: widget.onTap,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.985 : 1,
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
