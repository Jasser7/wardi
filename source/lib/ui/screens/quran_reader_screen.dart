import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../data/quran_text.dart';
import '../../data/store.dart';

String arabicDigits(int value) => '$value'.replaceAllMapped(
  RegExp(r'\d'),
  (m) => '٠١٢٣٤٥٦٧٨٩'[int.parse(m.group(0)!)],
);

/// Reads the mushaf page by page (604 pages, Uthmani script, bundled text).
/// Marking a page as read advances the khatma plan to that page.
class QuranReaderScreen extends StatefulWidget {
  const QuranReaderScreen({super.key, required this.store, this.initialPage});

  final WardiStore store;

  /// Defaults to the next unread page of the running plan, else page 1.
  final int? initialPage;

  @override
  State<QuranReaderScreen> createState() => _QuranReaderScreenState();
}

class _QuranReaderScreenState extends State<QuranReaderScreen> {
  late int _page;
  double _fontSize = 26;

  @override
  void initState() {
    super.initState();
    final next = widget.store.data.pagesRead + 1;
    _page = (widget.initialPage ?? next).clamp(1, QuranText.totalPages);
  }

  void _go(int page) =>
      setState(() => _page = page.clamp(1, QuranText.totalPages));

  Future<void> _jump() async {
    final controller = TextEditingController(text: '$_page');
    final page = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('روح لصفحة'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'رقم الصفحة (١–٦٠٤)'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () {
              final value = int.tryParse(
                controller.text.trim().replaceAllMapped(
                  RegExp(r'[٠-٩]'),
                  (m) => '${'٠١٢٣٤٥٦٧٨٩'.indexOf(m.group(0)!)}',
                ),
              );
              if (value != null) Navigator.of(context).pop(value);
            },
            child: const Text('روح'),
          ),
        ],
      ),
    );
    if (page != null) _go(page);
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final read = store.data.pagesRead;
        final hasPlan = store.data.hasPlan;
        final pageRead = hasPlan && _page <= read;
        return Scaffold(
          appBar: AppBar(
            title: Text(
              'المصحف · صفحة ${arabicDigits(_page)}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            actions: [
              IconButton(
                tooltip: 'تصغير الخط',
                onPressed: () =>
                    setState(() => _fontSize = (_fontSize - 2).clamp(18, 40)),
                icon: const Text('A−', style: TextStyle(fontSize: 17)),
              ),
              IconButton(
                tooltip: 'تكبير الخط',
                onPressed: () =>
                    setState(() => _fontSize = (_fontSize + 2).clamp(18, 40)),
                icon: const Text('A+', style: TextStyle(fontSize: 17)),
              ),
              IconButton(
                tooltip: 'روح لصفحة',
                onPressed: _jump,
                icon: const Icon(Icons.menu_book_outlined, size: 21),
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                children: [
                  Expanded(
                    child: FutureBuilder<QuranText>(
                      future: QuranText.load(),
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return const Center(
                            child: Text('حصلت مشكلة في تحميل نص المصحف.'),
                          );
                        }
                        if (!snapshot.hasData) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        return _PageBody(
                          quran: snapshot.data!,
                          page: _page,
                          fontSize: _fontSize,
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _page > 1
                                    ? () => _go(_page - 1)
                                    : null,
                                icon: const Text('›',
                                    style: TextStyle(fontSize: 20)),
                                label: const Text('الصفحة اللي قبلها'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _page < QuranText.totalPages
                                    ? () => _go(_page + 1)
                                    : null,
                                icon: const Text('‹',
                                    style: TextStyle(fontSize: 20)),
                                label: const Text('الصفحة اللي بعدها'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: !hasPlan || pageRead
                                ? null
                                : () async {
                                    await store.markPageRead(_page);
                                    if (_page < QuranText.totalPages) {
                                      _go(_page + 1);
                                    }
                                  },
                            icon: Icon(
                              pageRead
                                  ? Icons.check_circle_outline
                                  : Icons.menu_book_outlined,
                              size: 18,
                            ),
                            label: Text(
                              !hasPlan
                                  ? 'ابدأ ختمة عشان تسجّل قراءتك'
                                  : pageRead
                                  ? 'الصفحة دي مقروءة في خطتك ✓'
                                  : _page == read + 1
                                  ? 'خلصت الصفحة دي'
                                  : 'علّم لحد الصفحة دي كمقروء',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _PageBody extends StatelessWidget {
  const _PageBody({
    required this.quran,
    required this.page,
    required this.fontSize,
  });

  final QuranText quran;
  final int page;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final ayahs = quran.page(page);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ink = dark ? Palette.darkInk : Palette.ink;
    final spans = <InlineSpan>[];
    for (final ayah in ayahs) {
      if (ayah.startsSurah) {
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Container(
              width: double.infinity,
              margin: const EdgeInsets.symmetric(vertical: 10),
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: dark
                    ? Palette.brand.withValues(alpha: 0.18)
                    : Palette.brandSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                quran.surahName(ayah.surah),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'AmiriQuran',
                  fontSize: fontSize * 0.95,
                  color: Palette.brand,
                ),
              ),
            ),
          ),
        );
        if (ayah.surah != 1 && ayah.surah != 9) {
          spans.add(
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: SizedBox(
                width: double.infinity,
                child: Text(
                  QuranText.bismillah,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'AmiriQuran',
                    fontSize: fontSize,
                    height: 1.9,
                    color: ink,
                  ),
                ),
              ),
            ),
          );
        }
      }
      spans.add(
        TextSpan(
          text: '${ayah.text} ',
          style: TextStyle(
            fontFamily: 'AmiriQuran',
            fontSize: fontSize,
            height: 2.0,
            color: ink,
          ),
        ),
      );
      spans.add(
        TextSpan(
          text: '﴿${arabicDigits(ayah.ayah)}﴾ ',
          style: TextStyle(
            fontFamily: 'AmiriQuran',
            fontSize: fontSize * 0.8,
            height: 2.0,
            color: Palette.gold,
          ),
        ),
      );
    }
    return ListView(
      key: ValueKey(page),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      children: [
        Row(
          children: [
            Text(
              'الجزء ${arabicDigits(ayahs.first.juz)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const Spacer(),
            Text(
              quran.surahName(ayahs.first.surah),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        const SizedBox(height: 10),
        Directionality(
          textDirection: TextDirection.rtl,
          child: RichText(
            textAlign: TextAlign.justify,
            text: TextSpan(children: spans),
          ),
        ),
        const SizedBox(height: 18),
        Center(
          child: Text(
            '— ${arabicDigits(page)} —',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}
