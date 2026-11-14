import 'package:flutter/material.dart';
import '../app/theme.dart';

bool isDark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;
Color soft(BuildContext c) => isDark(c) ? const Color(0xFF24382B) : sage;
Color secondary(BuildContext c) => isDark(c) ? const Color(0xFFB2C0B7) : muted;
void toast(BuildContext c, String message) {
  ScaffoldMessenger.of(c).hideCurrentSnackBar();
  ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(message)));
}

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(26),
    this.color,
  });
  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  @override
  Widget build(BuildContext c) => Material(
    color: color ?? Theme.of(c).colorScheme.surface,
    shape: RoundedRectangleBorder(
      side: BorderSide(color: Theme.of(c).dividerColor),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Padding(padding: padding, child: child),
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
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: BoxDecoration(
      color: color ?? soft(c),
      borderRadius: BorderRadius.circular(30),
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
  Widget build(BuildContext c) => Material(
    color: Theme.of(c).colorScheme.surface,
    borderRadius: BorderRadius.circular(14),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          border: Border.all(color: Theme.of(c).dividerColor),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: soft(c),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                size: 23,
                color: Theme.of(c).colorScheme.primary,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(c).textTheme.titleMedium),
                  Text(
                    subtitle,
                    style: TextStyle(color: secondary(c), fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            trailing ?? const Icon(Icons.arrow_forward_rounded, size: 20),
          ],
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
          color: green,
          borderRadius: BorderRadius.circular(13),
        ),
        child: const Icon(Icons.route_rounded, color: Colors.white, size: 27),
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
      ..color = const Color(0xFFDCE8D4)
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
