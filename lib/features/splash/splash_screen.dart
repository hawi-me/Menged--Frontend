import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme.dart';
import '../../core/api/api_client.dart';
import '../../core/settings/settings.dart';

/// Animated brand intro. While it plays it wakes the API (GET /health) and
/// registers the device (POST /v1/devices) so the first trip starts fast.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key, required this.next});
  final Widget next;
  @override
  ConsumerState<SplashScreen> createState() => _SplashState();
}

class _SplashState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..forward();
  late final AnimationController loop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat();
  String status = 'Getting things ready…';

  @override
  void initState() {
    super.initState();
    unawaited(_boot());
  }

  Future<void> _boot() async {
    final api = ref.read(apiProvider);
    final warm = () async {
      if (await api.health()) {
        if (mounted) setState(() => status = 'Connected');
        await api.ensureAuth(language: ref.read(settingsProvider).language);
      }
    }();
    unawaited(warm.catchError((Object _) {}));
    // Show the brand for a beat; never block on a cold server for long.
    await Future.wait([
      Future<void>.delayed(const Duration(milliseconds: 2200)),
      warm
          .timeout(const Duration(seconds: 4), onTimeout: () {})
          .catchError((Object _) {}),
    ]);
    if (!mounted) return;
    unawaited(
      Navigator.of(context).pushReplacement(
        PageRouteBuilder<void>(
          transitionDuration: const Duration(milliseconds: 600),
          pageBuilder: (_, _, _) => widget.next,
          transitionsBuilder: (_, a, _, child) => FadeTransition(
            opacity: CurvedAnimation(parent: a, curve: Curves.easeOut),
            child: ScaleTransition(
              scale: Tween(
                begin: 1.04,
                end: 1.0,
              ).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
              child: child,
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    intro.dispose();
    loop.dispose();
    super.dispose();
  }

  Animation<double> _seg(double a, double b) => CurvedAnimation(
    parent: intro,
    curve: Interval(a, b, curve: Curves.easeOutCubic),
  );

  @override
  Widget build(BuildContext c) {
    final logo = _seg(0, .55), word = _seg(.3, .8), tag = _seg(.5, 1);
    return Scaffold(
      backgroundColor: greenDeep,
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -.35),
            radius: 1.25,
            colors: [Color(0xFF14936C), green, greenDeep, Color(0xFF041F17)],
            stops: [0, .35, .75, 1],
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: ExcludeSemantics(
                child: AnimatedBuilder(
                  animation: loop,
                  builder: (_, _) =>
                      CustomPaint(painter: _RoutePainter(loop.value)),
                ),
              ),
            ),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ScaleTransition(
                    scale: Tween(begin: .6, end: 1.0).animate(logo),
                    child: FadeTransition(
                      opacity: logo,
                      child: AnimatedBuilder(
                        animation: loop,
                        builder: (_, child) => CustomPaint(
                          painter: _RipplePainter(loop.value),
                          child: child,
                        ),
                        child: Container(
                          width: 104,
                          height: 104,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(32),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: .25),
                                blurRadius: 40,
                                offset: const Offset(0, 18),
                              ),
                            ],
                          ),
                          child: ShaderMask(
                            shaderCallback: (r) =>
                                brandGradient.createShader(r),
                            child: const Icon(
                              Icons.route_rounded,
                              size: 58,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 34),
                  FadeTransition(
                    opacity: word,
                    child: SlideTransition(
                      position: Tween(
                        begin: const Offset(0, .4),
                        end: Offset.zero,
                      ).animate(word),
                      child: const Text(
                        'menged',
                        textScaler: TextScaler.noScaling,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 48,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -2,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  FadeTransition(
                    opacity: tag,
                    child: Text(
                      'Your journey, with confidence.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: .78),
                        fontSize: 16,
                        letterSpacing: .2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 56,
              child: FadeTransition(
                opacity: tag,
                child: Column(
                  children: [
                    SizedBox(
                      width: 120,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          minHeight: 4,
                          backgroundColor: Colors.white.withValues(alpha: .15),
                          color: mint,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        status,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: .6),
                          fontSize: 12,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RipplePainter extends CustomPainter {
  _RipplePainter(this.t);
  final double t;
  @override
  void paint(Canvas canvas, Size s) {
    final center = s.center(Offset.zero);
    for (var i = 0; i < 3; i++) {
      final p = (t + i / 3) % 1;
      canvas.drawCircle(
        center,
        52 + p * 90,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = mint.withValues(alpha: (1 - p) * .45),
      );
    }
  }

  @override
  bool shouldRepaint(_RipplePainter o) => o.t != t;
}

/// Faint dashed route drifting across the background.
class _RoutePainter extends CustomPainter {
  _RoutePainter(this.t);
  final double t;
  @override
  void paint(Canvas canvas, Size s) {
    final path = Path()
      ..moveTo(-20, s.height * .82)
      ..cubicTo(
        s.width * .3,
        s.height * .55,
        s.width * .55,
        s.height * 1.0,
        s.width + 20,
        s.height * .62,
      );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: .10);
    for (final m in path.computeMetrics()) {
      const dash = 14.0, gap = 12.0;
      var d = -(t * (dash + gap) * 2);
      while (d < m.length) {
        final a = math.max(0.0, d);
        final b = math.min(m.length, d + dash);
        if (b > a) canvas.drawPath(m.extractPath(a, b), paint);
        d += dash + gap;
      }
      final dot = m.getTangentForOffset(m.length * t)?.position;
      if (dot != null) {
        canvas.drawCircle(dot, 6, Paint()..color = mint.withValues(alpha: .7));
        canvas.drawCircle(
          dot,
          14,
          Paint()..color = mint.withValues(alpha: .15),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_RoutePainter o) => o.t != t;
}
