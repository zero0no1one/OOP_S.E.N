import 'dart:math' as math;
import 'package:flutter/material.dart';

abstract final class StudyColors {
  static const cream = Color(0xFFF7F4EA);
  static const paper = Color(0xFFFFFEFA);
  static const forest = Color(0xFF245442);
  static const ink = Color(0xFF20382D);
  static const sage = Color(0xFFDCE6D5);
  static const border = Color(0xFFD5DCCF);
  static const muted = Color(0xFF54695C);
  static const gold = Color(0xFF967019);
  static const error = Color(0xFF9E352E);
  static const gps = Color(0xFF16677A);
  static const walk = Color(0xFF557D65);
}

ThemeData studyTheme() => ThemeData(
  useMaterial3: true,
  splashFactory: InkRipple.splashFactory,
  fontFamily: 'Roboto',
  brightness: Brightness.light,
  colorScheme:
      ColorScheme.fromSeed(
        seedColor: StudyColors.forest,
        brightness: Brightness.light,
      ).copyWith(
        primary: StudyColors.forest,
        onPrimary: StudyColors.paper,
        surface: StudyColors.paper,
        onSurface: StudyColors.ink,
        secondaryContainer: StudyColors.sage,
        onSecondaryContainer: StudyColors.ink,
        error: StudyColors.error,
        outline: StudyColors.muted,
      ),
  scaffoldBackgroundColor: StudyColors.cream,
  appBarTheme: const AppBarTheme(
    backgroundColor: StudyColors.cream,
    foregroundColor: StudyColors.ink,
    surfaceTintColor: Colors.transparent,
  ),
  iconTheme: const IconThemeData(color: StudyColors.forest),
  navigationBarTheme: const NavigationBarThemeData(
    backgroundColor: StudyColors.paper,
    indicatorColor: StudyColors.sage,
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: StudyColors.paper,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: StudyColors.border),
    ),
  ),
  cardTheme: CardThemeData(
    color: StudyColors.paper,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    margin: const EdgeInsets.symmetric(vertical: 6),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: const BorderSide(color: StudyColors.border),
    ),
  ),
  dialogTheme: DialogThemeData(
    backgroundColor: StudyColors.paper,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
  ),
  bottomSheetTheme: const BottomSheetThemeData(
    backgroundColor: StudyColors.paper,
    surfaceTintColor: Colors.transparent,
  ),
  chipTheme: ChipThemeData(
    backgroundColor: StudyColors.paper,
    selectedColor: StudyColors.sage,
    side: const BorderSide(color: StudyColors.border),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
  ),
  snackBarTheme: const SnackBarThemeData(
    backgroundColor: StudyColors.ink,
    contentTextStyle: TextStyle(color: StudyColors.paper),
  ),
);

class BrandMark extends StatelessWidget {
  final double size;
  const BrandMark({super.key, this.size = 40});
  @override
  Widget build(BuildContext context) => Image.asset(
    'branding/studyspot-book-pin-512.png',
    width: size,
    height: size,
    semanticLabel: 'StudySpot book and location pin',
  );
}

/// One locally bundled, rounded icon family. No network icon service.
class StudyIcon extends StatelessWidget {
  final IconData icon;
  final double? size;
  final Color? color;
  final String? semanticLabel;
  const StudyIcon(
    this.icon, {
    super.key,
    this.size,
    this.color,
    this.semanticLabel,
  });
  @override
  Widget build(BuildContext context) {
    if (_OutlinePainter.supports(icon)) {
      return Semantics(
        label: semanticLabel,
        child: SizedBox.square(
          dimension: size ?? IconTheme.of(context).size ?? 24,
          child: CustomPaint(
            painter: _OutlinePainter(
              icon,
              color ?? IconTheme.of(context).color ?? StudyColors.forest,
            ),
          ),
        ),
      );
    }
    final rounded =
        <IconData, IconData>{
          Icons.refresh: Icons.refresh_rounded,
          Icons.my_location: Icons.my_location_rounded,
          Icons.search: Icons.search_rounded,
          Icons.explore_outlined: Icons.explore_outlined,
          Icons.map_outlined: Icons.map_outlined,
          Icons.add_location_alt_outlined: Icons.add_location_alt_outlined,
          Icons.place_outlined: Icons.place_outlined,
          Icons.location_on: Icons.location_on_rounded,
          Icons.add_location_alt: Icons.add_location_alt_rounded,
          Icons.directions: Icons.directions_rounded,
          Icons.directions_walk: Icons.directions_walk_rounded,
          Icons.directions_bus: Icons.directions_bus_rounded,
        }[icon] ??
        icon;
    return Icon(
      rounded,
      size: size,
      color: color,
      semanticLabel: semanticLabel,
    );
  }
}

class _OutlinePainter extends CustomPainter {
  final IconData icon;
  final Color color;
  _OutlinePainter(this.icon, this.color);
  static bool supports(IconData icon) => {
    Icons.refresh,
    Icons.my_location,
    Icons.search,
    Icons.explore_outlined,
    Icons.map_outlined,
    Icons.add_location_alt_outlined,
    Icons.add_location_alt,
    Icons.location_on,
    Icons.place_outlined,
    Icons.bookmark,
    Icons.bookmark_border,
    Icons.directions,
    Icons.menu_book_rounded,
    Icons.local_cafe_outlined,
    Icons.co_present_outlined,
    Icons.chair_outlined,
    Icons.desk_outlined,
    Icons.park_outlined,
    Icons.directions_car_outlined,
    Icons.two_wheeler_rounded,
    Icons.directions_walk,
    Icons.directions_walk_rounded,
    Icons.directions_bus,
    Icons.airport_shuttle_outlined,
  }.contains(icon);
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    void path(Path p) => canvas.drawPath(p, pen);
    void line(double a, double b, double c, double d) =>
        canvas.drawLine(Offset(a, b), Offset(c, d), pen);
    void circle(double x, double y, double radius) =>
        canvas.drawCircle(Offset(x, y), radius, pen);
    void box(double l, double t, double r, double b, double radius) =>
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTRB(l, t, r, b),
            Radius.circular(radius),
          ),
          pen,
        );
    if (icon == Icons.search) {
      circle(10, 10, 6.5);
      line(15, 15, 21, 21);
    } else if (icon == Icons.my_location) {
      circle(12, 12, 7);
      circle(12, 12, 2);
      line(12, 1, 12, 5);
      line(12, 19, 12, 23);
      line(1, 12, 5, 12);
      line(19, 12, 23, 12);
    } else if (icon == Icons.refresh) {
      canvas.drawArc(const Rect.fromLTRB(3, 3, 21, 21), -.5, 2.4, false, pen);
      canvas.drawArc(const Rect.fromLTRB(3, 3, 21, 21), 2.65, 2.4, false, pen);
      path(
        Path()
          ..moveTo(16, 4)
          ..lineTo(21, 4)
          ..lineTo(21, 9),
      );
      path(
        Path()
          ..moveTo(3, 15)
          ..lineTo(3, 20)
          ..lineTo(8, 20),
      );
    } else if (icon == Icons.explore_outlined) {
      circle(12, 12, 10);
      final p = Path()
        ..moveTo(16.5, 7.5)
        ..lineTo(14, 14)
        ..lineTo(7.5, 16.5)
        ..lineTo(10, 10)
        ..close();
      canvas.drawPath(p, Paint()..color = color);
    } else if (icon == Icons.map_outlined) {
      path(
        Path()
          ..moveTo(2, 5)
          ..lineTo(8, 2)
          ..lineTo(16, 5)
          ..lineTo(22, 2)
          ..lineTo(22, 19)
          ..lineTo(16, 22)
          ..lineTo(8, 19)
          ..lineTo(2, 22)
          ..close(),
      );
      line(8, 2, 8, 19);
      line(16, 5, 16, 22);
    } else if (icon == Icons.bookmark || icon == Icons.bookmark_border) {
      final p = Path()
        ..moveTo(5, 3)
        ..quadraticBezierTo(5, 2, 6, 2)
        ..lineTo(18, 2)
        ..quadraticBezierTo(19, 2, 19, 3)
        ..lineTo(19, 22)
        ..lineTo(12, 17)
        ..lineTo(5, 22)
        ..close();
      canvas.drawPath(
        p,
        icon == Icons.bookmark ? (Paint()..color = color) : pen,
      );
    } else if (icon == Icons.location_on ||
        icon == Icons.place_outlined ||
        icon == Icons.add_location_alt ||
        icon == Icons.add_location_alt_outlined) {
      path(
        Path()
          ..moveTo(12, 22)
          ..cubicTo(9, 18, 4, 13, 4, 9)
          ..cubicTo(4, -1, 20, -1, 20, 9)
          ..cubicTo(20, 13, 15, 18, 12, 22)
          ..close(),
      );
      if (icon == Icons.add_location_alt ||
          icon == Icons.add_location_alt_outlined) {
        line(8, 9, 16, 9);
        line(12, 5, 12, 13);
      } else {
        circle(12, 9, 2.5);
      }
    } else if (icon == Icons.directions) {
      path(
        Path()
          ..moveTo(12, 1)
          ..lineTo(23, 12)
          ..lineTo(12, 23)
          ..lineTo(1, 12)
          ..close(),
      );
      path(
        Path()
          ..moveTo(8, 16)
          ..lineTo(8, 10)
          ..lineTo(16, 10)
          ..moveTo(13, 7)
          ..lineTo(16, 10)
          ..lineTo(13, 13),
      );
    } else if (icon == Icons.menu_book_rounded) {
      path(
        Path()
          ..moveTo(2, 5)
          ..quadraticBezierTo(7, 2, 12, 6)
          ..quadraticBezierTo(17, 2, 22, 5)
          ..lineTo(22, 20)
          ..quadraticBezierTo(17, 17, 12, 21)
          ..quadraticBezierTo(7, 17, 2, 20)
          ..close(),
      );
      line(12, 6, 12, 21);
    } else if (icon == Icons.local_cafe_outlined) {
      path(
        Path()
          ..moveTo(3, 9)
          ..lineTo(18, 9)
          ..lineTo(17, 17)
          ..quadraticBezierTo(11, 23, 5, 17)
          ..close(),
      );
      path(
        Path()
          ..moveTo(18, 10)
          ..cubicTo(25, 8, 25, 17, 18, 16),
      );
      line(2, 22, 20, 22);
      path(
        Path()
          ..moveTo(8, 2)
          ..cubicTo(5, 4, 11, 4, 8, 6)
          ..moveTo(14, 2)
          ..cubicTo(11, 4, 17, 4, 14, 6),
      );
    } else if (icon == Icons.co_present_outlined) {
      box(2, 3, 22, 17, 1);
      line(8, 21, 12, 17);
      line(16, 21, 12, 17);
      line(7, 8, 18, 8);
      line(7, 12, 14, 12);
    } else if (icon == Icons.chair_outlined) {
      box(5, 3, 19, 15, 4);
      box(2, 10, 7, 19, 2);
      box(17, 10, 22, 19, 2);
      line(7, 19, 17, 19);
      line(5, 19, 5, 22);
      line(19, 19, 19, 22);
      line(7, 15, 17, 15);
    } else if (icon == Icons.desk_outlined) {
      line(3, 22, 20, 22);
      line(6, 21, 6, 11);
      line(6, 11, 14, 4);
      circle(14, 4, 1.5);
      path(
        Path()
          ..moveTo(13, 7)
          ..lineTo(20, 3)
          ..lineTo(22, 10)
          ..close(),
      );
      line(18, 13, 18, 16);
      line(21, 13, 23, 15);
    } else if (icon == Icons.park_outlined) {
      path(
        Path()
          ..moveTo(7, 17)
          ..cubicTo(0, 17, 1, 11, 4, 10)
          ..cubicTo(2, 6, 6, 3, 9, 4)
          ..cubicTo(10, -1, 17, 0, 18, 5)
          ..cubicTo(23, 4, 25, 11, 21, 13)
          ..cubicTo(23, 18, 17, 20, 14, 17),
      );
      line(12, 22, 12, 10);
      line(8, 12, 12, 16);
      line(12, 14, 16, 10);
    } else if (icon == Icons.directions_car_outlined) {
      box(2, 10, 22, 20, 3);
      path(
        Path()
          ..moveTo(5, 10)
          ..lineTo(8, 4)
          ..lineTo(17, 4)
          ..lineTo(20, 10),
      );
      line(5, 15, 8, 15);
      line(16, 15, 19, 15);
      line(5, 20, 5, 22);
      line(19, 20, 19, 22);
    } else if (icon == Icons.two_wheeler_rounded) {
      circle(5, 17, 4);
      circle(19, 17, 4);
      path(
        Path()
          ..moveTo(5, 17)
          ..lineTo(11, 9)
          ..lineTo(16, 12)
          ..lineTo(19, 17)
          ..moveTo(5, 10)
          ..lineTo(10, 10)
          ..moveTo(15, 3)
          ..lineTo(18, 3)
          ..lineTo(21, 11),
      );
    } else if (icon == Icons.directions_walk ||
        icon == Icons.directions_walk_rounded) {
      circle(14, 3, 2);
      path(
        Path()
          ..moveTo(13, 7)
          ..lineTo(9, 14)
          ..lineTo(6, 22)
          ..moveTo(9, 14)
          ..lineTo(14, 17)
          ..lineTo(17, 22)
          ..moveTo(12, 9)
          ..lineTo(16, 12)
          ..lineTo(20, 12)
          ..moveTo(12, 7)
          ..lineTo(6, 10)
          ..lineTo(4, 15),
      );
    } else {
      box(4, 4, 20, 20, 2);
      box(3, 1, 21, 5, 1);
      box(6, 6, 18, 12, 1);
      line(12, 6, 12, 12);
      circle(7, 15, 1);
      circle(17, 15, 1);
      line(10, 14, 10, 17);
      line(12, 14, 12, 17);
      line(14, 14, 14, 17);
      line(3, 19, 21, 19);
      line(6, 20, 6, 23);
      line(18, 20, 18, 23);
      line(1, 7, 1, 12);
      line(23, 7, 23, 12);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _OutlinePainter oldDelegate) =>
      icon != oldDelegate.icon || color != oldDelegate.color;
}

IconData placeIcon(String type) => switch (type) {
  'Library' => Icons.menu_book_rounded,
  'Cafe' => Icons.local_cafe_outlined,
  'Classrooms' => Icons.co_present_outlined,
  'Student Lounges' => Icons.chair_outlined,
  'Study Hubs' => Icons.desk_outlined,
  'Park or Botanical Gardens' => Icons.park_outlined,
  _ => Icons.grid_view_rounded,
};
IconData travelIcon(String mode) => switch (mode) {
  'Car' => Icons.directions_car_outlined,
  'Motorcycle' => Icons.two_wheeler_rounded,
  'Walk' => Icons.directions_walk_rounded,
  _ => Icons.airport_shuttle_outlined,
};

class ScoreRing extends StatelessWidget {
  final double value;
  final int count;
  final bool compact;
  const ScoreRing({
    super.key,
    required this.value,
    required this.count,
    this.compact = false,
  });
  @override
  Widget build(BuildContext context) {
    final rated = count > 0 && value.isFinite;
    final score = rated ? value.clamp(0.0, 5.0) : 0.0;
    final label = rated ? score.toStringAsFixed(1) : '—';
    final dimension = compact ? 58.0 : 150.0;
    return Semantics(
      label: rated
          ? '$label out of 5, $count ${count == 1 ? 'rating' : 'ratings'}'
          : 'No ratings yet',
      child: ExcludeSemantics(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: dimension,
              child: CustomPaint(
                painter: _ScorePainter(rated ? score / 5 : 0, compact ? 4 : 9),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(9),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            label,
                            style: TextStyle(
                              fontSize: compact ? 19 : 46,
                              height: 1.1,
                              fontWeight: FontWeight.w800,
                              color: StudyColors.ink,
                            ),
                          ),
                          if (!compact)
                            const Text(
                              'out of 5',
                              style: TextStyle(
                                fontSize: 14,
                                color: StudyColors.muted,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 5),
            if (compact)
              SizedBox(
                width: 70,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    rated
                        ? '$count ${count == 1 ? 'rating' : 'ratings'}'
                        : 'Not rated',
                    style: const TextStyle(
                      fontSize: 11,
                      color: StudyColors.muted,
                    ),
                  ),
                ),
              )
            else ...[
              Text(
                rated ? 'Overall rating' : 'No ratings yet',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                ),
              ),
              Text(
                rated
                    ? 'Based on $count ${count == 1 ? 'rating' : 'ratings'}'
                    : 'Be the first to rate',
                style: const TextStyle(color: StudyColors.muted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ScorePainter extends CustomPainter {
  final double fraction, width;
  _ScorePainter(this.fraction, this.width);
  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(width / 2 + 1);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..color = StudyColors.sage;
    canvas.drawOval(rect, paint);
    if (fraction > 0)
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * fraction.clamp(0, 1),
        false,
        paint..color = StudyColors.forest,
      );
  }

  @override
  bool shouldRepaint(covariant _ScorePainter oldDelegate) =>
      fraction != oldDelegate.fraction || width != oldDelegate.width;
}

/// Shared place-type badge for browsing markers and the Add spot pin preview.
class SpotMarker extends StatelessWidget {
  final String name, type;
  final VoidCallback? onTap;
  const SpotMarker({
    super.key,
    required this.name,
    required this.type,
    this.onTap,
  });
  @override
  Widget build(BuildContext context) => Semantics(
    label: '$name, $type',
    button: onTap != null,
    child: Tooltip(
      message: '$name · $type',
      excludeFromSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkResponse(
          onTap: onTap,
          radius: 26,
          child: SizedBox.square(
            dimension: 52,
            child: Center(
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: StudyColors.forest,
                  shape: BoxShape.circle,
                  border: Border.all(color: StudyColors.paper, width: 2.5),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x33000000),
                      blurRadius: 4,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Center(
                  child: StudyIcon(
                    placeIcon(type),
                    color: StudyColors.paper,
                    size: 25,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
