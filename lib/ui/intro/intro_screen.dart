import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../widgets/motion.dart';
import '../widgets/univo_logo.dart';

/// The opening animation, played once when the app starts: the bubble pops
/// in with a soft glow, the "u" draws itself, then the name and tagline rise.
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1650),
  )..addStatusListener((status) {
      if (status == AnimationStatus.completed) widget.onDone();
    });

  Animation<double> _phase(double begin, double end,
          [Curve curve = Curves.easeOutCubic]) =>
      CurvedAnimation(
          parent: _controller, curve: Interval(begin, end, curve: curve));

  late final _bubble = _phase(0, 0.38, Curves.easeOutBack);
  late final _fadeIn = _phase(0, 0.18);
  late final _glow = _phase(0.05, 0.6);
  late final _u = _phase(0.24, 0.56, Curves.easeInOutCubic);
  late final _name = _phase(0.48, 0.74);
  late final _tagline = _phase(0.58, 0.84);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_controller.isDismissed) return;
    if (reduceMotion(context)) {
      // Skip the show, but after this frame: parents can't rebuild mid-build.
      WidgetsBinding.instance.addPostFrameCallback((_) => widget.onDone());
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox.square(
                dimension: 220,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // A violet glow that blooms behind the mark.
                    Opacity(
                      opacity: (1 - _glow.value * 0.45) * _fadeIn.value,
                      child: Transform.scale(
                        scale: 0.4 + 0.6 * _glow.value,
                        child: const _Glow(size: 220),
                      ),
                    ),
                    Opacity(
                      opacity: _fadeIn.value,
                      child: Transform.scale(
                        scale: 0.3 + 0.7 * _bubble.value,
                        child: CustomPaint(
                          size: const Size.square(96),
                          painter: UnivoMarkPainter(uProgress: _u.value),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              _Rise(
                t: _name.value,
                child: Text(
                  'univo',
                  style: text.displaySmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1.5,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              _Rise(
                t: _tagline.value,
                child: Text(
                  'Your campus, anonymously.',
                  style: text.titleMedium
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ),
              const SizedBox(height: 60),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fades in while moving up, driven by [t] from 0 to 1.
class _Rise extends StatelessWidget {
  const _Rise({required this.t, required this.child});
  final double t;
  final Widget child;

  @override
  Widget build(BuildContext context) => Opacity(
        opacity: t.clamp(0, 1),
        child:
            Transform.translate(offset: Offset(0, 14 * (1 - t)), child: child),
      );
}

/// A soft round glow in the brand colours.
class _Glow extends StatelessWidget {
  const _Glow({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [
          Brand.violet.withValues(alpha: 0.28),
          Brand.indigo.withValues(alpha: 0.10),
          Brand.indigo.withValues(alpha: 0),
        ], stops: const [
          0,
          0.5,
          1
        ]),
      ),
    );
  }
}

/// The same glow, for the welcome screen.
class BrandGlow extends StatelessWidget {
  const BrandGlow({super.key, this.size = 240});
  final double size;

  @override
  Widget build(BuildContext context) => _Glow(size: size);
}
