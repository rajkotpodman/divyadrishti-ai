class IndianCity {
  final String name;
  final String state;
  final double latitude;
  final double longitude;
  final double timezoneOffsetHours;

  const IndianCity({
    required this.name,
    required this.state,
    required this.latitude,
    required this.longitude,
    this.timezoneOffsetHours = 5.5,
  });

  String get displayName => '$name, $state';
}

class BirthProfile {
  final String id;
  final String name;
  final DateTime birthDateTime; // Local wall-clock time
  final String placeName;
  final double latitude;
  final double longitude;
  final double timezoneOffsetHours;
  final String gender; // 'Male', 'Female', 'Other'

  const BirthProfile({
    required this.id,
    required this.name,
    required this.birthDateTime,
    required this.placeName,
    required this.latitude,
    required this.longitude,
    this.timezoneOffsetHours = 5.5,
    this.gender = 'Male',
  });

  DateTime get utcDateTime {
    final offsetMinutes = (timezoneOffsetHours * 60).round();
    return DateTime.utc(
      birthDateTime.year,
      birthDateTime.month,
      birthDateTime.day,
      birthDateTime.hour,
      birthDateTime.minute,
      birthDateTime.second,
    ).subtract(Duration(minutes: offsetMinutes));
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'birthDateTime': birthDateTime.toIso8601String(),
        'placeName': placeName,
        'latitude': latitude,
        'longitude': longitude,
        'timezoneOffsetHours': timezoneOffsetHours,
        'gender': gender,
      };

  factory BirthProfile.fromJson(Map<String, dynamic> json) => BirthProfile(
        id: json['id'] as String,
        name: json['name'] as String,
        birthDateTime: DateTime.parse(json['birthDateTime'] as String),
        placeName: json['placeName'] as String,
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble(),
        timezoneOffsetHours:
            (json['timezoneOffsetHours'] as num?)?.toDouble() ?? 5.5,
        gender: (json['gender'] as String?) ?? 'Male',
      );
}

class PlanetPosition {
  final String name;
  final String sanskritName;
  final String shortCode;
  final double siderealLongitude; // 0..360
  final int rashiIndex; // 0..11 (0 = Mesha)
  final double degreeInRashi; // 0..30
  final int nakshatraIndex; // 0..26
  final int nakshatraPada; // 1..4
  final int houseNumber; // 1..12 (Whole sign from Lagna)
  final int navamshaRashiIndex; // 0..11 (D-9)
  final bool isRetrograde;
  final String dignity; // Exalted, Own Sign, Friendly, Neutral, Enemy, Debilitated

  const PlanetPosition({
    required this.name,
    required this.sanskritName,
    required this.shortCode,
    required this.siderealLongitude,
    required this.rashiIndex,
    required this.degreeInRashi,
    required this.nakshatraIndex,
    required this.nakshatraPada,
    required this.houseNumber,
    required this.navamshaRashiIndex,
    required this.isRetrograde,
    required this.dignity,
  });

  String get formattedDegree {
    final deg = degreeInRashi.floor();
    final minFloat = (degreeInRashi - deg) * 60;
    final min = minFloat.floor();
    final sec = ((minFloat - min) * 60).floor();
    return '${deg.toString().padLeft(2, '0')}° ${min.toString().padLeft(2, '0')}\' ${sec.toString().padLeft(2, '0')}"';
  }
}

class PanchangInfo {
  final String vaar;
  final String tithi;
  final String paksha;
  final String nakshatra;
  final int nakshatraPada;
  final String yoga;
  final String karana;
  final double ayanamsa;

  const PanchangInfo({
    required this.vaar,
    required this.tithi,
    required this.paksha,
    required this.nakshatra,
    required this.nakshatraPada,
    required this.yoga,
    required this.karana,
    required this.ayanamsa,
  });
}

class AntardashaPeriod {
  final String lord;
  final DateTime startDate;
  final DateTime endDate;

  const AntardashaPeriod({
    required this.lord,
    required this.startDate,
    required this.endDate,
  });

  bool isActiveAt(DateTime date) =>
      !date.isBefore(startDate) && date.isBefore(endDate);
}

class MahadashaPeriod {
  final String lord;
  final double durationYears;
  final DateTime startDate;
  final DateTime endDate;
  final List<AntardashaPeriod> antardashas;

  const MahadashaPeriod({
    required this.lord,
    required this.durationYears,
    required this.startDate,
    required this.endDate,
    required this.antardashas,
  });

  bool isActiveAt(DateTime date) =>
      !date.isBefore(startDate) && date.isBefore(endDate);
}

class YogaOrDoshaItem {
  final String title;
  final String category; // 'Yoga', 'Dosha', 'Transit'
  final bool isPresent;
  final bool isBenefic;
  final String summary;
  final String details;

  const YogaOrDoshaItem({
    required this.title,
    required this.category,
    required this.isPresent,
    required this.isBenefic,
    required this.summary,
    required this.details,
  });
}

class KootaScore {
  final String name;
  final String sanskritDescription;
  final double obtained;
  final double maximum;
  final String boyValue;
  final String girlValue;
  final String remark;

  const KootaScore({
    required this.name,
    required this.sanskritDescription,
    required this.obtained,
    required this.maximum,
    required this.boyValue,
    required this.girlValue,
    required this.remark,
  });
}

class AshtakootaResult {
  final double totalObtained;
  final double totalMaximum;
  final List<KootaScore> kootas;
  final bool boyManglik;
  final bool girlManglik;
  final String verdict;
  final String manglikRemark;

  const AshtakootaResult({
    required this.totalObtained,
    required this.totalMaximum,
    required this.kootas,
    required this.boyManglik,
    required this.girlManglik,
    required this.verdict,
    required this.manglikRemark,
  });
}

class KundaliChartData {
  final BirthProfile profile;
  final double julianDay;
  final double ascendantLongitude;
  final int ascendantRashiIndex;
  final int moonRashiIndex;
  final int moonNakshatraIndex;
  final int moonNakshatraPada;
  final List<PlanetPosition> planets;
  final PanchangInfo panchang;
  final List<MahadashaPeriod> mahadashas;
  final List<YogaOrDoshaItem> yogasAndDoshas;

  const KundaliChartData({
    required this.profile,
    required this.julianDay,
    required this.ascendantLongitude,
    required this.ascendantRashiIndex,
    required this.moonRashiIndex,
    required this.moonNakshatraIndex,
    required this.moonNakshatraPada,
    required this.planets,
    required this.panchang,
    required this.mahadashas,
    required this.yogasAndDoshas,
  });
}
