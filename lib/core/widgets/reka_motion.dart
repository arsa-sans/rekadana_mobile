import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../constants/app_theme.dart';
import '../utils/currency_formatter.dart';

/// Native platform page route honoring Material 3 / Android predictive back transitions.
class SmoothPageRoute<T> extends MaterialPageRoute<T> {
  SmoothPageRoute({required super.builder});
}

/// Preserves call-site compatibility while letting native Material ripple handle press feedback.
class PressScaleFeedback extends StatelessWidget {
  final Widget child;
  final bool enabled;
  final double pressedScale;

  const PressScaleFeedback({
    super.key,
    required this.child,
    this.enabled = true,
    this.pressedScale = 1.0,
  });

  @override
  Widget build(BuildContext context) => child;
}

/// Accessible touch wrapper with native Android ink ripple and subtle haptic click.
class TactilePressable extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;
  final bool enableHaptic;
  final BorderRadius? borderRadius;

  const TactilePressable({
    super.key,
    required this.child,
    this.onTap,
    this.pressedScale = 1.0,
    this.enableHaptic = true,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    if (onTap == null) return child;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: borderRadius ?? BorderRadius.circular(12),
        onTap: () {
          if (enableHaptic) {
            HapticFeedback.selectionClick();
          }
          onTap?.call();
        },
        child: child,
      ),
    );
  }
}

/// Clean wrapper without delayed stagger queues that block Android tab switching.
class StaggeredEntrance extends StatelessWidget {
  final Widget child;
  final int index;
  final Duration duration;
  final double slideOffset;

  const StaggeredEntrance({
    super.key,
    required this.child,
    this.index = 0,
    this.duration = const Duration(milliseconds: 180),
    this.slideOffset = 0,
  });

  @override
  Widget build(BuildContext context) => child;
}

/// Formatted Rupiah currency text with tabular figures.
class AnimatedCurrencyText extends StatelessWidget {
  final double value;
  final TextStyle? style;
  final String prefix;
  final String suffix;
  final int? maxLines;
  final TextOverflow? overflow;
  final Duration duration;

  const AnimatedCurrencyText({
    super.key,
    required this.value,
    this.style,
    this.prefix = '',
    this.suffix = '',
    this.maxLines,
    this.overflow,
    this.duration = const Duration(milliseconds: 280),
  });

  @override
  Widget build(BuildContext context) {
    final effectiveStyle = style ?? AppTheme.moneyStyle;
    if (MediaQuery.disableAnimationsOf(context)) {
      return Text(
        '$prefix${CurrencyFormatter.format(value)}$suffix',
        style: effectiveStyle,
        maxLines: maxLines,
        overflow: overflow,
      );
    }

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: value, end: value),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, animatedValue, _) {
        return Text(
          '$prefix${CurrencyFormatter.format(animatedValue.roundToDouble())}$suffix',
          style: effectiveStyle,
          maxLines: maxLines,
          overflow: overflow,
        );
      },
    );
  }
}

/// Formatted integer counter text.
class AnimatedCountText extends StatelessWidget {
  final int count;
  final TextStyle? style;
  final String prefix;
  final String suffix;
  final Duration duration;

  const AnimatedCountText({
    super.key,
    required this.count,
    this.style,
    this.prefix = '',
    this.suffix = '',
    this.duration = const Duration(milliseconds: 240),
  });

  @override
  Widget build(BuildContext context) {
    return Text('$prefix$count$suffix', style: style);
  }
}
