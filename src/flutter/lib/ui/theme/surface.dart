import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../feel/feel.dart';
import './design_tokens.dart';
import './surfaces.dart';
import './theme_style.dart';

/// Shape, solid fill and hairline for a Material surface.
typedef SurfaceFinish = ({ShapeBorder shape, SurfaceStyle style, TextDirection? direction, Color fill});

/// Material tonal surface. No backdrop blur or translucent glass treatment.
class DshSurface extends StatelessWidget {
  const DshSurface({
    super.key,
    this.tier = SurfaceTier.card,
    this.borderRadius,
    this.circle = false,
    this.stadium = false,
    this.padding,
    this.style,
    this.onTap,
    this.onLongPress,
    this.child,
  }) : assert(!(circle && stadium), 'circle 与 stadium 只能二选一');

  final SurfaceTier tier;
  final BorderRadiusGeometry? borderRadius;
  final bool circle;
  final bool stadium;
  final EdgeInsetsGeometry? padding;
  final SurfaceStyle? style;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Widget? child;

  BorderRadiusGeometry get _radius =>
      borderRadius ??
      switch (tier) {
        SurfaceTier.chrome || SurfaceTier.sheet => BorderRadius.circular(MaterialTokens.sheetRadius),
        SurfaceTier.card || SurfaceTier.pill => BorderRadius.circular(MaterialTokens.cardRadius),
      };

  bool get _isStadium => stadium || (!circle && borderRadius == null && tier == SurfaceTier.pill);

  ShapeBorder _shapeFor(DshThemeStyle themeStyle, SurfaceStyle style, TextDirection? direction) {
    final side = style.hairline.a == 0
        ? BorderSide.none
        : BorderSide(color: style.hairline, width: style.hairlineWidth);
    if (circle) return CircleBorder(side: side);
    if (_isStadium) return StadiumBorder(side: side);
    if (themeStyle.pack == null) return RoundedRectangleBorder(borderRadius: _radius.resolve(direction), side: side);
    final resolved = _radius.resolve(direction);
    final scaled = borderRadius == null && tier == SurfaceTier.card
        ? BorderRadius.all(Radius.circular(themeStyle.cardRadius))
        : resolved;
    return themeStyle.shapeFor(scaled, side);
  }

  SurfaceFinish resolveFinish(BuildContext context) {
    final themeStyle = DshThemeStyle.of(context);
    final style = this.style ?? DshSurfaces.of(context).surface(tier);
    final textDirection = Directionality.maybeOf(context);
    return (
      shape: _shapeFor(themeStyle, style, textDirection),
      style: style,
      direction: textDirection,
      fill: style.fill,
    );
  }

  @override
  Widget build(BuildContext context) {
    final finish = resolveFinish(context);
    final shape = finish.shape;
    final tappable = onTap != null || onLongPress != null;

    Widget content = child ?? const SizedBox.shrink();
    if (padding != null) content = Padding(padding: padding!, child: content);
    if (tappable) {
      content = Material(
        type: MaterialType.transparency,
        child: InkWell(
          customBorder: shape,
          onTap: feelTap(onTap),
          onLongPress: feelPress(onLongPress),
          enableFeedback: onLongPress == null,
          child: content,
        ),
      );
    }
    return DecoratedBox(
      decoration: ShapeDecoration(shape: shape, color: finish.fill, shadows: finish.style.shadows),
      child: content,
    );
  }
}

extension SurfaceFinishPainters on SurfaceFinish {
  CustomPainter get edge => _SurfaceEdgePainter(
    shape: shape,
    hairline: style.hairline,
    hairlineWidth: style.hairlineWidth,
    textDirection: direction,
  );

  CustomPainter? get shadow => style.shadows.isEmpty
      ? null
      : _SurfaceShadowPainter(shape: shape, shadows: style.shadows, textDirection: direction);
}

final _surfacePaths = <(ShapeBorder, Rect, TextDirection?), Path>{};
const _surfacePathCacheLimit = 64;

Path _cachedOuterPath(ShapeBorder shape, Rect rect, TextDirection? textDirection) {
  final key = (shape, rect, textDirection);
  final cached = _surfacePaths.remove(key);
  if (cached != null) {
    _surfacePaths[key] = cached;
    return cached;
  }
  final path = shape.getOuterPath(rect, textDirection: textDirection);
  if (_surfacePaths.length >= _surfacePathCacheLimit) _surfacePaths.remove(_surfacePaths.keys.first);
  _surfacePaths[key] = path;
  return path;
}

class _SurfaceEdgePainter extends CustomPainter {
  _SurfaceEdgePainter({
    required this.shape,
    required this.hairline,
    required this.hairlineWidth,
    required this.textDirection,
  });

  final ShapeBorder shape;
  final Color hairline;
  final double hairlineWidth;
  final TextDirection? textDirection;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || hairline.a == 0) return;
    final width = math.max(hairlineWidth, 0.5);
    final rect = (Offset.zero & size).deflate(width / 2);
    canvas.drawPath(
      _cachedOuterPath(shape, rect, textDirection),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..color = hairline,
    );
  }

  @override
  bool shouldRepaint(_SurfaceEdgePainter old) =>
      old.shape != shape ||
      old.hairline != hairline ||
      old.hairlineWidth != hairlineWidth ||
      old.textDirection != textDirection;
}

class _SurfaceShadowPainter extends CustomPainter {
  _SurfaceShadowPainter({required this.shape, required this.shadows, required this.textDirection});

  final ShapeBorder shape;
  final List<BoxShadow> shadows;
  final TextDirection? textDirection;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    var extent = 0.0;
    for (final shadow in shadows) {
      extent = math.max(extent, shadow.blurRadius * 2 + shadow.spreadRadius.abs() + shadow.offset.distance);
    }
    final outside = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(rect.inflate(extent + 2))
      ..addPath(_cachedOuterPath(shape, rect, textDirection), Offset.zero);
    canvas.save();
    canvas.clipPath(outside);
    for (final shadow in shadows) {
      canvas.drawPath(
        _cachedOuterPath(shape, rect.shift(shadow.offset).inflate(shadow.spreadRadius), textDirection),
        shadow.toPaint(),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SurfaceShadowPainter old) =>
      old.shape != shape || !_sameShadows(old.shadows, shadows) || old.textDirection != textDirection;

  static bool _sameShadows(List<BoxShadow> a, List<BoxShadow> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
