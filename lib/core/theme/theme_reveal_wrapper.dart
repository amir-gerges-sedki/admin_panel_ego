import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../constant/app_colors.dart';
import 'theme_cubit.dart';

/// Wraps the root [MaterialApp] to provide a calm, smooth circular-reveal
/// animation starting from the theme toggle icon when switching themes.
class ThemeRevealWrapper extends StatefulWidget {
  final Widget child;
  final Duration duration;

  const ThemeRevealWrapper({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 650),
  });

  static Future<void> toggleTheme(
    BuildContext context, {
    Offset? origin,
  }) async {
    final state = context.findAncestorStateOfType<_ThemeRevealWrapperState>();
    if (state != null) {
      await state.startReveal(origin: origin);
    } else {
      context.read<ThemeCubit>().toggleTheme();
    }
  }

  @override
  State<ThemeRevealWrapper> createState() => _ThemeRevealWrapperState();
}

class _ThemeRevealWrapperState extends State<ThemeRevealWrapper>
    with SingleTickerProviderStateMixin {
  final GlobalKey _boundaryKey = GlobalKey();
  late final AnimationController _controller;
  late final Animation<double> _animation;

  ui.Image? _capturedImage;
  Color? _fallbackColor;
  Offset? _revealOrigin;
  bool _isAnimating = false;
  bool _useFallbackWave = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOutCubic,
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _cleanup();
      }
    });
  }

  Future<void> startReveal({Offset? origin}) async {
    if (_isAnimating) return;

    final themeCubit = context.read<ThemeCubit>();
    final switchingToDark = !themeCubit.state.isDarkMode;

    try {
      final boundary = _boundaryKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) {
        await _runFallbackWave(themeCubit, switchingToDark, origin);
        return;
      }

      final dpr = View.of(context).devicePixelRatio.clamp(1.0, 2.0);
      if (boundary.debugNeedsPaint) {
        await WidgetsBinding.instance.endOfFrame;
      }

      final image = await boundary.toImage(pixelRatio: dpr);

      if (!mounted) {
        image.dispose();
        return;
      }

      setState(() {
        _capturedImage = image;
        _revealOrigin = origin;
        _isAnimating = true;
        _useFallbackWave = false;
      });

      // Switch theme underneath the captured old-theme snapshot
      themeCubit.toggleTheme();

      // Ensure the new theme frame is painted underneath before expanding the circle
      await WidgetsBinding.instance.endOfFrame;
      if (mounted && _isAnimating) {
        _controller.forward(from: 0.0);
      }
    } catch (e) {
      debugPrint('ThemeRevealWrapper snapshot fallback: $e');
      await _runFallbackWave(themeCubit, switchingToDark, origin);
    }
  }

  Future<void> _runFallbackWave(
    ThemeCubit themeCubit,
    bool switchingToDark,
    Offset? origin,
  ) async {
    if (!mounted) return;
    setState(() {
      _capturedImage = null;
      _fallbackColor =
          switchingToDark ? AppColor.darkSurface : AppColor.lightSurface;
      _revealOrigin = origin;
      _isAnimating = true;
      _useFallbackWave = true;
    });

    themeCubit.toggleTheme();
    _controller.forward(from: 0.0);
  }

  void _cleanup() {
    _capturedImage?.dispose();
    if (mounted) {
      setState(() {
        _capturedImage = null;
        _fallbackColor = null;
        _revealOrigin = null;
        _isAnimating = false;
        _useFallbackWave = false;
      });
    } else {
      _capturedImage = null;
      _fallbackColor = null;
      _revealOrigin = null;
      _isAnimating = false;
      _useFallbackWave = false;
    }
  }

  @override
  void dispose() {
    _capturedImage?.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final center = _revealOrigin ?? Offset(size.width / 2, 0);
        final maxRadius = _computeMaxRadius(size, center);

        return Stack(
          textDirection: TextDirection.ltr,
          children: [
            RepaintBoundary(
              key: _boundaryKey,
              child: widget.child,
            ),
            if (_capturedImage != null && !_useFallbackWave)
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _animation,
                    builder: (context, _) {
                      final radius = maxRadius * _animation.value;
                      return ClipPath(
                        clipper: _InvertedCircleClipper(
                          center: center,
                          radius: radius,
                        ),
                        child: RawImage(
                          image: _capturedImage,
                          fit: BoxFit.fill,
                          filterQuality: FilterQuality.medium,
                          width: size.width,
                          height: size.height,
                        ),
                      );
                    },
                  ),
                ),
              ),
            if (_useFallbackWave && _fallbackColor != null)
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _animation,
                    builder: (context, _) {
                      final t = _animation.value;
                      final radius = maxRadius * t;
                      final opacity = (1.0 - t).clamp(0.0, 0.45);
                      return ClipPath(
                        clipper: _CircleClipper(
                          center: center,
                          radius: radius,
                        ),
                        child: Container(
                          color: _fallbackColor!.withValues(alpha: opacity),
                        ),
                      );
                    },
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  double _computeMaxRadius(Size size, Offset center) {
    final dx = math.max(center.dx, size.width - center.dx);
    final dy = math.max(center.dy, size.height - center.dy);
    return math.sqrt(dx * dx + dy * dy);
  }
}

class _InvertedCircleClipper extends CustomClipper<Path> {
  final Offset center;
  final double radius;

  const _InvertedCircleClipper({
    required this.center,
    required this.radius,
  });

  @override
  Path getClip(Size size) {
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height));
    if (radius > 0) {
      path.addOval(Rect.fromCircle(center: center, radius: radius));
    }
    return path;
  }

  @override
  bool shouldReclip(_InvertedCircleClipper oldClipper) {
    return oldClipper.center != center || oldClipper.radius != radius;
  }
}

class _CircleClipper extends CustomClipper<Path> {
  final Offset center;
  final double radius;

  const _CircleClipper({
    required this.center,
    required this.radius,
  });

  @override
  Path getClip(Size size) {
    final path = Path();
    if (radius > 0) {
      path.addOval(Rect.fromCircle(center: center, radius: radius));
    }
    return path;
  }

  @override
  bool shouldReclip(_CircleClipper oldClipper) {
    return oldClipper.center != center || oldClipper.radius != radius;
  }
}
