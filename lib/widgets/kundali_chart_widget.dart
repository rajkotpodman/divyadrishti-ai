import 'package:flutter/material.dart';
import '../data/vedic_constants.dart';
import '../models/kundali_models.dart';

enum ChartStyle { northIndian, southIndian }

enum ChartDivision { lagnaD1, navamshaD9, chandra }

class KundaliChartWidget extends StatelessWidget {
  final KundaliChartData chartData;
  final ChartStyle style;
  final ChartDivision division;

  const KundaliChartWidget({
    super.key,
    required this.chartData,
    required this.style,
    required this.division,
  });

  String get _title {
    switch (division) {
      case ChartDivision.lagnaD1:
        return 'Lagna (D-1)';
      case ChartDivision.navamshaD9:
        return 'Navamsha (D-9)';
      case ChartDivision.chandra:
        return 'Chandra (Moon)';
    }
  }

  int get _ascRashi {
    switch (division) {
      case ChartDivision.lagnaD1:
        return chartData.ascendantRashiIndex;
      case ChartDivision.navamshaD9:
        final totalNav = (chartData.ascendantLongitude / (30.0 / 9.0)).floor();
        return totalNav % 12;
      case ChartDivision.chandra:
        return chartData.moonRashiIndex;
    }
  }

  /// Map of Rashi index (0..11) -> list of planet labels
  Map<int, List<String>> _planetsByRashi() {
    final map = <int, List<String>>{for (int i = 0; i < 12; i++) i: []};
    for (final p in chartData.planets) {
      final rashi = division == ChartDivision.navamshaD9
          ? p.navamshaRashiIndex
          : p.rashiIndex;
      final label = p.isRetrograde && p.name != 'Rahu' && p.name != 'Ketu'
          ? '${p.shortCode}*'
          : p.shortCode;
      map[rashi]!.add(label);
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final byRashi = _planetsByRashi();
    final asc = _ascRashi;

    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFFFFBF2),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFC88A2B), width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.all(8),
        child: CustomPaint(
          painter: style == ChartStyle.northIndian
              ? _NorthIndianPainter(ascRashi: asc, planetsByRashi: byRashi)
              : _SouthIndianPainter(
                  ascRashi: asc,
                  planetsByRashi: byRashi,
                  title: _title,
                ),
        ),
      ),
    );
  }
}

class _NorthIndianPainter extends CustomPainter {
  final int ascRashi;
  final Map<int, List<String>> planetsByRashi;

  _NorthIndianPainter({
    required this.ascRashi,
    required this.planetsByRashi,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final linePaint = Paint()
      ..color = const Color(0xFFB36A1E)
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;

    // Outer rectangle
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), linePaint);
    // Diagonals
    canvas.drawLine(Offset.zero, Offset(w, h), linePaint);
    canvas.drawLine(Offset(w, 0), Offset(0, h), linePaint);
    // Inner diamond
    final path = Path()
      ..moveTo(w / 2, 0)
      ..lineTo(w, h / 2)
      ..lineTo(w / 2, h)
      ..lineTo(0, h / 2)
      ..close();
    canvas.drawPath(path, linePaint);

    // Centers for houses 1..12 (counter-clockwise from top diamond)
    final houseCenters = <Offset>[
      Offset(w * 0.50, h * 0.25), // H1 Top center
      Offset(w * 0.25, h * 0.12), // H2 Top-left upper
      Offset(w * 0.12, h * 0.25), // H3 Top-left lower
      Offset(w * 0.25, h * 0.50), // H4 Left center
      Offset(w * 0.12, h * 0.75), // H5 Bottom-left upper
      Offset(w * 0.25, h * 0.88), // H6 Bottom-left lower
      Offset(w * 0.50, h * 0.75), // H7 Bottom center
      Offset(w * 0.75, h * 0.88), // H8 Bottom-right lower
      Offset(w * 0.88, h * 0.75), // H9 Bottom-right upper
      Offset(w * 0.75, h * 0.50), // H10 Right center
      Offset(w * 0.88, h * 0.25), // H11 Top-right lower
      Offset(w * 0.75, h * 0.12), // H12 Top-right upper
    ];

    for (int house = 0; house < 12; house++) {
      final rashiIdx = (ascRashi + house) % 12;
      final rashiNum = rashiIdx + 1;
      final planets = planetsByRashi[rashiIdx] ?? [];
      final center = houseCenters[house];

      // Draw Rashi number
      _drawText(
        canvas,
        '$rashiNum',
        Offset(center.dx, center.dy - (planets.isEmpty ? 0 : 12)),
        const TextStyle(
          color: Color(0xFF9E5A14),
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      );

      if (planets.isNotEmpty) {
        final joined = _wrapPlanets(planets);
        _drawText(
          canvas,
          joined,
          Offset(center.dx, center.dy + 8),
          const TextStyle(
            color: Color(0xFF1F2340),
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            height: 1.15,
          ),
        );
      }
    }
  }

  String _wrapPlanets(List<String> list) {
    if (list.length <= 2) return list.join(' ');
    final lines = <String>[];
    for (int i = 0; i < list.length; i += 2) {
      lines.add(list.sublist(i, (i + 2).clamp(0, list.length)).join(' '));
    }
    return lines.join('\n');
  }

  void _drawText(Canvas canvas, String text, Offset center, TextStyle style) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _NorthIndianPainter oldDelegate) =>
      oldDelegate.ascRashi != ascRashi ||
      oldDelegate.planetsByRashi != planetsByRashi;
}

class _SouthIndianPainter extends CustomPainter {
  final int ascRashi;
  final Map<int, List<String>> planetsByRashi;
  final String title;

  _SouthIndianPainter({
    required this.ascRashi,
    required this.planetsByRashi,
    required this.title,
  });

  // Grid positions (col, row) in a 4x4 grid for Rashi 0..11 (Mesha..Meena)
  static const List<(int col, int row)> _rashiCells = [
    (1, 0), // 0 Mesha
    (2, 0), // 1 Vrishabha
    (3, 0), // 2 Mithuna
    (3, 1), // 3 Karka
    (3, 2), // 4 Simha
    (3, 3), // 5 Kanya
    (2, 3), // 6 Tula
    (1, 3), // 7 Vrishchika
    (0, 3), // 8 Dhanu
    (0, 2), // 9 Makara
    (0, 1), // 10 Kumbha
    (0, 0), // 11 Meena
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final cellW = size.width / 4;
    final cellH = size.height / 4;

    final linePaint = Paint()
      ..color = const Color(0xFFB36A1E)
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;

    // Outer border
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), linePaint);
    // Inner 2x2 center box
    canvas.drawRect(
      Rect.fromLTWH(cellW, cellH, cellW * 2, cellH * 2),
      linePaint,
    );

    // Draw 12 Rashi boxes
    for (int r = 0; r < 12; r++) {
      final (col, row) = _rashiCells[r];
      final rect = Rect.fromLTWH(col * cellW, row * cellH, cellW, cellH);
      canvas.drawRect(rect, linePaint);

      // Diagonal Lagna marker in top-left corner of ascendant sign
      if (r == ascRashi) {
        canvas.drawLine(
          Offset(rect.left + 3, rect.top + 16),
          Offset(rect.left + 16, rect.top + 3),
          linePaint,
        );
      }

      // Sign short name in top-right
      _drawText(
        canvas,
        kRashis[r].sanskrit.substring(0, 3),
        Offset(rect.right - 14, rect.top + 10),
        const TextStyle(
          color: Color(0xFF9E5A14),
          fontSize: 9.5,
          fontWeight: FontWeight.w600,
        ),
      );

      final planets = planetsByRashi[r] ?? [];
      if (planets.isNotEmpty) {
        final lines = <String>[];
        for (int i = 0; i < planets.length; i += 2) {
          lines.add(
              planets.sublist(i, (i + 2).clamp(0, planets.length)).join(' '));
        }
        _drawText(
          canvas,
          lines.join('\n'),
          Offset(rect.center.dx, rect.center.dy + 4),
          const TextStyle(
            color: Color(0xFF1F2340),
            fontSize: 11,
            fontWeight: FontWeight.w700,
            height: 1.15,
          ),
        );
      }
    }

    // Center label
    _drawText(
      canvas,
      '$title\nLagna: ${kRashis[ascRashi].sanskrit}',
      Offset(size.width / 2, size.height / 2),
      const TextStyle(
        color: Color(0xFF7B3F00),
        fontSize: 14,
        fontWeight: FontWeight.w700,
        height: 1.4,
      ),
    );
  }

  void _drawText(Canvas canvas, String text, Offset center, TextStyle style) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _SouthIndianPainter oldDelegate) =>
      oldDelegate.ascRashi != ascRashi ||
      oldDelegate.planetsByRashi != planetsByRashi ||
      oldDelegate.title != title;
}
