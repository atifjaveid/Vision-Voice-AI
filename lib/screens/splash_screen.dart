import 'dart:math';
import 'package:flutter/material.dart';

class SplashScreen extends StatefulWidget {
  final Widget nextScreen;
  const SplashScreen({super.key, required this.nextScreen});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _logoController;
  late AnimationController _textController;
  late AnimationController _waveController;

  late Animation<double> _logoScale;
  late Animation<double> _logoOpacity;
  late Animation<double> _textOpacity;
  late Animation<Offset> _textSlide;
  late Animation<double> _wave;

  @override
  void initState() {
    super.initState();

    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _textController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat();

    _logoScale = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.elasticOut),
    );
    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
          parent: _logoController,
          curve: const Interval(0.0, 0.5, curve: Curves.easeIn)),
    );
    _textOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _textController, curve: Curves.easeIn),
    );
    _textSlide =
        Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero).animate(
      CurvedAnimation(parent: _textController, curve: Curves.easeOut),
    );
    _wave = Tween<double>(begin: 0.0, end: 2 * pi).animate(_waveController);

    _logoController.forward().then((_) {
      _textController.forward();
    });

    Future.delayed(const Duration(milliseconds: 2800), () {
      if (mounted) {
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            pageBuilder: (_, __, ___) => widget.nextScreen,
            transitionsBuilder: (_, anim, __, child) =>
                FadeTransition(opacity: anim, child: child),
            transitionDuration: const Duration(milliseconds: 500),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _logoController.dispose();
    _textController.dispose();
    _waveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A1A),
      body: Stack(
        children: [
          // Animated gradient background
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF0A0A1A),
                  Color(0xFF0F0F2E),
                  Color(0xFF12123A),
                ],
              ),
            ),
          ),
          // Grid overlay
          CustomPaint(
            size: Size.infinite,
            painter: _GridPainter(),
          ),
          // Main content
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Logo
                AnimatedBuilder(
                  animation: _logoController,
                  builder: (context, _) => Opacity(
                    opacity: _logoOpacity.value,
                    child: Transform.scale(
                      scale: _logoScale.value,
                      child: _buildLogo(),
                    ),
                  ),
                ),
                const SizedBox(height: 40),
                // App name
                SlideTransition(
                  position: _textSlide,
                  child: FadeTransition(
                    opacity: _textOpacity,
                    child: Column(
                      children: [
                        ShaderMask(
                          shaderCallback: (bounds) =>
                              const LinearGradient(
                            colors: [
                              Color(0xFF6C63FF),
                              Color(0xFFF093FB),
                            ],
                          ).createShader(bounds),
                          child: const Text(
                            'Vision Voice',
                            style: TextStyle(
                              fontSize: 36,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ),
                        const Text(
                          'AI',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w300,
                            color: Color(0xFFB0A8FF),
                            letterSpacing: 8,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'See. Speak. Create.',
                          style: TextStyle(
                            fontSize: 13,
                            color: Color(0xFF7070A0),
                            letterSpacing: 3,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Bottom loader
          Positioned(
            bottom: 60,
            left: 0,
            right: 0,
            child: FadeTransition(
              opacity: _textOpacity,
              child: Center(
                child: SizedBox(
                  width: 100,
                  child: LinearProgressIndicator(
                    backgroundColor: const Color(0xFF2A2A4A),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      const Color(0xFF6C63FF).withOpacity(0.8),
                    ),
                    minHeight: 2,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogo() {
    return AnimatedBuilder(
      animation: _wave,
      builder: (context, _) {
        return SizedBox(
          width: 140,
          height: 140,
          child: CustomPaint(
            painter: _LogoPainter(waveProgress: _wave.value),
          ),
        );
      },
    );
  }
}

class _LogoPainter extends CustomPainter {
  final double waveProgress;
  _LogoPainter({required this.waveProgress});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.width / 2;

    // Outer glow rings
    for (int i = 3; i >= 1; i--) {
      final glowPaint = Paint()
        ..color = const Color(0xFF6C63FF).withOpacity(0.06 * i)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(cx, cy), r + i * 8, glowPaint);
    }

    // Background circle
    final bgPaint = Paint()
      ..shader = const RadialGradient(
        colors: [Color(0xFF1A1A3E), Color(0xFF0D0D28)],
      ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: r));
    canvas.drawCircle(Offset(cx, cy), r, bgPaint);

    // Border ring
    final borderPaint = Paint()
      ..color = const Color(0xFF6C63FF).withOpacity(0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(Offset(cx, cy), r - 1, borderPaint);

    // --- Eye shape ---
    final ew = size.width * 0.72;
    final eh = size.height * 0.3;
    final ecy = cy - size.height * 0.08;

    // Eye white
    final eyePaint = Paint()
      ..color = const Color(0xFFD0D0F0)
      ..style = PaintingStyle.fill;
    final eyeRect =
        Rect.fromCenter(center: Offset(cx, ecy), width: ew, height: eh);
    canvas.drawOval(eyeRect, eyePaint);

    // Iris
    final irisPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF8C83FF),
          const Color(0xFF6C63FF),
          const Color(0xFF4C43DF),
        ],
      ).createShader(Rect.fromCircle(
          center: Offset(cx, ecy), radius: eh * 0.45));
    final ir = eh * 0.45;
    canvas.drawCircle(Offset(cx, ecy), ir, irisPaint);

    // Pupil
    final pupilPaint = Paint()..color = const Color(0xFF050514);
    final pr = ir * 0.48;
    canvas.drawCircle(Offset(cx, ecy), pr, pupilPaint);

    // Highlight
    final hlPaint = Paint()..color = Colors.white.withOpacity(0.85);
    canvas.drawCircle(Offset(cx - pr * 0.3, ecy - pr * 0.55), pr * 0.3, hlPaint);

    // --- Sound waves ---
    final wcy = ecy + eh / 2 + size.height * 0.09;
    final wavePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.5;

    for (int i = 0; i < 3; i++) {
      final t = ((waveProgress / (2 * pi)) + i * 0.15) % 1.0;
      final pulse = 0.6 + 0.4 * sin(t * 2 * pi);
      final alpha = (0.3 + 0.7 * pulse);
      wavePaint.color =
          const Color(0xFFF093FB).withOpacity(alpha * (1 - i * 0.25));
      final rs = size.width * (0.12 + i * 0.07);

      // Left arc
      final leftRect = Rect.fromCenter(
          center: Offset(cx, wcy), width: rs * 2, height: rs * 2);
      canvas.drawArc(leftRect, pi * 0.85, pi * 0.3, false, wavePaint);

      // Right arc
      final rightRect = Rect.fromCenter(
          center: Offset(cx, wcy), width: rs * 2, height: rs * 2);
      canvas.drawArc(rightRect, -pi * 0.15, pi * 0.3, false, wavePaint);
    }
  }

  @override
  bool shouldRepaint(_LogoPainter old) => old.waveProgress != waveProgress;
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.03)
      ..strokeWidth = 0.5;
    final step = size.width / 8;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    final vstep = size.height / 14;
    for (double y = 0; y < size.height; y += vstep) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) => false;
}
