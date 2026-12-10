import '../data/vedic_constants.dart';
import '../models/kundali_models.dart';
import 'astronomy_calc.dart';

class KundaliEngine {
  static KundaliChartData calculate(BirthProfile profile) {
    final utc = profile.utcDateTime;
    final jd = AstronomyCalc.toJulianDay(utc);
    final ayanamsa = AstronomyCalc.lahiriAyanamsa(jd);

    final ascSidereal = AstronomyCalc.siderealAscendant(
      jd,
      profile.latitude,
      profile.longitude,
    );
    final ascRashi = (ascSidereal / 30.0).floor() % 12;

    final rawPlanets = <({String name, double sidereal, bool retro})>[];

    final sunLon = AstronomyCalc.normalizeDeg(
      AstronomyCalc.sunTropicalLongitude(jd) - ayanamsa,
    );
    rawPlanets.add((name: 'Sun', sidereal: sunLon, retro: false));

    final moonLon = AstronomyCalc.normalizeDeg(
      AstronomyCalc.moonTropicalLongitude(jd) - ayanamsa,
    );
    rawPlanets.add((name: 'Moon', sidereal: moonLon, retro: false));

    for (final p in ['Mars', 'Mercury', 'Jupiter', 'Venus', 'Saturn']) {
      final pLon = AstronomyCalc.normalizeDeg(
        AstronomyCalc.planetTropicalLongitude(p, jd) - ayanamsa,
      );
      final retro = AstronomyCalc.isPlanetRetrograde(p, jd);
      rawPlanets.add((name: p, sidereal: pLon, retro: retro));
    }

    final rahuLon = AstronomyCalc.normalizeDeg(
      AstronomyCalc.rahuTropicalLongitude(jd) - ayanamsa,
    );
    final ketuLon = AstronomyCalc.normalizeDeg(rahuLon + 180.0);
    rawPlanets.add((name: 'Rahu', sidereal: rahuLon, retro: true));
    rawPlanets.add((name: 'Ketu', sidereal: ketuLon, retro: true));

    final planets = rawPlanets.map((item) {
      final rashiIndex = (item.sidereal / 30.0).floor() % 12;
      final degreeInRashi = item.sidereal % 30.0;
      final nakshatraSpan = 360.0 / 27.0; // 13.333333°
      final nakshatraIndex = (item.sidereal / nakshatraSpan).floor() % 27;
      final padaSpan = nakshatraSpan / 4.0; // 3.333333°
      final pada = (((item.sidereal % nakshatraSpan) / padaSpan).floor() % 4) + 1;
      final houseNumber = ((rashiIndex - ascRashi + 12) % 12) + 1;
      final navamshaRashi = _computeNavamshaRashi(item.sidereal);
      final dignity = _computeDignity(item.name, rashiIndex);

      return PlanetPosition(
        name: item.name,
        sanskritName: kPlanetSanskrit[item.name]!,
        shortCode: kPlanetShortCode[item.name]!,
        siderealLongitude: item.sidereal,
        rashiIndex: rashiIndex,
        degreeInRashi: degreeInRashi,
        nakshatraIndex: nakshatraIndex,
        nakshatraPada: pada,
        houseNumber: houseNumber,
        navamshaRashiIndex: navamshaRashi,
        isRetrograde: item.retro,
        dignity: dignity,
      );
    }).toList();

    final moon = planets.firstWhere((p) => p.name == 'Moon');
    final panchang = _computePanchang(
      profile.birthDateTime,
      sunLon,
      moonLon,
      moon.nakshatraIndex,
      moon.nakshatraPada,
      ayanamsa,
    );

    final dashas = _computeVimshottariDashas(
      moonLon,
      profile.birthDateTime,
    );

    final yogasAndDoshas = _analyzeYogasAndDoshas(
      planets,
      ascRashi,
      moon.rashiIndex,
    );

    return KundaliChartData(
      profile: profile,
      julianDay: jd,
      ascendantLongitude: ascSidereal,
      ascendantRashiIndex: ascRashi,
      moonRashiIndex: moon.rashiIndex,
      moonNakshatraIndex: moon.nakshatraIndex,
      moonNakshatraPada: moon.nakshatraPada,
      planets: planets,
      panchang: panchang,
      mahadashas: dashas,
      yogasAndDoshas: yogasAndDoshas,
    );
  }

  /// Navamsha (D-9) Rashi index (0..11)
  static int _computeNavamshaRashi(double siderealLon) {
    final totalNavamshas = (siderealLon / (30.0 / 9.0)).floor();
    return totalNavamshas % 12;
  }

  static String _computeDignity(String planet, int rashiIndex) {
    if (kExaltationRashi[planet] == rashiIndex) return 'Exalted';
    if (kDebilitationRashi[planet] == rashiIndex) return 'Debilitated';
    if ((kOwnRashis[planet] ?? []).contains(rashiIndex)) return 'Own Sign';

    final signLord = kRashis[rashiIndex].lord;
    final friendship = kPlanetaryFriendship[planet]?[signLord];
    if (friendship == 1) return 'Friendly';
    if (friendship == -1) return 'Enemy';
    return 'Neutral';
  }

  static PanchangInfo _computePanchang(
    DateTime localDt,
    double sunLon,
    double moonLon,
    int moonNakIndex,
    int moonPada,
    double ayanamsa,
  ) {
    // Vaar (Sunday = 0 ... Saturday = 6); Dart weekday: Mon=1..Sun=7
    final vaarIdx = localDt.weekday % 7;
    final vaar = kVaarNames[vaarIdx];

    // Tithi: 12° steps of (Moon - Sun)
    final diff = AstronomyCalc.normalizeDeg(moonLon - sunLon);
    final tithiIdx = (diff / 12.0).floor() % 30;
    final paksha = tithiIdx < 15 ? 'Shukla Paksha' : 'Krishna Paksha';
    final tithi = kTithiNames[tithiIdx];

    // Yoga: 13°20' steps of (Sun + Moon)
    final sum = AstronomyCalc.normalizeDeg(sunLon + moonLon);
    final yogaIdx = (sum / (360.0 / 27.0)).floor() % 27;
    final yoga = kYogaNames[yogaIdx];

    // Karana: 6° steps of (Moon - Sun)
    final halfTithi = (diff / 6.0).floor() % 60;
    String karana;
    if (halfTithi == 0) {
      karana = kKaranaNames[10]; // Kimstughna
    } else if (halfTithi >= 57) {
      karana = kKaranaNames[7 + (halfTithi - 57)]; // Shakuni, Chatushpada, Naga
    } else {
      karana = kKaranaNames[(halfTithi - 1) % 7];
    }

    return PanchangInfo(
      vaar: vaar,
      tithi: tithi,
      paksha: paksha,
      nakshatra: kNakshatras[moonNakIndex].name,
      nakshatraPada: moonPada,
      yoga: yoga,
      karana: karana,
      ayanamsa: ayanamsa,
    );
  }

  static List<MahadashaPeriod> _computeVimshottariDashas(
    double moonLon,
    DateTime birthDt,
  ) {
    const double nakSpan = 360.0 / 27.0;
    final nakIdx = (moonLon / nakSpan).floor() % 27;
    final fracElapsed = (moonLon % nakSpan) / nakSpan;
    final fracRemaining = 1.0 - fracElapsed;

    final startLord = kNakshatras[nakIdx].lord;
    final startOrderIdx = kVimshottariOrder.indexWhere((d) => d.lord == startLord);

    const double daysPerYear = 365.2425;
    final result = <MahadashaPeriod>[];
    DateTime cursor = birthDt;

    for (int i = 0; i < 9; i++) {
      final spec = kVimshottariOrder[(startOrderIdx + i) % 9];
      final durationYears = i == 0 ? spec.years * fracRemaining : spec.years.toDouble();
      final totalDays = (durationYears * daysPerYear).round();
      final end = cursor.add(Duration(days: totalDays));

      // Compute Antardashas within this Mahadasha
      final antardashas = <AntardashaPeriod>[];
      final mahaSpecIdx = kVimshottariOrder.indexWhere((d) => d.lord == spec.lord);
      final fullMahaDays = spec.years * daysPerYear;

      // For the first (partial) Mahadasha, we compute from the theoretical start
      final theoreticalStart = i == 0
          ? cursor.subtract(Duration(days: ((spec.years * fracElapsed) * daysPerYear).round()))
          : cursor;
      DateTime theoreticalCursor = theoreticalStart;

      for (int j = 0; j < 9; j++) {
        final antarSpec = kVimshottariOrder[(mahaSpecIdx + j) % 9];
        final antarDays = (fullMahaDays * (antarSpec.years / 120.0)).round();
        final antarEnd = theoreticalCursor.add(Duration(days: antarDays));

        if (antarEnd.isAfter(cursor)) {
          final clippedStart =
              theoreticalCursor.isBefore(cursor) ? cursor : theoreticalCursor;
          antardashas.add(
            AntardashaPeriod(
              lord: antarSpec.lord,
              startDate: clippedStart,
              endDate: antarEnd,
            ),
          );
        }
        theoreticalCursor = antarEnd;
      }

      // Ensure final antardasha aligns cleanly
      if (antardashas.isNotEmpty) {
        final last = antardashas.last;
        antardashas[antardashas.length - 1] = AntardashaPeriod(
          lord: last.lord,
          startDate: last.startDate,
          endDate: end,
        );
      }

      result.add(
        MahadashaPeriod(
          lord: spec.lord,
          durationYears: durationYears,
          startDate: cursor,
          endDate: end,
          antardashas: antardashas,
        ),
      );

      cursor = end;
    }

    return result;
  }

  static List<YogaOrDoshaItem> _analyzeYogasAndDoshas(
    List<PlanetPosition> planets,
    int ascRashi,
    int moonRashi,
  ) {
    final items = <YogaOrDoshaItem>[];
    final byName = {for (final p in planets) p.name: p};

    final mars = byName['Mars']!;
    final jup = byName['Jupiter']!;
    final moon = byName['Moon']!;
    final sun = byName['Sun']!;
    final merc = byName['Mercury']!;
    final venus = byName['Venus']!;
    final saturn = byName['Saturn']!;
    final rahu = byName['Rahu']!;
    final ketu = byName['Ketu']!;

    // 1. Manglik (Kuja) Dosha: Mars in 1, 2, 4, 7, 8, 12 from Lagna
    const manglikHouses = {1, 2, 4, 7, 8, 12};
    final isManglik = manglikHouses.contains(mars.houseNumber);
    items.add(
      YogaOrDoshaItem(
        title: 'Manglik (Kuja) Dosha',
        category: 'Dosha',
        isPresent: isManglik,
        isBenefic: !isManglik,
        summary: isManglik
            ? 'Mars is placed in House ${mars.houseNumber} (${kRashis[mars.rashiIndex].sanskrit})'
            : 'Mars is in House ${mars.houseNumber} — No Manglik Dosha',
        details: isManglik
            ? 'Mars in houses 1, 2, 4, 7, 8, or 12 indicates Manglik Dosha. Traditionally considered during marriage compatibility (Kundali Milan).'
            : 'Mars is well-placed outside the Manglik houses from Lagna.',
      ),
    );

    // 2. Kaal Sarp Dosha: All 7 planets between Rahu and Ketu
    final rLon = rahu.siderealLongitude;
    final kLon = ketu.siderealLongitude;
    bool allInArc1 = true;
    bool allInArc2 = true;
    for (final p in [sun, moon, mars, merc, jup, venus, saturn]) {
      final pLon = p.siderealLongitude;
      final inArc1 = _isBetweenArc(pLon, rLon, kLon);
      final inArc2 = _isBetweenArc(pLon, kLon, rLon);
      if (!inArc1) allInArc1 = false;
      if (!inArc2) allInArc2 = false;
    }
    final isKaalSarp = allInArc1 || allInArc2;
    items.add(
      YogaOrDoshaItem(
        title: 'Kaal Sarp Dosha',
        category: 'Dosha',
        isPresent: isKaalSarp,
        isBenefic: !isKaalSarp,
        summary: isKaalSarp
            ? 'All 7 planets are hemmed between Rahu and Ketu'
            : 'Not present — planets are distributed across both sides of the nodal axis',
        details: isKaalSarp
            ? 'When all classical planets lie on one side of the Rahu–Ketu axis, Kaal Sarp Dosha is formed, bringing intense karmic focus and transformative periods.'
            : 'Planets are free from Rahu–Ketu hemming.',
      ),
    );

    // 3. Gajakesari Yoga: Jupiter in Kendra (1, 4, 7, 10) from Moon
    final jupFromMoon = ((jup.rashiIndex - moon.rashiIndex + 12) % 12) + 1;
    final hasGajakesari = {1, 4, 7, 10}.contains(jupFromMoon);
    items.add(
      YogaOrDoshaItem(
        title: 'Gajakesari Yoga',
        category: 'Yoga',
        isPresent: hasGajakesari,
        isBenefic: true,
        summary: hasGajakesari
            ? 'Jupiter is in ${jupFromMoon}th house from Moon'
            : 'Not formed in this chart',
        details: hasGajakesari
            ? 'Auspicious Raja Yoga formed when Jupiter occupies a Kendra (1, 4, 7, 10) from the Moon. Bestows wisdom, reputation, and leadership.'
            : 'Jupiter is in the ${jupFromMoon}th sign from Moon (requires 1, 4, 7, or 10).',
      ),
    );

    // 4. Budhaditya Yoga: Sun and Mercury in the same Rashi
    final hasBudhaditya = sun.rashiIndex == merc.rashiIndex;
    items.add(
      YogaOrDoshaItem(
        title: 'Budhaditya Yoga',
        category: 'Yoga',
        isPresent: hasBudhaditya,
        isBenefic: true,
        summary: hasBudhaditya
            ? 'Sun and Mercury conjoin in ${kRashis[sun.rashiIndex].sanskrit} (House ${sun.houseNumber})'
            : 'Sun and Mercury are in different signs',
        details: hasBudhaditya
            ? 'Conjunction of Sun and Mercury enhances intellect, analytical skill, and communication.'
            : 'Sun is in ${kRashis[sun.rashiIndex].sanskrit} while Mercury is in ${kRashis[merc.rashiIndex].sanskrit}.',
      ),
    );

    // 5. Chandra-Mangal Yoga: Moon and Mars in same Rashi or 7th from each other
    final hasChandraMangal = moon.rashiIndex == mars.rashiIndex ||
        ((mars.rashiIndex - moon.rashiIndex + 12) % 12) == 6;
    items.add(
      YogaOrDoshaItem(
        title: 'Chandra-Mangal Yoga',
        category: 'Yoga',
        isPresent: hasChandraMangal,
        isBenefic: true,
        summary: hasChandraMangal
            ? 'Moon and Mars are in conjunction or mutual aspect'
            : 'Not formed in this chart',
        details: hasChandraMangal
            ? 'Associated with financial drive, courage, and entrepreneurial energy.'
            : 'Moon and Mars do not conjoin or oppose each other by sign.',
      ),
    );

    return items;
  }

  static bool _isBetweenArc(double target, double start, double end) {
    final span = AstronomyCalc.normalizeDeg(end - start);
    final pos = AstronomyCalc.normalizeDeg(target - start);
    return pos <= span;
  }

  /// Ashtakoota Milan (36 Gunas) between Boy and Girl Kundalis
  static AshtakootaResult calculateAshtakoota(
    KundaliChartData boy,
    KundaliChartData girl,
  ) {
    final bRashi = kRashis[boy.moonRashiIndex];
    final gRashi = kRashis[girl.moonRashiIndex];
    final bNak = kNakshatras[boy.moonNakshatraIndex];
    final gNak = kNakshatras[girl.moonNakshatraIndex];

    // 1. Varna (Max 1)
    const varnaRank = {'Brahmin': 4, 'Kshatriya': 3, 'Vaishya': 2, 'Shudra': 1};
    final double varnaPts =
        varnaRank[bRashi.varna]! >= varnaRank[gRashi.varna]! ? 1.0 : 0.0;

    // 2. Vashya (Max 2)
    final double vashyaPts = bRashi.vashya == gRashi.vashya
        ? 2.0
        : (bRashi.element == gRashi.element ? 1.0 : 0.5);

    // 3. Tara (Max 3)
    final bToG = ((girl.moonNakshatraIndex - boy.moonNakshatraIndex + 27) % 27) % 9 + 1;
    final gToB = ((boy.moonNakshatraIndex - girl.moonNakshatraIndex + 27) % 27) % 9 + 1;
    const inauspiciousTaras = {3, 5, 7};
    final bGood = !inauspiciousTaras.contains(bToG);
    final gGood = !inauspiciousTaras.contains(gToB);
    final double taraPts = (bGood && gGood) ? 3.0 : ((bGood || gGood) ? 1.5 : 0.0);

    // 4. Yoni (Max 4)
    const enemyYonis = {
      'Ashwa': 'Mahisha',
      'Mahisha': 'Ashwa',
      'Gaja': 'Simha',
      'Simha': 'Gaja',
      'Mesha': 'Vanara',
      'Vanara': 'Mesha',
      'Sarpa': 'Nakula',
      'Nakula': 'Sarpa',
      'Shwana': 'Mriga',
      'Mriga': 'Shwana',
      'Marjara': 'Mushika',
      'Mushika': 'Marjara',
      'Go': 'Vyaghra',
      'Vyaghra': 'Go',
    };
    double yoniPts = 2.0;
    if (bNak.yoni == gNak.yoni) {
      yoniPts = 4.0;
    } else if (enemyYonis[bNak.yoni] == gNak.yoni) {
      yoniPts = 0.0;
    }

    // 5. Graha Maitri (Max 5)
    final bLord = bRashi.lord;
    final gLord = gRashi.lord;
    double maitriPts = 3.0;
    if (bLord == gLord) {
      maitriPts = 5.0;
    } else {
      final f1 = kPlanetaryFriendship[bLord]?[gLord] ?? 0;
      final f2 = kPlanetaryFriendship[gLord]?[bLord] ?? 0;
      final sum = f1 + f2;
      if (sum == 2) {
        maitriPts = 5.0;
      } else if (sum == 1) {
        maitriPts = 4.0;
      } else if (sum == 0) {
        maitriPts = (f1 == 0 && f2 == 0) ? 3.0 : 1.0;
      } else if (sum == -1) {
        maitriPts = 0.5;
      } else {
        maitriPts = 0.0;
      }
    }

    // 6. Gana (Max 6)
    double ganaPts = 0.0;
    if (bNak.gana == gNak.gana) {
      ganaPts = 6.0;
    } else if ((bNak.gana == 'Deva' && gNak.gana == 'Manushya') ||
        (bNak.gana == 'Manushya' && gNak.gana == 'Deva')) {
      ganaPts = 5.5;
    } else if (bNak.gana == 'Rakshasa' && gNak.gana == 'Manushya') {
      ganaPts = 1.0;
    } else {
      ganaPts = 0.0;
    }

    // 7. Bhakoot (Max 7)
    final rashiDist = ((girl.moonRashiIndex - boy.moonRashiIndex + 12) % 12) + 1;
    const badBhakoot = {2, 5, 6, 8, 9, 12};
    final double bhakootPts = badBhakoot.contains(rashiDist) ? 0.0 : 7.0;

    // 8. Nadi (Max 8)
    final double nadiPts = bNak.nadi != gNak.nadi ? 8.0 : 0.0;

    final kootas = [
      KootaScore(
        name: 'Varna',
        sanskritDescription: 'Spiritual & ego compatibility',
        obtained: varnaPts,
        maximum: 1,
        boyValue: bRashi.varna,
        girlValue: gRashi.varna,
        remark: varnaPts == 1 ? 'Compatible' : 'Needs harmony',
      ),
      KootaScore(
        name: 'Vashya',
        sanskritDescription: 'Mutual attraction & influence',
        obtained: vashyaPts,
        maximum: 2,
        boyValue: bRashi.vashya,
        girlValue: gRashi.vashya,
        remark: vashyaPts >= 1.5 ? 'Strong attraction' : 'Moderate',
      ),
      KootaScore(
        name: 'Tara',
        sanskritDescription: 'Destiny & health harmony',
        obtained: taraPts,
        maximum: 3,
        boyValue: bNak.name,
        girlValue: gNak.name,
        remark: taraPts == 3 ? 'Auspicious Tara' : (taraPts > 0 ? 'Partial Tara' : 'Tara Dosha'),
      ),
      KootaScore(
        name: 'Yoni',
        sanskritDescription: 'Physical & temperamental affinity',
        obtained: yoniPts,
        maximum: 4,
        boyValue: bNak.yoni,
        girlValue: gNak.yoni,
        remark: yoniPts == 4 ? 'Ideal match' : (yoniPts == 0 ? 'Incompatible' : 'Balanced'),
      ),
      KootaScore(
        name: 'Graha Maitri',
        sanskritDescription: 'Mental & friendship bond',
        obtained: maitriPts,
        maximum: 5,
        boyValue: bLord,
        girlValue: gLord,
        remark: maitriPts >= 4 ? 'Deep friendship' : (maitriPts >= 2 ? 'Neutral' : 'Challenging'),
      ),
      KootaScore(
        name: 'Gana',
        sanskritDescription: 'Nature & temperament',
        obtained: ganaPts,
        maximum: 6,
        boyValue: bNak.gana,
        girlValue: gNak.gana,
        remark: ganaPts >= 5 ? 'Harmonious' : 'Gana mismatch',
      ),
      KootaScore(
        name: 'Bhakoot',
        sanskritDescription: 'Family prosperity & emotional flow',
        obtained: bhakootPts,
        maximum: 7,
        boyValue: bRashi.sanskrit,
        girlValue: gRashi.sanskrit,
        remark: bhakootPts == 7 ? 'Excellent' : 'Bhakoot Dosha',
      ),
      KootaScore(
        name: 'Nadi',
        sanskritDescription: 'Health & progeny vitality',
        obtained: nadiPts,
        maximum: 8,
        boyValue: bNak.nadi,
        girlValue: gNak.nadi,
        remark: nadiPts == 8 ? 'Auspicious (Different Nadi)' : 'Nadi Dosha (Same Nadi)',
      ),
    ];

    final total = kootas.fold<double>(0.0, (acc, k) => acc + k.obtained);

    final boyManglik = boy.yogasAndDoshas
        .firstWhere((y) => y.title.contains('Manglik'))
        .isPresent;
    final girlManglik = girl.yogasAndDoshas
        .firstWhere((y) => y.title.contains('Manglik'))
        .isPresent;

    String verdict;
    if (total >= 28) {
      verdict = 'Uttam Milan (Excellent Match)';
    } else if (total >= 21) {
      verdict = 'Shubh Milan (Good Match)';
    } else if (total >= 18) {
      verdict = 'Madhyam Milan (Acceptable Match)';
    } else {
      verdict = 'Low Score (Consult an Astrologer)';
    }

    String manglikRemark;
    if (boyManglik == girlManglik) {
      manglikRemark = boyManglik
          ? 'Both are Manglik — Manglik Dosha cancels out.'
          : 'Neither is Manglik — Clear of Kuja Dosha.';
    } else {
      manglikRemark =
          'One partner is Manglik (${boyManglik ? boy.profile.name : girl.profile.name}) — Traditional remedies advised.';
    }

    return AshtakootaResult(
      totalObtained: total,
      totalMaximum: 36,
      kootas: kootas,
      boyManglik: boyManglik,
      girlManglik: girlManglik,
      verdict: verdict,
      manglikRemark: manglikRemark,
    );
  }
}
