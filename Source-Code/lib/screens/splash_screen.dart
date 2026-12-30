import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../widgets/assetra_logo.dart';

/// Branded launch splash screen with the Assetra mark, app name, and smooth loading animation.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.onFinished,
    this.duration = const Duration(milliseconds: 1800),
  });

  final VoidCallback onFinished;
  final Duration duration;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _logoFade;
  late final Animation<double> _logoScale;
  late final Animation<double> _textFade;
  late final Animation<Offset> _textSlide;
  late final Animation<double> _dividerWidth;
  late final Animation<double> _loadProgress;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    final safeDuration = widget.duration.inMilliseconds < 200
        ? const Duration(milliseconds: 200)
        : widget.duration;
    _controller = AnimationController(
      vsync: this,
      duration: safeDuration,
    );

    _logoFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.42, curve: Curves.easeOutCubic),
    );
    _logoScale = Tween<double>(begin: 0.82, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.46, curve: Curves.easeOutBack),
      ),
    );
    _textFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.18, 0.54, curve: Curves.easeOutCubic),
    );
    _textSlide = Tween<Offset>(
      begin: const Offset(0, 0.25),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.18, 0.56, curve: Curves.easeOutCubic),
      ),
    );
    _dividerWidth = Tween<double>(begin: 0.0, end: 64.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.28, 0.62, curve: Curves.easeOutCubic),
      ),
    );
    _loadProgress = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.15, 0.96, curve: Curves.easeInOutCubic),
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _finish();
      }
    });
    _controller.forward();
  }

  void _finish() {
    if (_completed || !mounted) return;
    _completed = true;
    widget.onFinished();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('splash-screen'),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _finish,
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.forestDeep,
                AppColors.forest,
                Color(0xFF10241A),
              ],
            ),
          ),
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final pulse = 0.5 + 0.5 * math.sin(_controller.value * math.pi * 2);
              return Stack(
                children: [
                  // Ambient Forest & Gold geometric rings
                  Positioned(
                    top: -80,
                    right: -60,
                    child: Transform.scale(
                      scale: 0.94 + (_controller.value * 0.08),
                      child: Container(
                        width: 250,
                        height: 250,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.goldBright.withValues(alpha: 0.14),
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: -110,
                    left: -70,
                    child: Transform.scale(
                      scale: 0.96 + (_controller.value * 0.06),
                      child: Container(
                        width: 290,
                        height: 290,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.sage.withValues(alpha: 0.07),
                          border: Border.all(
                            color: AppColors.sageMuted.withValues(alpha: 0.14),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Center emblem, wordmark & gold divider
                  SafeArea(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Stack(
                              alignment: Alignment.center,
                              children: [
                                Opacity(
                                  opacity: _logoFade.value * (0.28 + 0.18 * pulse),
                                  child: Container(
                                    width: 162 + (pulse * 12),
                                    height: 162 + (pulse * 12),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: RadialGradient(
                                        colors: [
                                          AppColors.goldBright
                                              .withValues(alpha: 0.28),
                                          Colors.transparent,
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                FadeTransition(
                                  opacity: _logoFade,
                                  child: ScaleTransition(
                                    scale: _logoScale,
                                    child: const AssetraLogo(
                                      key: Key('splash-assetra-logo'),
                                      size: 124,
                                      darkSurface: true,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            FadeTransition(
                              opacity: _textFade,
                              child: SlideTransition(
                                position: _textSlide,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Text(
                                      'ASSETRA',
                                      style: TextStyle(
                                        color: AppColors.ivoryCard,
                                        fontSize: 30,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 5.0,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Container(
                                      height: 2,
                                      width: _dividerWidth.value,
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [
                                            Colors.transparent,
                                            AppColors.goldBright,
                                            Colors.transparent,
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          AppRadii.pill,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    const Text(
                                      'CURATED SPACES & PALETTES',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: AppColors.goldBright,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: 1.8,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Bottom smooth loading bar & animated gold dots
                  Positioned(
                    left: 48,
                    right: 48,
                    bottom: 48,
                    child: FadeTransition(
                      opacity: _textFade,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(3, (index) {
                              final phase =
                                  (_controller.value * 3 - index * 0.35) *
                                      math.pi;
                              final dotScale = 0.72 + 0.38 * math.sin(phase).abs();
                              final dotAlpha = 0.42 + 0.58 * math.sin(phase).abs();
                              return Container(
                                margin: const EdgeInsets.symmetric(horizontal: 4),
                                width: 6 * dotScale,
                                height: 6 * dotScale,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppColors.goldBright
                                      .withValues(alpha: dotAlpha),
                                ),
                              );
                            }),
                          ),
                          const SizedBox(height: 14),
                          Container(
                            key: const Key('splash-loading-bar'),
                            width: 156,
                            height: 4,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(AppRadii.pill),
                            ),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: FractionallySizedBox(
                                widthFactor: _loadProgress.value.clamp(0.04, 1.0),
                                child: Container(
                                  height: 4,
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        AppColors.gold,
                                        AppColors.goldBright,
                                        AppColors.ivoryCard,
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(
                                      AppRadii.pill,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.goldBright
                                            .withValues(alpha: 0.55),
                                        blurRadius: 8,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Loading your studio...',
                            style: TextStyle(
                              color: AppColors.sageTint.withValues(alpha: 0.85),
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
