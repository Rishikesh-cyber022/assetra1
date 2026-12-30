import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../widgets/assetra_logo.dart';
import '../widgets/atelier_components.dart';

/// Data model describing one onboarding slide.
class _OnboardingSlide {
  const _OnboardingSlide({
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.kind,
  });

  final String eyebrow;
  final String title;
  final String description;
  final _IllustrationKind kind;
}

enum _IllustrationKind { palette, preview, home }

const List<_OnboardingSlide> _slides = [
  _OnboardingSlide(
    eyebrow: 'CURATED PALETTES',
    title: 'Explore Shades &\nCustom Mixes',
    description:
        'Browse 25 architectural wall tones by family or blend your own bespoke finish and hex code.',
    kind: _IllustrationKind.palette,
  ),
  _OnboardingSlide(
    eyebrow: 'LIVE VISUALISER',
    title: 'Preview Any Room\nin Every Light',
    description:
        'See shades across six rooms in daylight, evening and night lighting with side-by-side compare.',
    kind: _IllustrationKind.preview,
  ),
  _OnboardingSlide(
    eyebrow: 'HOME STUDIO',
    title: 'Save Palettes\nRoom by Room',
    description:
        'Assign wall finishes across your home, bookmark favourites and keep every mix at your fingertips.',
    kind: _IllustrationKind.home,
  ),
];

/// Three-screen interactive onboarding flow introducing Assetra features.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.onComplete,
  });

  final VoidCallback onComplete;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    if (_page >= _slides.length - 1) {
      widget.onComplete();
      return;
    }
    await _pageController.nextPage(
      duration: const Duration(milliseconds: 340),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _page == _slides.length - 1;
    final theme = Theme.of(context);

    return Scaffold(
      key: const Key('onboarding-screen'),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 14, 6),
              child: Row(
                children: [
                  const AssetraLogo(size: 32),
                  const SizedBox(width: 10),
                  Text(
                    'ASSETRA',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: AppColors.forestDeep,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2.2,
                    ),
                  ),
                  const Spacer(),
                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 200),
                    opacity: isLast ? 0.0 : 1.0,
                    child: IgnorePointer(
                      ignoring: isLast,
                      child: TextButton(
                        key: const Key('onboarding-skip'),
                        onPressed: widget.onComplete,
                        child: const Text('Skip'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                key: const Key('onboarding-pageview'),
                controller: _pageController,
                itemCount: _slides.length,
                onPageChanged: (index) => setState(() => _page = index),
                itemBuilder: (context, index) {
                  final slide = _slides[index];
                  return _OnboardingPageView(
                    slide: slide,
                    isActive: index == _page,
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_slides.length, (index) {
                      final active = index == _page;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 240),
                        curve: Curves.easeOutCubic,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        height: 8,
                        width: active ? 28 : 8,
                        decoration: BoxDecoration(
                          color: active
                              ? AppColors.forest
                              : AppColors.sageMuted.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                          border: active
                              ? Border.all(color: AppColors.gold, width: 1.2)
                              : null,
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 22),
                  FilledButton.icon(
                    key: Key(
                      isLast ? 'onboarding-get-started' : 'onboarding-next',
                    ),
                    onPressed: _next,
                    icon: Icon(
                      isLast
                          ? Icons.check_circle_outline_rounded
                          : Icons.arrow_forward_rounded,
                      color: AppColors.goldBright,
                      size: 19,
                    ),
                    label: Text(isLast ? 'Get Started' : 'Next'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(54),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadii.input),
                        side: const BorderSide(color: AppColors.goldBorder),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingPageView extends StatelessWidget {
  const _OnboardingPageView({
    required this.slide,
    required this.isActive,
  });

  final _OnboardingSlide slide;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: AnimatedScale(
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutCubic,
                scale: isActive ? 1.0 : 0.94,
                child: AtelierCard(
                  padding: const EdgeInsets.all(16),
                  radius: AppRadii.hero,
                  borderColor: AppColors.goldBorder,
                  shadows: AppShadows.hero,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.ivoryCard,
                      AppColors.sageTint,
                    ],
                  ),
                  child: AspectRatio(
                    aspectRatio: 1.08,
                    child: CustomPaint(
                      key: Key('onboarding-art-${slide.kind.name}'),
                      painter: _OnboardingIllustrationPainter(slide.kind),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          AtelierPill(
            label: slide.eyebrow,
            backgroundColor: AppColors.goldTint,
            foregroundColor: AppColors.goldDeep,
            borderColor: AppColors.goldBorder,
          ),
          const SizedBox(height: 12),
          Text(
            slide.title,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineMedium?.copyWith(
              color: AppColors.forestDeep,
              height: 1.18,
            ),
          ),
          const SizedBox(height: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Text(
              slide.description,
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.inkMuted,
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}

class _OnboardingIllustrationPainter extends CustomPainter {
  const _OnboardingIllustrationPainter(this.kind);

  final _IllustrationKind kind;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Soft botanical backdrop circle
    canvas.drawCircle(
      Offset(w * 0.50, h * 0.48),
      math.min(w, h) * 0.40,
      Paint()..color = AppColors.forest.withValues(alpha: 0.08),
    );
    canvas.drawCircle(
      Offset(w * 0.50, h * 0.48),
      math.min(w, h) * 0.34,
      Paint()
        ..color = AppColors.gold.withValues(alpha: 0.30)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    switch (kind) {
      case _IllustrationKind.palette:
        _paintPaletteIllustration(canvas, w, h);
        break;
      case _IllustrationKind.preview:
        _paintPreviewIllustration(canvas, w, h);
        break;
      case _IllustrationKind.home:
        _paintHomeIllustration(canvas, w, h);
        break;
    }
  }

  void _paintPaletteIllustration(Canvas canvas, double w, double h) {
    final swatches = [
      (-0.34, AppColors.sage, -0.05),
      (-0.12, AppColors.goldBright, -0.02),
      (0.12, AppColors.forest, 0.01),
      (0.34, AppColors.forestDeep, 0.04),
    ];

    for (final (angle, color, dy) in swatches) {
      canvas.save();
      canvas.translate(w * 0.50, h * (0.76 + dy));
      canvas.rotate(angle);
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(0, -h * 0.25),
          width: w * 0.24,
          height: h * 0.46,
        ),
        const Radius.circular(16),
      );
      canvas.drawRRect(rect, Paint()..color = color);
      canvas.drawRRect(
        rect,
        Paint()
          ..color = AppColors.ivoryCard.withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
      // Ivory label strip at bottom of swatch card
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            -w * 0.10,
            -h * 0.12,
            w * 0.20,
            h * 0.08,
          ),
          const Radius.circular(8),
        ),
        Paint()..color = AppColors.ivoryCard.withValues(alpha: 0.92),
      );
      canvas.restore();
    }

    // Gold pivot rivet at fan base
    canvas.drawCircle(
      Offset(w * 0.50, h * 0.74),
      w * 0.045,
      Paint()..color = AppColors.gold,
    );
    canvas.drawCircle(
      Offset(w * 0.50, h * 0.74),
      w * 0.022,
      Paint()..color = AppColors.ivoryCard,
    );
  }

  void _paintPreviewIllustration(Canvas canvas, double w, double h) {
    final frame = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.12, h * 0.16, w * 0.76, h * 0.64),
      const Radius.circular(20),
    );
    canvas.drawRRect(frame, Paint()..color = AppColors.forestDeep);

    // Split wall comparison: Sage left vs Forest Soft right
    canvas.save();
    canvas.clipRRect(frame);
    canvas.drawRect(
      Rect.fromLTWH(w * 0.12, h * 0.16, w * 0.38, h * 0.44),
      Paint()..color = AppColors.sage,
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.50, h * 0.16, w * 0.38, h * 0.44),
      Paint()..color = AppColors.forest,
    );

    // Warm ivory floor
    canvas.drawRect(
      Rect.fromLTWH(w * 0.12, h * 0.60, w * 0.76, h * 0.20),
      Paint()..color = AppColors.ivoryRecessed,
    );

    // Minimal sofa silhouette centered across split
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.24, h * 0.50, w * 0.52, h * 0.15),
        const Radius.circular(12),
      ),
      Paint()..color = AppColors.ivoryCard,
    );
    // Gold accent cushions
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.28, h * 0.47, w * 0.10, h * 0.09),
        const Radius.circular(6),
      ),
      Paint()..color = AppColors.gold,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.62, h * 0.47, w * 0.10, h * 0.09),
        const Radius.circular(6),
      ),
      Paint()..color = AppColors.goldBright,
    );

    // Center gold comparison divider line + handle
    canvas.drawLine(
      Offset(w * 0.50, h * 0.16),
      Offset(w * 0.50, h * 0.80),
      Paint()
        ..color = AppColors.goldBright
        ..strokeWidth = 2.4,
    );
    canvas.restore();

    canvas.drawRRect(
      frame,
      Paint()
        ..color = AppColors.gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Comparison knob
    canvas.drawCircle(
      Offset(w * 0.50, h * 0.36),
      w * 0.055,
      Paint()..color = AppColors.goldBright,
    );
    canvas.drawCircle(
      Offset(w * 0.50, h * 0.36),
      w * 0.025,
      Paint()..color = AppColors.forestDeep,
    );
  }

  void _paintHomeIllustration(Canvas canvas, double w, double h) {
    // Architectural house silhouette
    final house = Path()
      ..moveTo(w * 0.50, h * 0.14)
      ..lineTo(w * 0.82, h * 0.40)
      ..lineTo(w * 0.76, h * 0.40)
      ..lineTo(w * 0.76, h * 0.78)
      ..lineTo(w * 0.24, h * 0.78)
      ..lineTo(w * 0.24, h * 0.40)
      ..lineTo(w * 0.18, h * 0.40)
      ..close();

    canvas.drawPath(house, Paint()..color = AppColors.forestDeep);
    canvas.drawPath(
      house,
      Paint()
        ..color = AppColors.gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeJoin = StrokeJoin.round,
    );

    // Three room colour cards nested inside the home silhouette
    final rooms = [
      (Rect.fromLTWH(w * 0.30, h * 0.44, w * 0.17, h * 0.14), AppColors.ivory),
      (Rect.fromLTWH(w * 0.53, h * 0.44, w * 0.17, h * 0.14), AppColors.sage),
      (Rect.fromLTWH(w * 0.30, h * 0.62, w * 0.40, h * 0.11), AppColors.goldBright),
    ];
    for (final (rect, fill) in rooms) {
      final rr = RRect.fromRectAndRadius(rect, const Radius.circular(8));
      canvas.drawRRect(rr, Paint()..color = fill);
    }

    // Gold heart badge floating at top-right roof
    canvas.drawCircle(
      Offset(w * 0.74, h * 0.24),
      w * 0.085,
      Paint()..color = AppColors.ivoryCard,
    );
    canvas.drawCircle(
      Offset(w * 0.74, h * 0.24),
      w * 0.085,
      Paint()
        ..color = AppColors.gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
    final check = Path()
      ..moveTo(w * 0.70, h * 0.245)
      ..lineTo(w * 0.73, h * 0.275)
      ..lineTo(w * 0.785, h * 0.21);
    canvas.drawPath(
      check,
      Paint()
        ..color = AppColors.forestDeep
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _OnboardingIllustrationPainter oldDelegate) =>
      oldDelegate.kind != kind;
}
