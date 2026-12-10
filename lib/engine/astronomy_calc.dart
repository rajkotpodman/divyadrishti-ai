import 'dart:math' as math;

/// Pure-Dart astronomical calculation engine based on Jean Meeus ("Astronomical Algorithms")
/// and Chitra Paksha (Lahiri) Ayanamsa for Indian Vedic Astrology.
class AstronomyCalc {
  static const double _deg2Rad = math.pi / 180.0;
  static const double _rad2Deg = 180.0 / math.pi;

  static double normalizeDeg(double deg) {
    final res = deg % 360.0;
    return res < 0 ? res + 360.0 : res;
  }

  static double _sinD(double deg) => math.sin(deg * _deg2Rad);
  static double _cosD(double deg) => math.cos(deg * _deg2Rad);
  static double _tanD(double deg) => math.tan(deg * _deg2Rad);

  /// Convert UTC DateTime to Julian Day (JD)
  static double toJulianDay(DateTime utc) {
    int y = utc.year;
    int m = utc.month;
    final double dayFraction =
        (utc.hour + utc.minute / 60.0 + utc.second / 3600.0) / 24.0;
    final double d = utc.day + dayFraction;

    if (m <= 2) {
      y -= 1;
      m += 12;
    }

    final int a = (y / 100).floor();
    final int b = 2 - a + (a / 4).floor();

    return (365.25 * (y + 4716)).floor() +
        (30.6001 * (m + 1)).floor() +
        d +
        b -
        1524.5;
  }

  /// Julian centuries from J2000.0
  static double julianCenturies(double jd) => (jd - 2451545.0) / 36525.0;

  /// Lahiri (Chitra Paksha) Ayanamsa in degrees
  /// Reference at J2000.0: 23° 51' 25.5324" = 23.85709233°
  static double lahiriAyanamsa(double jd) {
    final t = julianCenturies(jd);
    // Precession rate ~50.290966" per year = 1.396971278° per century
    return 23.85709233 + 1.396971278 * t + 0.0003086 * t * t;
  }

  /// Mean Obliquity of the Ecliptic in degrees (Meeus eq. 22.2)
  static double obliquityOfEcliptic(double jd) {
    final t = julianCenturies(jd);
    final seconds = 21.448 - 46.8150 * t - 0.00059 * t * t + 0.001813 * t * t * t;
    return 23.0 + (26.0 / 60.0) + (seconds / 3600.0);
  }

  /// Greenwich Mean Sidereal Time in degrees (0..360)
  static double gmstDegrees(double jd) {
    final t = julianCenturies(jd);
    final theta = 280.46061837 +
        360.98564736629 * (jd - 2451545.0) +
        0.000387933 * t * t -
        (t * t * t) / 38710000.0;
    return normalizeDeg(theta);
  }

  /// Local Sidereal Time in degrees (0..360)
  static double lstDegrees(double jd, double longitudeDeg) {
    return normalizeDeg(gmstDegrees(jd) + longitudeDeg);
  }

  /// Tropical Ascendant (Lagna) in degrees (0..360)
  static double tropicalAscendant(double jd, double latDeg, double lonDeg) {
    final ramc = lstDegrees(jd, lonDeg);
    final eps = obliquityOfEcliptic(jd);

    // Standard formula: tan(Asc) = cos(RAMC) / -(sin(RAMC)*cos(eps) + tan(lat)*sin(eps))
    final asc = math.atan2(_cosD(ramc), -(_sinD(ramc) * _cosD(eps) + _tanD(latDeg) * _sinD(eps))) *
        _rad2Deg;
    return normalizeDeg(asc);
  }

  /// Sidereal Ascendant (Lagna) in degrees (0..360)
  static double siderealAscendant(double jd, double latDeg, double lonDeg) {
    return normalizeDeg(tropicalAscendant(jd, latDeg, lonDeg) - lahiriAyanamsa(jd));
  }

  /// Sun's apparent tropical longitude in degrees (Meeus Ch. 25)
  static double sunTropicalLongitude(double jd) {
    final t = julianCenturies(jd);
    final l0 = normalizeDeg(280.46646 + 36000.76983 * t + 0.0003032 * t * t);
    final m = normalizeDeg(357.52911 + 35999.05029 * t - 0.0001537 * t * t);

    final c = (1.914602 - 0.004817 * t - 0.000014 * t * t) * _sinD(m) +
        (0.019993 - 0.000101 * t) * _sinD(2 * m) +
        0.000289 * _sinD(3 * m);

    final trueLon = l0 + c;
    final omega = 125.04 - 1934.136 * t;
    final apparent = trueLon - 0.00569 - 0.00478 * _sinD(omega);
    return normalizeDeg(apparent);
  }

  /// Moon's tropical longitude in degrees (Meeus Ch. 47)
  static double moonTropicalLongitude(double jd) {
    final t = julianCenturies(jd);
    final t2 = t * t;
    final t3 = t2 * t;
    final t4 = t3 * t;

    final lPrime = normalizeDeg(218.3164477 +
        481267.88123421 * t -
        0.0015786 * t2 +
        t3 / 538841.0 -
        t4 / 65194000.0);
    final d = normalizeDeg(297.8501921 +
        445267.1114034 * t -
        0.0018819 * t2 +
        t3 / 545868.0 -
        t4 / 113065000.0);
    final m = normalizeDeg(357.5291092 +
        35999.0502909 * t -
        0.0001536 * t2 +
        t3 / 24490000.0);
    final mPrime = normalizeDeg(134.9633964 +
        477198.8675055 * t +
        0.0087414 * t2 +
        t3 / 69699.0 -
        t4 / 14712000.0);
    final f = normalizeDeg(93.2720950 +
        483202.0175233 * t -
        0.0036539 * t2 -
        t3 / 3526000.0 +
        t4 / 863310000.0);

    final a1 = normalizeDeg(119.75 + 131.849 * t);
    final a2 = normalizeDeg(53.09 + 479264.290 * t);
    final e = 1.0 - 0.002516 * t - 0.0000074 * t2;

    double sumL = 0.0;
    sumL += 6288774 * _sinD(mPrime);
    sumL += 1274027 * _sinD(2 * d - mPrime);
    sumL += 658314 * _sinD(2 * d);
    sumL += 213618 * _sinD(2 * mPrime);
    sumL -= 185116 * e * _sinD(m);
    sumL -= 114332 * _sinD(2 * f);
    sumL += 58793 * _sinD(2 * d - 2 * mPrime);
    sumL += 57066 * e * _sinD(2 * d - m - mPrime);
    sumL += 53322 * _sinD(2 * d + mPrime);
    sumL += 45758 * e * _sinD(2 * d - m);
    sumL -= 40923 * e * _sinD(m - mPrime);
    sumL -= 34720 * _sinD(d);
    sumL -= 30383 * e * _sinD(m + mPrime);
    sumL += 15327 * _sinD(2 * d - 2 * f);
    sumL -= 12528 * _sinD(mPrime + 2 * f);
    sumL += 10980 * _sinD(mPrime - 2 * f);
    sumL += 10675 * _sinD(4 * d - mPrime);
    sumL += 10034 * _sinD(3 * mPrime);
    sumL += 8548 * _sinD(4 * d - 2 * mPrime);
    sumL -= 7888 * e * _sinD(2 * d + m - mPrime);
    sumL -= 6766 * e * _sinD(2 * d + m);
    sumL -= 5163 * _sinD(d - mPrime);
    sumL += 4987 * e * _sinD(d + m);
    sumL += 4036 * e * _sinD(2 * d - m + mPrime);
    sumL += 3994 * _sinD(2 * d + 2 * mPrime);
    sumL += 3861 * _sinD(4 * d);
    sumL += 3665 * _sinD(2 * d - 3 * mPrime);
    sumL -= 2689 * e * _sinD(m - 2 * mPrime);
    sumL -= 2602 * _sinD(2 * d - mPrime + 2 * f);
    sumL += 2390 * e * _sinD(2 * d - m - 2 * mPrime);
    sumL -= 2348 * _sinD(d + mPrime);
    sumL += 2236 * e * e * _sinD(2 * d - 2 * m);
    sumL -= 2120 * e * _sinD(m + 2 * mPrime);
    sumL -= 2069 * e * e * _sinD(2 * m);
    sumL += 2048 * e * e * _sinD(2 * d - 2 * m - mPrime);
    sumL -= 1773 * _sinD(2 * d + mPrime - 2 * f);
    sumL -= 1595 * _sinD(2 * d + 2 * f);
    sumL += 1215 * e * _sinD(4 * d - m - mPrime);
    sumL -= 1110 * _sinD(2 * mPrime + 2 * f);
    sumL -= 892 * _sinD(3 * d - mPrime);
    sumL -= 810 * e * _sinD(2 * d + m + mPrime);
    sumL += 759 * e * _sinD(4 * d - m - 2 * mPrime);
    sumL -= 713 * e * e * _sinD(2 * m - mPrime);
    sumL -= 700 * e * e * _sinD(2 * d + 2 * m - mPrime);
    sumL += 691 * e * _sinD(2 * d + m - 2 * mPrime);
    sumL += 596 * e * _sinD(2 * d - m - 2 * f);
    sumL += 549 * _sinD(4 * d + mPrime);
    sumL += 537 * _sinD(4 * mPrime);
    sumL += 520 * e * _sinD(4 * d - m);
    sumL -= 487 * _sinD(d - 2 * mPrime);
    sumL -= 399 * e * _sinD(2 * d + m - 2 * f);
    sumL -= 381 * _sinD(2 * mPrime - 2 * f);
    sumL += 351 * e * _sinD(d + m + mPrime);
    sumL -= 340 * _sinD(3 * d - 2 * mPrime);
    sumL += 330 * _sinD(4 * d - 3 * mPrime);
    sumL += 327 * e * _sinD(2 * d - m + 2 * mPrime);
    sumL -= 323 * e * e * _sinD(2 * m + mPrime);
    sumL += 299 * e * _sinD(d + m - mPrime);
    sumL += 294 * _sinD(2 * d + 3 * mPrime);

    // Additional additive terms
    sumL += 3958 * _sinD(a1);
    sumL += 1962 * _sinD(lPrime - f);
    sumL += 318 * _sinD(a2);

    return normalizeDeg(lPrime + sumL / 1000000.0);
  }

  /// Mean Moon's Ascending Node (Rahu) tropical longitude in degrees
  static double rahuTropicalLongitude(double jd) {
    final t = julianCenturies(jd);
    final omega = 125.04452 - 1934.136261 * t + 0.0020708 * t * t + (t * t * t) / 450000.0;
    return normalizeDeg(omega);
  }

  /// Planetary heliocentric coordinates (L, B, R) using J2000 Keplerian elements (JPL/Standish)
  static ({double x, double y, double z}) _planetHeliocentricXYZ(String planet, double jd) {
    final t = julianCenturies(jd);

    late double a, e, i, ml, lp, node;
    switch (planet) {
      case 'Earth':
        a = 1.00000261 + 0.00000562 * t;
        e = 0.01671123 - 0.00004392 * t;
        i = -0.00001531 - 0.01294668 * t;
        ml = 100.46457166 + 35999.37244981 * t;
        lp = 102.93768193 + 0.32327364 * t;
        node = 0.0;
        break;
      case 'Mercury':
        a = 0.38709927 + 0.00000037 * t;
        e = 0.20563593 + 0.00001906 * t;
        i = 7.00497902 - 0.00594749 * t;
        ml = 252.25032350 + 149472.67411175 * t;
        lp = 77.45779628 + 0.16047689 * t;
        node = 48.33076593 - 0.12534081 * t;
        break;
      case 'Venus':
        a = 0.72333566 + 0.00000390 * t;
        e = 0.00677672 - 0.00004107 * t;
        i = 3.39467605 - 0.00078890 * t;
        ml = 181.97909950 + 58517.81538729 * t;
        lp = 131.60246718 + 0.00268329 * t;
        node = 76.67984255 - 0.27769418 * t;
        break;
      case 'Mars':
        a = 1.52371034 + 0.00001847 * t;
        e = 0.09339410 + 0.00007882 * t;
        i = 1.84969142 - 0.00813131 * t;
        ml = -4.55343205 + 19140.30268499 * t;
        lp = -23.94362959 + 0.44441088 * t;
        node = 49.55953891 - 0.29257343 * t;
        break;
      case 'Jupiter':
        a = 5.20288700 - 0.00011607 * t;
        e = 0.04838624 - 0.00013253 * t;
        i = 1.30439695 - 0.00183714 * t;
        ml = 34.39644051 + 3034.74612775 * t;
        lp = 14.72847983 + 0.21252668 * t;
        node = 100.47390909 + 0.20469106 * t;
        break;
      case 'Saturn':
        a = 9.53667594 - 0.00125060 * t;
        e = 0.05386179 - 0.00050991 * t;
        i = 2.48599187 + 0.00193609 * t;
        ml = 49.95424423 + 1222.49362201 * t;
        lp = 92.59887831 - 0.41897216 * t;
        node = 113.66242448 - 0.28867794 * t;
        break;
      default:
        throw ArgumentError('Unsupported planet: $planet');
    }

    final w = lp - node; // Argument of perihelion
    final m = normalizeDeg(ml - lp); // Mean anomaly

    // Solve Kepler's Equation M = E - e*sin(E)
    double ea = m * _deg2Rad;
    for (int iter = 0; iter < 8; iter++) {
      ea = ea - (ea - e * math.sin(ea) - m * _deg2Rad) / (1.0 - e * math.cos(ea));
    }

    final xOrb = a * (math.cos(ea) - e);
    final yOrb = a * math.sqrt(1.0 - e * e) * math.sin(ea);

    final cosW = _cosD(w);
    final sinW = _sinD(w);
    final cosNode = _cosD(node);
    final sinNode = _sinD(node);
    final cosI = _cosD(i);
    final sinI = _sinD(i);

    final x = (cosW * cosNode - sinW * sinNode * cosI) * xOrb +
        (-sinW * cosNode - cosW * sinNode * cosI) * yOrb;
    final y = (cosW * sinNode + sinW * cosNode * cosI) * xOrb +
        (-sinW * sinNode + cosW * cosNode * cosI) * yOrb;
    final z = (sinW * sinI) * xOrb + (cosW * sinI) * yOrb;

    return (x: x, y: y, z: z);
  }

  /// Geocentric tropical longitude for Mercury, Venus, Mars, Jupiter, Saturn
  static double planetTropicalLongitude(String planet, double jd) {
    final p = _planetHeliocentricXYZ(planet, jd);
    final earth = _planetHeliocentricXYZ('Earth', jd);

    final gx = p.x - earth.x;
    final gy = p.y - earth.y;

    return normalizeDeg(math.atan2(gy, gx) * _rad2Deg);
  }

  /// Returns whether a planet is retrograde at the given Julian Day
  static bool isPlanetRetrograde(String planet, double jd) {
    if (planet == 'Sun' || planet == 'Moon') return false;
    if (planet == 'Rahu' || planet == 'Ketu') return true; // Always retrograde in mean motion

    final lonNow = planetTropicalLongitude(planet, jd);
    final lonPrev = planetTropicalLongitude(planet, jd - 0.5);
    double diff = lonNow - lonPrev;
    if (diff > 180) diff -= 360;
    if (diff < -180) diff += 360;
    return diff < 0;
  }
}
