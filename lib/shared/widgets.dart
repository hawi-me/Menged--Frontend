import 'package:flutter/material.dart';
import '../app/theme.dart';

bool isDark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;
Color soft(BuildContext c) => isDark(c) ? const Color(0xFF1C3328) : sage;
Color secondary(BuildContext c) => isDark(c) ? const Color(0xFFB2C0B7) : muted;
void toast(BuildContext c, String message) {
  ScaffoldMessenger.of(c).hideCurrentSnackBar();
  ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(message)));
}

List<BoxShadow> softShadow(BuildContext c) => isDark(c)
    ? const []
    : [
        BoxShadow(
          color: const Color(0xFF0E3B2C).withValues(alpha: .06),
          blurRadius: 30,
          offset: const Offset(0, 12),
        ),
        BoxShadow(
          color: const Color(0xFF0E3B2C).withValues(alpha: .04),
          blurRadius: 4,
          offset: const Offset(0, 1),
        ),
      ];

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(26),
    this.color,
    this.gradient,
  });
  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  final Gradient? gradient;
  @override
  Widget build(BuildContext c) => DecoratedBox(
    decoration: BoxDecoration(
      color: gradient == null ? color ?? Theme.of(c).colorScheme.surface : null,
      gradient: gradient,
      borderRadius: BorderRadius.circular(26),
      border: isDark(c) && gradient == null
          ? Border.all(color: Theme.of(c).dividerColor)
          : null,
      boxShadow: color == null ? softShadow(c) : null,
    ),
    child: Material(
      type: MaterialType.transparency,
      child: Padding(padding: padding, child: child),
    ),
  );
}

/// Fades and lifts its child in once, staggered by [delay].
class Reveal extends StatefulWidget {
  const Reveal({super.key, required this.child, this.delay = 0});
  final Widget child;
  final int delay;
  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  late final AnimationController a = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );
  @override
  void initState() {
    super.initState();
    Future<void>.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) a.forward();
    });
  }

  @override
  void dispose() {
    a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) {
    if (MediaQuery.of(c).disableAnimations) return widget.child;
    final curve = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: curve,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, .06),
          end: Offset.zero,
        ).animate(curve),
        child: widget.child,
      ),
    );
  }
}

/// Rounded gradient icon badge.
class IconBadge extends StatelessWidget {
  const IconBadge(this.icon, {super.key, this.size = 48, this.filled = false});
  final IconData icon;
  final double size;
  final bool filled;
  @override
  Widget build(BuildContext c) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      gradient: filled ? brandGradient : null,
      color: filled ? null : soft(c),
      borderRadius: BorderRadius.circular(size * .32),
    ),
    child: Icon(
      icon,
      size: size * .48,
      color: filled ? Colors.white : Theme.of(c).colorScheme.primary,
    ),
  );
}

class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {super.key, this.color});
  final String text;
  final Color? color;
  @override
  Widget build(BuildContext c) => Text(
    text.toUpperCase(),
    style: TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      letterSpacing: 1.8,
      color: color ?? secondary(c),
    ),
  );
}

class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this.icon = Icons.circle, this.color});
  final String text;
  final IconData icon;
  final Color? color;
  @override
  Widget build(BuildContext c) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
    decoration: BoxDecoration(
      color: color ?? soft(c),
      borderRadius: BorderRadius.circular(30),
      border: Border.all(
        color: Theme.of(c).colorScheme.primary.withValues(alpha: .12),
      ),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: icon == Icons.circle ? 7 : 15,
          color: Theme.of(c).colorScheme.primary,
        ),
        const SizedBox(width: 7),
        Flexible(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Theme.of(c).colorScheme.primary,
            ),
          ),
        ),
      ],
    ),
  );
}

class PageHeading extends StatelessWidget {
  const PageHeading(this.title, this.subtitle, {super.key, this.trailing});
  final String title, subtitle;
  final Widget? trailing;
  @override
  Widget build(BuildContext c) => Padding(
    padding: const EdgeInsets.only(bottom: 28),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 20,
      runSpacing: 16,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(c).textTheme.headlineLarge),
            const SizedBox(height: 8),
            Text(subtitle, style: TextStyle(color: secondary(c), fontSize: 16)),
          ],
        ),
        ?trailing,
      ],
    ),
  );
}

class ActionTile extends StatelessWidget {
  const ActionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
  });
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  final Widget? trailing;
  @override
  Widget build(BuildContext c) => DecoratedBox(
    decoration: BoxDecoration(
      color: Theme.of(c).colorScheme.surface,
      borderRadius: BorderRadius.circular(20),
      border: isDark(c) ? Border.all(color: Theme.of(c).dividerColor) : null,
      boxShadow: softShadow(c),
    ),
    child: Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              IconBadge(icon, size: 50),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(c).textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(color: secondary(c), fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              trailing ??
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: soft(c),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      size: 18,
                      color: Theme.of(c).colorScheme.primary,
                    ),
                  ),
            ],
          ),
        ),
      ),
    ),
  );
}

class Brand extends StatelessWidget {
  const Brand({super.key, this.compact = false});
  final bool compact;
  @override
  Widget build(BuildContext c) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          gradient: brandGradient,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: green.withValues(alpha: .35),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: const Icon(Icons.route_rounded, color: Colors.white, size: 26),
      ),
      if (!compact) ...[
        const SizedBox(width: 11),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'menged',
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontSize: 27,
                fontWeight: FontWeight.w700,
                letterSpacing: -1.3,
                color: isDark(c) ? Colors.white : green,
              ),
            ),
          ),
        ),
      ],
    ],
  );
}

class JourneyArt extends StatelessWidget {
  const JourneyArt({super.key, this.size = 200});
  final double size;
  @override
  Widget build(BuildContext c) => ExcludeSemantics(
    child: SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _JourneyPainter()),
    ),
  );
}

class _JourneyPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = const Color(0xFFBFE3CF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var i = 0; i < 3; i++) {
      canvas.drawCircle(
        Offset(s.width * .5, s.height * .5),
        s.width * (.25 + i * .12),
        p,
      );
    }
    final path = Path()
      ..moveTo(s.width * .26, s.height * .68)
      ..cubicTo(
        s.width * .22,
        s.height * .31,
        s.width * .83,
        s.height * .78,
        s.width * .68,
        s.height * .25,
      );
    canvas.drawPath(
      path,
      Paint()
        ..color = green
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      Offset(s.width * .26, s.height * .68),
      8,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      Offset(s.width * .26, s.height * .68),
      5,
      Paint()..color = green,
    );
    final end = Offset(s.width * .68, s.height * .25);
    canvas.drawCircle(end, 17, Paint()..color = green);
    final tick = Path()
      ..moveTo(end.dx - 6, end.dy)
      ..lineTo(end.dx - 1, end.dy + 5)
      ..lineTo(end.dx + 7, end.dy - 5);
    canvas.drawPath(
      tick,
      Paint()
        ..color = Colors.white
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
