import 'dart:convert';

import 'package:flutter/services.dart';

/// Bundled Uthmani Quran text split by the 604 pages of the Madani mushaf.
///
/// Source: AlQuran Cloud `quran-uthmani` edition, fetched once and bundled in
/// `assets/quran/quran_pages.json` so reading works fully offline. The
/// bismillah that the source prefixes to the first ayah of each surah (except
/// Al-Fatiha, where it is ayah 1, and At-Tawba, which has none) is shown by
/// the reader as a separate line under the surah heading instead.
class QuranAyah {
  const QuranAyah({
    required this.surah,
    required this.ayah,
    required this.juz,
    required this.text,
  });

  final int surah;
  final int ayah;
  final int juz;
  final String text;

  bool get startsSurah => ayah == 1;
}

class QuranText {
  const QuranText({required this.surahNames, required this.pages});

  /// Surah number (1..114) -> Arabic name as in the source.
  final Map<int, String> surahNames;

  /// 604 pages, each the ayahs printed on that mushaf page, in order.
  final List<List<QuranAyah>> pages;

  static const totalPages = 604;
  static const bismillah = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ';

  static Future<QuranText>? _cached;

  static Future<QuranText> load() => _cached ??= _load();

  static Future<QuranText> _load() async {
    final raw = await rootBundle.loadString('assets/quran/quran_pages.json');
    return parse(raw);
  }

  static QuranText parse(String raw) {
    final json = jsonDecode(raw) as Map<String, dynamic>;
    final names = <int, String>{
      for (final entry in json['surahs'] as List)
        (entry as List)[0] as int: entry[1] as String,
    };
    final pages = <List<QuranAyah>>[
      for (final page in json['pages'] as List)
        [
          for (final ayah in page as List)
            QuranAyah(
              surah: ayah[0] as int,
              ayah: ayah[1] as int,
              juz: ayah[2] as int,
              text: ayah[3] as String,
            ),
        ],
    ];
    return QuranText(surahNames: names, pages: pages);
  }

  List<QuranAyah> page(int pageNumber) =>
      pages[pageNumber.clamp(1, totalPages) - 1];

  String surahName(int surah) => surahNames[surah] ?? 'سورة $surah';
}
