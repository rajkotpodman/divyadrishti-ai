class RashiInfo {
  final int index; // 0..11
  final String sanskrit;
  final String english;
  final String lord;
  final String element; // Fire, Earth, Air, Water
  final String varna; // Kshatriya, Vaishya, Shudra, Brahmin
  final String vashya; // Chatushpada, Manav, Jalachara, Vanachara, Keeta

  const RashiInfo({
    required this.index,
    required this.sanskrit,
    required this.english,
    required this.lord,
    required this.element,
    required this.varna,
    required this.vashya,
  });
}

class NakshatraInfo {
  final int index; // 0..26
  final String name;
  final String lord;
  final String gana; // Deva, Manushya, Rakshasa
  final String nadi; // Adi, Madhya, Antya
  final String yoni; // Ashwa, Gaja, Mesha, Sarpa, Shwana, Marjara, Mushika, Go, Mahisha, Vyaghra, Mriga, Vanara, Nakula, Simha

  const NakshatraInfo({
    required this.index,
    required this.name,
    required this.lord,
    required this.gana,
    required this.nadi,
    required this.yoni,
  });
}

const List<RashiInfo> kRashis = [
  RashiInfo(index: 0, sanskrit: 'Mesha', english: 'Aries', lord: 'Mars', element: 'Fire', varna: 'Kshatriya', vashya: 'Chatushpada'),
  RashiInfo(index: 1, sanskrit: 'Vrishabha', english: 'Taurus', lord: 'Venus', element: 'Earth', varna: 'Vaishya', vashya: 'Chatushpada'),
  RashiInfo(index: 2, sanskrit: 'Mithuna', english: 'Gemini', lord: 'Mercury', element: 'Air', varna: 'Shudra', vashya: 'Manav'),
  RashiInfo(index: 3, sanskrit: 'Karka', english: 'Cancer', lord: 'Moon', element: 'Water', varna: 'Brahmin', vashya: 'Jalachara'),
  RashiInfo(index: 4, sanskrit: 'Simha', english: 'Leo', lord: 'Sun', element: 'Fire', varna: 'Kshatriya', vashya: 'Vanachara'),
  RashiInfo(index: 5, sanskrit: 'Kanya', english: 'Virgo', lord: 'Mercury', element: 'Earth', varna: 'Vaishya', vashya: 'Manav'),
  RashiInfo(index: 6, sanskrit: 'Tula', english: 'Libra', lord: 'Venus', element: 'Air', varna: 'Shudra', vashya: 'Manav'),
  RashiInfo(index: 7, sanskrit: 'Vrishchika', english: 'Scorpio', lord: 'Mars', element: 'Water', varna: 'Brahmin', vashya: 'Keeta'),
  RashiInfo(index: 8, sanskrit: 'Dhanu', english: 'Sagittarius', lord: 'Jupiter', element: 'Fire', varna: 'Kshatriya', vashya: 'Manav'),
  RashiInfo(index: 9, sanskrit: 'Makara', english: 'Capricorn', lord: 'Saturn', element: 'Earth', varna: 'Vaishya', vashya: 'Chatushpada'),
  RashiInfo(index: 10, sanskrit: 'Kumbha', english: 'Aquarius', lord: 'Saturn', element: 'Air', varna: 'Shudra', vashya: 'Manav'),
  RashiInfo(index: 11, sanskrit: 'Meena', english: 'Pisces', lord: 'Jupiter', element: 'Water', varna: 'Brahmin', vashya: 'Jalachara'),
];

const List<NakshatraInfo> kNakshatras = [
  NakshatraInfo(index: 0, name: 'Ashwini', lord: 'Ketu', gana: 'Deva', nadi: 'Adi', yoni: 'Ashwa'),
  NakshatraInfo(index: 1, name: 'Bharani', lord: 'Venus', gana: 'Manushya', nadi: 'Madhya', yoni: 'Gaja'),
  NakshatraInfo(index: 2, name: 'Krittika', lord: 'Sun', gana: 'Rakshasa', nadi: 'Antya', yoni: 'Mesha'),
  NakshatraInfo(index: 3, name: 'Rohini', lord: 'Moon', gana: 'Manushya', nadi: 'Antya', yoni: 'Sarpa'),
  NakshatraInfo(index: 4, name: 'Mrigashira', lord: 'Mars', gana: 'Deva', nadi: 'Madhya', yoni: 'Sarpa'),
  NakshatraInfo(index: 5, name: 'Ardra', lord: 'Rahu', gana: 'Manushya', nadi: 'Adi', yoni: 'Shwana'),
  NakshatraInfo(index: 6, name: 'Punarvasu', lord: 'Jupiter', gana: 'Deva', nadi: 'Adi', yoni: 'Marjara'),
  NakshatraInfo(index: 7, name: 'Pushya', lord: 'Saturn', gana: 'Deva', nadi: 'Madhya', yoni: 'Mesha'),
  NakshatraInfo(index: 8, name: 'Ashlesha', lord: 'Mercury', gana: 'Rakshasa', nadi: 'Antya', yoni: 'Marjara'),
  NakshatraInfo(index: 9, name: 'Magha', lord: 'Ketu', gana: 'Rakshasa', nadi: 'Antya', yoni: 'Mushika'),
  NakshatraInfo(index: 10, name: 'Purva Phalguni', lord: 'Venus', gana: 'Manushya', nadi: 'Madhya', yoni: 'Mushika'),
  NakshatraInfo(index: 11, name: 'Uttara Phalguni', lord: 'Sun', gana: 'Manushya', nadi: 'Adi', yoni: 'Go'),
  NakshatraInfo(index: 12, name: 'Hasta', lord: 'Moon', gana: 'Deva', nadi: 'Adi', yoni: 'Mahisha'),
  NakshatraInfo(index: 13, name: 'Chitra', lord: 'Mars', gana: 'Rakshasa', nadi: 'Madhya', yoni: 'Vyaghra'),
  NakshatraInfo(index: 14, name: 'Swati', lord: 'Rahu', gana: 'Deva', nadi: 'Antya', yoni: 'Mahisha'),
  NakshatraInfo(index: 15, name: 'Vishakha', lord: 'Jupiter', gana: 'Rakshasa', nadi: 'Antya', yoni: 'Vyaghra'),
  NakshatraInfo(index: 16, name: 'Anuradha', lord: 'Saturn', gana: 'Deva', nadi: 'Madhya', yoni: 'Mriga'),
  NakshatraInfo(index: 17, name: 'Jyeshtha', lord: 'Mercury', gana: 'Rakshasa', nadi: 'Adi', yoni: 'Mriga'),
  NakshatraInfo(index: 18, name: 'Mula', lord: 'Ketu', gana: 'Rakshasa', nadi: 'Adi', yoni: 'Shwana'),
  NakshatraInfo(index: 19, name: 'Purva Ashadha', lord: 'Venus', gana: 'Manushya', nadi: 'Madhya', yoni: 'Vanara'),
  NakshatraInfo(index: 20, name: 'Uttara Ashadha', lord: 'Sun', gana: 'Manushya', nadi: 'Antya', yoni: 'Nakula'),
  NakshatraInfo(index: 21, name: 'Shravana', lord: 'Moon', gana: 'Deva', nadi: 'Antya', yoni: 'Vanara'),
  NakshatraInfo(index: 22, name: 'Dhanishta', lord: 'Mars', gana: 'Rakshasa', nadi: 'Madhya', yoni: 'Simha'),
  NakshatraInfo(index: 23, name: 'Shatabhisha', lord: 'Rahu', gana: 'Rakshasa', nadi: 'Adi', yoni: 'Ashwa'),
  NakshatraInfo(index: 24, name: 'Purva Bhadrapada', lord: 'Jupiter', gana: 'Manushya', nadi: 'Adi', yoni: 'Simha'),
  NakshatraInfo(index: 25, name: 'Uttara Bhadrapada', lord: 'Saturn', gana: 'Manushya', nadi: 'Madhya', yoni: 'Go'),
  NakshatraInfo(index: 26, name: 'Revati', lord: 'Mercury', gana: 'Deva', nadi: 'Antya', yoni: 'Gaja'),
];

const List<String> kVaarNames = [
  'Ravivaar (Sunday)',
  'Somavaar (Monday)',
  'Mangalvaar (Tuesday)',
  'Budhavaar (Wednesday)',
  'Guruvaar (Thursday)',
  'Shukravaar (Friday)',
  'Shanivaar (Saturday)',
];

const List<String> kTithiNames = [
  'Pratipada',
  'Dwitiya',
  'Tritiya',
  'Chaturthi',
  'Panchami',
  'Shashthi',
  'Saptami',
  'Ashtami',
  'Navami',
  'Dashami',
  'Ekadashi',
  'Dwadashi',
  'Trayodashi',
  'Chaturdashi',
  'Purnima',
  'Pratipada',
  'Dwitiya',
  'Tritiya',
  'Chaturthi',
  'Panchami',
  'Shashthi',
  'Saptami',
  'Ashtami',
  'Navami',
  'Dashami',
  'Ekadashi',
  'Dwadashi',
  'Trayodashi',
  'Chaturdashi',
  'Amavasya',
];

const List<String> kYogaNames = [
  'Vishkambha',
  'Priti',
  'Ayushman',
  'Saubhagya',
  'Shobhana',
  'Atiganda',
  'Sukarma',
  'Dhriti',
  'Shoola',
  'Ganda',
  'Vriddhi',
  'Dhruva',
  'Vyaghata',
  'Harshana',
  'Vajra',
  'Siddhi',
  'Vyatipata',
  'Variyan',
  'Parigha',
  'Shiva',
  'Siddha',
  'Sadhya',
  'Shubha',
  'Shukla',
  'Brahma',
  'Indra',
  'Vaidhriti',
];

const List<String> kKaranaNames = [
  'Bava',
  'Balava',
  'Kaulava',
  'Taitila',
  'Gara',
  'Vanija',
  'Vishti',
  'Shakuni',
  'Chatushpada',
  'Naga',
  'Kimstughna',
];

class DashaSpec {
  final String lord;
  final int years;
  const DashaSpec(this.lord, this.years);
}

const List<DashaSpec> kVimshottariOrder = [
  DashaSpec('Ketu', 7),
  DashaSpec('Venus', 20),
  DashaSpec('Sun', 6),
  DashaSpec('Moon', 10),
  DashaSpec('Mars', 7),
  DashaSpec('Rahu', 18),
  DashaSpec('Jupiter', 16),
  DashaSpec('Saturn', 19),
  DashaSpec('Mercury', 17),
];

/// Exaltation Rashi index (0..11) for each planet
const Map<String, int> kExaltationRashi = {
  'Sun': 0, // Mesha
  'Moon': 1, // Vrishabha
  'Mars': 9, // Makara
  'Mercury': 5, // Kanya
  'Jupiter': 3, // Karka
  'Venus': 11, // Meena
  'Saturn': 6, // Tula
  'Rahu': 1, // Vrishabha (traditional)
  'Ketu': 7, // Vrishchika (traditional)
};

/// Debilitation Rashi index (0..11) for each planet
const Map<String, int> kDebilitationRashi = {
  'Sun': 6,
  'Moon': 7,
  'Mars': 3,
  'Mercury': 11,
  'Jupiter': 9,
  'Venus': 5,
  'Saturn': 0,
  'Rahu': 7,
  'Ketu': 1,
};

/// Own signs (Swakshetra) for each planet
const Map<String, List<int>> kOwnRashis = {
  'Sun': [4],
  'Moon': [3],
  'Mars': [0, 7],
  'Mercury': [2, 5],
  'Jupiter': [8, 11],
  'Venus': [1, 6],
  'Saturn': [9, 10],
  'Rahu': [10],
  'Ketu': [7],
};

/// Natural planetary friendships (Naisargika Maitri): 1 = Friend, 0 = Neutral, -1 = Enemy
const Map<String, Map<String, int>> kPlanetaryFriendship = {
  'Sun': {'Sun': 1, 'Moon': 1, 'Mars': 1, 'Mercury': 0, 'Jupiter': 1, 'Venus': -1, 'Saturn': -1},
  'Moon': {'Sun': 1, 'Moon': 1, 'Mars': 0, 'Mercury': 1, 'Jupiter': 0, 'Venus': 0, 'Saturn': 0},
  'Mars': {'Sun': 1, 'Moon': 1, 'Mars': 1, 'Mercury': -1, 'Jupiter': 1, 'Venus': 0, 'Saturn': 0},
  'Mercury': {'Sun': 1, 'Moon': -1, 'Mars': 0, 'Mercury': 1, 'Jupiter': 0, 'Venus': 1, 'Saturn': 0},
  'Jupiter': {'Sun': 1, 'Moon': 1, 'Mars': 1, 'Mercury': -1, 'Jupiter': 1, 'Venus': -1, 'Saturn': 0},
  'Venus': {'Sun': -1, 'Moon': -1, 'Mars': 0, 'Mercury': 1, 'Jupiter': 0, 'Venus': 1, 'Saturn': 1},
  'Saturn': {'Sun': -1, 'Moon': -1, 'Mars': -1, 'Mercury': 1, 'Jupiter': 0, 'Venus': 1, 'Saturn': 1},
};

const Map<String, String> kPlanetSanskrit = {
  'Sun': 'Surya',
  'Moon': 'Chandra',
  'Mars': 'Mangal',
  'Mercury': 'Budha',
  'Jupiter': 'Guru',
  'Venus': 'Shukra',
  'Saturn': 'Shani',
  'Rahu': 'Rahu',
  'Ketu': 'Ketu',
};

const Map<String, String> kPlanetShortCode = {
  'Sun': 'Su',
  'Moon': 'Mo',
  'Mars': 'Ma',
  'Mercury': 'Me',
  'Jupiter': 'Ju',
  'Venus': 'Ve',
  'Saturn': 'Sa',
  'Rahu': 'Ra',
  'Ketu': 'Ke',
};
