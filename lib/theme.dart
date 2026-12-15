import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Design tokens from the Browser app (Browser/port/SPEC.md §8), so the apps look like siblings.
abstract final class BColors {
  static const cream = Color(0xFFF5F0E8);
  static const teal = Color(0xFF59ABA3);
  static const dark = Color(0xFF333333);
  static const orange = Color(0xFFD88A1A); // the Browser's settings gear; here it marks shaky cards
  static const red = Color(0xFFC8553D); // weak cards
  static const field = Color(0xFFF0EBE0);
  static const bar = Color(0xFFF7F5F0);
  static const goFrom = Color(0xFF80C7C7);
  static const goTo = Color(0xFF9EE0DE);
  static const trail = Color(0xFF59B8AD);
  static const sparkle = Color(0xFF80D9D1);
  static const destructive = Color(0xFFFF3B30);
  static const track = Color(0xFFE4DED2); // the unfilled part of a progress bar, a step darker than [field]

  static Color get ink => dark.withValues(alpha: 0.75);
  static Color get faint => dark.withValues(alpha: 0.5);
}

const goGradient = LinearGradient(colors: [BColors.goFrom, BColors.goTo]);

/// Nunito is a variable font: setting only [FontWeight] would not move its weight axis, so set both.
TextStyle nunito(
  double size, {
  FontWeight weight = FontWeight.w400,
  Color color = BColors.dark,
  double? letterSpacing,
  List<FontFeature>? features,
}) {
  return TextStyle(
    fontFamily: 'Nunito',
    fontSize: size,
    fontWeight: weight,
    fontVariations: [FontVariation.weight(weight.value.toDouble())],
    color: color,
    letterSpacing: letterSpacing,
    fontFeatures: features,
  );
}

/// The display face for card names and the title.
TextStyle velvet(double size, {Color color = BColors.dark}) =>
    TextStyle(fontFamily: 'Velvet', fontSize: size, color: color, letterSpacing: 1.2, height: 1.2);

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'Nunito',
    scaffoldBackgroundColor: BColors.cream,
    colorScheme: ColorScheme.fromSeed(
      seedColor: BColors.teal,
      primary: BColors.teal,
      onPrimary: Colors.white,
      surface: BColors.cream,
      onSurface: BColors.dark,
    ),
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
  );
  return base.copyWith(
    textSelectionTheme: const TextSelectionThemeData(cursorColor: BColors.teal, selectionHandleColor: BColors.teal),
    bottomSheetTheme: const BottomSheetThemeData(backgroundColor: BColors.cream, surfaceTintColor: Colors.transparent),
    dialogTheme: const DialogThemeData(backgroundColor: BColors.cream, surfaceTintColor: Colors.transparent),
  );
}

/// Uppercase, 14pt medium, 60% dark, letter-spaced: the Browser's section headers.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key});
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 10),
    child: Text(
      title.toUpperCase(),
      style: nunito(14, weight: FontWeight.w500, color: BColors.dark.withValues(alpha: 0.6), letterSpacing: 1),
    ),
  );
}

/// The Browser's search-box outline: a rounded rectangle whose border has two gaps, each flanked by three fading dots.
class GappedBorderPainter extends CustomPainter {
  const GappedBorderPainter({this.fill = BColors.field, this.radius = 12, this.lineWidth = 2.5});
  final Color fill;
  final double radius;
  final double lineWidth;

  static const _gap1 = 0.05, _gap2 = 0.55, _gapSize = 0.10;

  @override
  void paint(Canvas canvas, Size size) {
    final lw = lineWidth;
    final rect = Rect.fromLTRB(lw / 2, lw / 2, size.width - lw / 2, size.height - lw / 2);
    final cr = radius - lw / 2;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(lw / 2), Radius.circular(math.max(cr - lw / 2, 0))),
      Paint()..color = fill,
    );

    final p = _Perimeter(rect, math.min(cr, math.min(rect.width, rect.height) / 2));
    final gaps = [(_gap1 * p.total, (_gap1 + _gapSize) * p.total), (_gap2 * p.total, (_gap2 + _gapSize) * p.total)];
    final ink = BColors.ink;
    final path = Path();
    var drawing = false;
    const steps = 500;
    for (var i = 0; i <= steps; i++) {
      final d = i / steps * p.total;
      final pt = p.pointOn(d);
      final inGap = gaps.any((g) => d >= g.$1 && d <= g.$2);
      if (!inGap) {
        drawing ? path.lineTo(pt.dx, pt.dy) : path.moveTo(pt.dx, pt.dy);
        drawing = true;
      } else {
        drawing = false;
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = lw,
    );

    const dotSizes = [2.2, 1.5, 0.8];
    for (final (start, end) in gaps) {
      for (var i = 0; i < dotSizes.length; i++) {
        final off = 8.0 * (i + 1);
        final paint = Paint()..color = ink.withValues(alpha: ink.a * (0.8 - i * 0.25));
        canvas.drawCircle(p.pointOn(start + off), dotSizes[i], paint);
        canvas.drawCircle(p.pointOn(end - off), dotSizes[i], paint);
      }
    }
  }

  @override
  bool shouldRepaint(GappedBorderPainter old) => old.fill != fill || old.radius != radius || old.lineWidth != lineWidth;
}

/// A plain rounded outline in soft gray, with one baby dot floating just off the top-right corner.
class SolidDotBorderPainter extends CustomPainter {
  const SolidDotBorderPainter({this.fill = BColors.field, this.radius = 12, this.lineWidth = 2});
  final Color fill;
  final double radius;
  final double lineWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(lineWidth / 2);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius - lineWidth / 2));
    final gray = BColors.dark.withValues(alpha: 0.35);
    canvas.drawRRect(rrect, Paint()..color = fill);
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = gray
        ..style = PaintingStyle.stroke
        ..strokeWidth = lineWidth,
    );
    canvas.drawCircle(Offset(size.width + 5, -5), 2, Paint()..color = gray);
  }

  @override
  bool shouldRepaint(SolidDotBorderPainter old) =>
      old.fill != fill || old.radius != radius || old.lineWidth != lineWidth;
}

class _Perimeter {
  _Perimeter(this.rect, this.r)
    : straightH = rect.width - 2 * r,
      straightV = rect.height - 2 * r,
      cornerArc = math.pi * r / 2;
  final Rect rect;
  final double r, straightH, straightV, cornerArc;
  double get total => 2 * straightH + 2 * straightV + 4 * cornerArc;

  /// The point [dist] along the outline, clockwise from the start of the top edge's straight part.
  Offset pointOn(double dist) {
    var d = dist % total;
    if (d < 0) d += total;
    Offset arc(double cx, double cy, double a) => Offset(cx + r * math.cos(a), cy + r * math.sin(a));
    if (d <= straightH) return Offset(rect.left + r + d, rect.top);
    d -= straightH;
    if (d <= cornerArc) return arc(rect.right - r, rect.top + r, -math.pi / 2 + d / r);
    d -= cornerArc;
    if (d <= straightV) return Offset(rect.right, rect.top + r + d);
    d -= straightV;
    if (d <= cornerArc) return arc(rect.right - r, rect.bottom - r, d / r);
    d -= cornerArc;
    if (d <= straightH) return Offset(rect.right - r - d, rect.bottom);
    d -= straightH;
    if (d <= cornerArc) return arc(rect.left + r, rect.bottom - r, math.pi / 2 + d / r);
    d -= cornerArc;
    if (d <= straightV) return Offset(rect.left, rect.bottom - r - d);
    d -= straightV;
    return arc(rect.left + r, rect.top + r, math.pi + d / r);
  }
}
