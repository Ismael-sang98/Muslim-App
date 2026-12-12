/// One hadith of an edition (GLOSSARY `Hadith`): its integer number in the
/// collection, the sanitised text and the first non-empty grade.
class Hadith {
  const Hadith({required this.number, required this.text, this.grade = ''});

  final int number;
  final String text;
  final String grade;

  @override
  bool operator ==(Object other) =>
      other is Hadith &&
      other.number == number &&
      other.text == text &&
      other.grade == grade;

  @override
  int get hashCode => Object.hash(number, text, grade);
}

/// A chapter ("kitâb") grouping the hadiths numbered [first]…[last].
class HadithSection {
  const HadithSection({
    required this.number,
    required this.name,
    required this.first,
    required this.last,
  });

  final int number;
  final String name;
  final int first;
  final int last;

  bool contains(int hadithNumber) =>
      hadithNumber >= first && hadithNumber <= last;

  @override
  bool operator ==(Object other) =>
      other is HadithSection &&
      other.number == number &&
      other.name == name &&
      other.first == first &&
      other.last == last;

  @override
  int get hashCode => Object.hash(number, name, first, last);
}

/// A collection in one language (GLOSSARY `HadithEdition`), e.g.
/// `tur-bukhari`. Sections are sorted by their first hadith.
class HadithEdition {
  const HadithEdition({
    required this.id,
    required this.collectionName,
    required this.hadiths,
    this.sections = const [],
  });

  /// Edition id of the CDN, e.g. `eng-qudsi`.
  final String id;
  final String collectionName;
  final List<Hadith> hadiths;
  final List<HadithSection> sections;

  /// The chapter containing [hadithNumber], or `null`.
  HadithSection? sectionFor(int hadithNumber) {
    for (final section in sections) {
      if (section.contains(hadithNumber)) return section;
    }
    return null;
  }
}

/// A hadith as one page of the reader, carrying its own edition so a
/// favourite toggled there is saved under that edition (DEF-05, TX-11).
typedef HadithPage = ({String edition, String collectionName, Hadith hadith});

/// A saved hadith (GLOSSARY `HadithFavorite`, docs/04 `hadith_favorites`).
/// It keeps its own [edition] so it reopens in the language it was saved
/// in, whatever the current one (DEF-05).
class HadithFavorite {
  const HadithFavorite({
    required this.edition,
    required this.collectionName,
    required this.number,
    required this.text,
    this.grade = '',
  });

  /// The favourite of the hadith shown by [page].
  factory HadithFavorite.ofPage(HadithPage page) => HadithFavorite(
    edition: page.edition,
    collectionName: page.collectionName,
    number: page.hadith.number,
    text: page.hadith.text,
    grade: page.hadith.grade,
  );

  final String edition;
  final String collectionName;
  final int number;
  final String text;
  final String grade;

  /// Box key: `"{edition}#{number}"`.
  String get key => keyFor(edition, number);

  static String keyFor(String edition, int number) => '$edition#$number';

  Hadith toHadith() => Hadith(number: number, text: text, grade: grade);

  HadithPage toPage() =>
      (edition: edition, collectionName: collectionName, hadith: toHadith());

  Map<String, Object> toJson() => {
    'edition': edition,
    'collectionName': collectionName,
    'number': number,
    'text': text,
    'grade': grade,
  };

  /// `null` when [json] is not a usable favourite.
  static HadithFavorite? fromJson(Object? json) {
    if (json is! Map) return null;
    final edition = json['edition'];
    final number = json['number'];
    final text = json['text'];
    if (edition is! String || edition.isEmpty) return null;
    if (number is! int || text is! String) return null;
    final name = json['collectionName'];
    final grade = json['grade'];
    return HadithFavorite(
      edition: edition,
      collectionName: name is String ? name : '',
      number: number,
      text: text,
      grade: grade is String ? grade : '',
    );
  }

  @override
  bool operator ==(Object other) =>
      other is HadithFavorite &&
      other.edition == edition &&
      other.collectionName == collectionName &&
      other.number == number &&
      other.text == text &&
      other.grade == grade;

  @override
  int get hashCode => Object.hash(edition, collectionName, number, text, grade);
}
