import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/vee_logo.dart';

class SplashScreen extends StatefulWidget {
  final VoidCallback onFinished;

  const SplashScreen({super.key, required this.onFinished});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _introCtrl;
  late final AnimationController _ambientCtrl;
  late final AnimationController _progressCtrl;

  // Intro choreography
  late final Animation<double> _logoFade;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoTilt;
  late final Animation<double> _shimmerSlide;
  late final Animation<double> _wordmarkFade;
  late final Animation<Offset> _wordmarkSlide;
  late final Animation<double> _dividerWidth;
  late final Animation<double> _taglineFade;
  late final Animation<Offset> _taglineSlide;
  late final Animation<double> _footerFade;

  Timer? _timer;
  bool _finished = false;

  @override
  void initState() {
    super.initState();

    // Main staggered entrance (1.85s)
    _introCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1850),
    );

    // Continuous subtle floating/ripple/sparkle loop
    _ambientCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    )..repeat();

    // Smooth determinate progress bar matching the splash timer
    _progressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2350),
    );

    _logoFade = CurvedAnimation(
      parent: _introCtrl,
      curve: const Interval(0.0, 0.30, curve: Curves.easeOut),
    );
    _logoScale = Tween<double>(begin: 0.62, end: 1.0).animate(
      CurvedAnimation(
        parent: _introCtrl,
        curve: const Interval(0.0, 0.48, curve: Curves.easeOutBack),
      ),
    );
    _logoTilt = Tween<double>(begin: -0.10, end: 0.0).animate(
      CurvedAnimation(
        parent: _introCtrl,
        curve: const Interval(0.0, 0.45, curve: Curves.easeOutCubic),
      ),
    );
    _shimmerSlide = Tween<double>(begin: -1.4, end: 2.2).animate(
      CurvedAnimation(
        parent: _introCtrl,
        curve: const Interval(0.38, 0.92, curve: Curves.easeInOutCubic),
      ),
    );

    _wordmarkFade = CurvedAnimation(
      parent: _introCtrl,
      curve: const Interval(0.28, 0.62, curve: Curves.easeOut),
    );
    _wordmarkSlide = Tween<Offset>(
      begin: const Offset(0, 0.35),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _introCtrl,
        curve: const Interval(0.28, 0.66, curve: Curves.easeOutCubic),
      ),
    );

    _dividerWidth = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introCtrl,
        curve: const Interval(0.46, 0.78, curve: Curves.easeOutCubic),
      ),
    );

    _taglineFade = CurvedAnimation(
      parent: _introCtrl,
      curve: const Interval(0.48, 0.84, curve: Curves.easeOut),
    );
    _taglineSlide = Tween<Offset>(
      begin: const Offset(0, 0.30),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _introCtrl,
        curve: const Interval(0.48, 0.86, curve: Curves.easeOutCubic),
      ),
    );

    _footerFade = CurvedAnimation(
      parent: _introCtrl,
      curve: const Interval(0.60, 0.96, curve: Curves.easeOut),
    );

    _introCtrl.forward();
    _progressCtrl.forward();

    _timer = Timer(const Duration(milliseconds: 2400), _complete);
  }

  void _complete() {
    if (_finished || !mounted) return;
    _finished = true;
    widget.onFinished();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _introCtrl.dispose();
    _ambientCtrl.dispose();
    _progressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.darkBg,
      body: GestureDetector(
        onTap: _complete,
        behavior: HitTestBehavior.opaque,
        child: AnimatedBuilder(
          animation: Listenable.merge([_introCtrl, _ambientCtrl]),
          builder: (context, _) {
            final t = _ambientCtrl.value * 2 * math.pi;
            final breathe = 1.0 + math.sin(t) * 0.025;
            final driftX = math.sin(t) * 18;
            final driftY = math.cos(t * 0.8) * 14;
            final bobSlow = math.sin(t) * 8;
            final bobFast = math.cos(t * 1.4) * 6;
            final twinkleA = (0.5 + 0.5 * math.sin(t * 1.6)).clamp(0.0, 1.0);
            final twinkleB = (0.5 + 0.5 * math.cos(t * 1.3)).clamp(0.0, 1.0);

            return Stack(
              children: [
                // 1. Subtle deep plum gradient base
                const Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFF472459),
                          AppColors.darkBg,
                          Color(0xFF281233),
                        ],
                      ),
                    ),
                  ),
                ),

                // 2. Drifting ambient radial glow orbs
                Positioned(
                  top: -90 + driftY,
                  right: -70 + driftX,
                  child: Container(
                    width: 300,
                    height: 300,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AppColors.goldLight.withValues(alpha: 0.24 + twinkleA * 0.08),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: -110 - driftY,
                  left: -80 - driftX,
                  child: Container(
                    width: 320,
                    height: 320,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          AppColors.cream.withValues(alpha: 0.09 + twinkleB * 0.04),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),

                // 3. Floating twinkling salon icons & subtle sparkle dust
                Positioned(
                  top: 112 + bobSlow,
                  left: 34,
                  child: Transform.rotate(
                    angle: -0.25 + math.sin(t) * 0.14,
                    child: Icon(
                      Icons.content_cut_rounded,
                      size: 30,
                      color: AppColors.cream.withValues(alpha: 0.06 + twinkleA * 0.05),
                    ),
                  ),
                ),
                Positioned(
                  top: 185 - bobFast,
                  right: 44,
                  child: Transform.scale(
                    scale: 0.85 + twinkleB * 0.3,
                    child: Icon(
                      Icons.auto_awesome_rounded,
                      size: 20,
                      color: AppColors.goldLight.withValues(alpha: 0.14 + twinkleB * 0.22),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 185 + bobFast,
                  left: 48,
                  child: Transform.scale(
                    scale: 0.8 + twinkleA * 0.35,
                    child: Icon(
                      Icons.auto_awesome_rounded,
                      size: 16,
                      color: AppColors.cream.withValues(alpha: 0.10 + twinkleA * 0.18),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 150 - bobSlow,
                  right: 34,
                  child: Transform.rotate(
                    angle: 0.2 + math.cos(t) * 0.12,
                    child: Icon(
                      Icons.auto_awesome_rounded,
                      size: 32,
                      color: AppColors.goldLight.withValues(alpha: 0.10 + twinkleA * 0.10),
                    ),
                  ),
                ),

                // Tiny floating ambient particles
                ..._buildParticles(t),

                // 4. Center Emblem (with halo ripples + diagonal shimmer) & Staggered Copy
                SafeArea(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Spacer(flex: 3),

                          // Ripple halo + animated brand badge
                          SizedBox(
                            width: 210,
                            height: 210,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                _RippleRing(
                                  progress: _ambientCtrl.value,
                                  color: AppColors.goldLight,
                                ),
                                _RippleRing(
                                  progress: (_ambientCtrl.value + 0.5) % 1.0,
                                  color: AppColors.cream,
                                ),
                                // Soft glow core
                                Container(
                                  width: 148 * breathe,
                                  height: 148 * breathe,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(40),
                                    gradient: RadialGradient(
                                      colors: [
                                        AppColors.goldLight.withValues(alpha: 0.22),
                                        Colors.transparent,
                                      ],
                                    ),
                                  ),
                                ),
                                // Elastic scale + tilt + subtle breathing icon badge
                                Opacity(
                                  opacity: _logoFade.value,
                                  child: Transform.rotate(
                                    angle: _logoTilt.value,
                                    child: Transform.scale(
                                      scale: _logoScale.value * breathe,
                                      child: Container(
                                        width: 126,
                                        height: 126,
                                        decoration: BoxDecoration(
                                          color: AppColors.darkBg,
                                          borderRadius: BorderRadius.circular(34),
                                          border: Border.all(
                                            color: AppColors.goldLight.withValues(alpha: 0.65),
                                            width: 2,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withValues(alpha: 0.38),
                                              blurRadius: 38,
                                              spreadRadius: 2,
                                              offset: const Offset(0, 14),
                                            ),
                                            BoxShadow(
                                              color: AppColors.goldLight.withValues(alpha: 0.16),
                                              blurRadius: 24,
                                              spreadRadius: 1,
                                            ),
                                          ],
                                        ),
                                        clipBehavior: Clip.antiAlias,
                                        child: Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            Image.asset(
                                              'assets/brand/findmystyle_icon.png',
                                              fit: BoxFit.cover,
                                              filterQuality: FilterQuality.high,
                                              semanticLabel: 'FindMyStyle App Icon',
                                            ),
                                            // Smooth diagonal silk shimmer glint
                                            Positioned.fill(
                                              child: IgnorePointer(
                                                child: FractionalTranslation(
                                                  translation: Offset(_shimmerSlide.value, 0),
                                                  child: Transform.rotate(
                                                    angle: 0.45,
                                                    child: Container(
                                                      width: 56,
                                                      decoration: BoxDecoration(
                                                        gradient: LinearGradient(
                                                          colors: [
                                                            Colors.white.withValues(alpha: 0.0),
                                                            AppColors.cream.withValues(alpha: 0.36),
                                                            Colors.white.withValues(alpha: 0.0),
                                                          ],
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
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
                          const SizedBox(height: 16),

                          // Wordmark reveal
                          SlideTransition(
                            position: _wordmarkSlide,
                            child: FadeTransition(
                              opacity: _wordmarkFade,
                              child: const FindMyStyleWordmark(height: 44, light: true),
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Expanding hairline terracotta accent divider
                          Container(
                            width: 68 * _dividerWidth.value,
                            height: 2,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(99),
                              gradient: LinearGradient(
                                colors: [
                                  Colors.transparent,
                                  AppColors.goldLight.withValues(alpha: 0.9),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Staggered tagline reveal
                          SlideTransition(
                            position: _taglineSlide,
                            child: FadeTransition(
                              opacity: _taglineFade,
                              child: Column(
                                children: [
                                  const Text(
                                    'Salon Partner App',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: AppColors.goldLight,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.6,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Walk-ins · Bookings · Clients',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: AppColors.cream.withValues(alpha: 0.72),
                                      fontSize: 12,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          const Spacer(flex: 3),

                          // Smooth determinate progress bar + pulsing tap hint
                          FadeTransition(
                            opacity: _footerFade,
                            child: Column(
                              children: [
                                SizedBox(
                                  width: 136,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(99),
                                    child: Container(
                                      height: 3.5,
                                      color: AppColors.cream.withValues(alpha: 0.14),
                                      alignment: Alignment.centerLeft,
                                      child: FractionallySizedBox(
                                        widthFactor: _progressCtrl.value.clamp(0.0, 1.0),
                                        child: Container(
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(99),
                                            gradient: const LinearGradient(
                                              colors: [
                                                AppColors.gold,
                                                AppColors.goldLight,
                                                AppColors.cream,
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Opacity(
                                  opacity: 0.45 + twinkleA * 0.35,
                                  child: const Text(
                                    'Built for every salon  •  Tap to continue',
                                    style: TextStyle(
                                      color: AppColors.cream,
                                      fontSize: 11,
                                      letterSpacing: 0.2,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 28),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  List<Widget> _buildParticles(double t) {
    final specs = [
      (0.18, 0.28, 4.0, 0.0),
      (0.82, 0.32, 3.2, 1.2),
      (0.12, 0.62, 3.5, 2.4),
      (0.86, 0.66, 4.2, 3.6),
      (0.32, 0.19, 2.8, 0.9),
      (0.72, 0.78, 3.0, 4.1),
    ];
    return specs.map((sp) {
      final (fx, fy, sz, phase) = sp;
      final glow = (0.5 + 0.5 * math.sin(t * 1.5 + phase)).clamp(0.0, 1.0);
      final dy = math.sin(t + phase) * 8;
      return Positioned(
        left: MediaQuery.sizeOf(context).width * fx,
        top: MediaQuery.sizeOf(context).height * fy + dy,
        child: Container(
          width: sz,
          height: sz,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: (phase.floor().isEven ? AppColors.goldLight : AppColors.cream)
                .withValues(alpha: 0.15 + glow * 0.35),
          ),
        ),
      );
    }).toList();
  }
}

class _RippleRing extends StatelessWidget {
  final double progress;
  final Color color;

  const _RippleRing({required this.progress, required this.color});

  @override
  Widget build(BuildContext context) {
    final size = 118.0 + progress * 92.0;
    final opacity = ((1.0 - progress) * 0.38).clamp(0.0, 0.38);
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: color.withValues(alpha: opacity),
            width: 1.4,
          ),
        ),
      ),
    );
  }
}
