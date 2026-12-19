import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../data/store.dart';
import '../widgets/common.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.store, this.replay = false});
  final WardiStore store;
  final bool replay;
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;
  static const _pages = [
    (
      Icons.mosque_outlined,
      'سجّل صلواتك',
      'كل صلاة ليها زرارين: «في وقتها» أو «قضاء». دوس تاني على نفس الزرار لو عايز تلغي التسجيل، وأيقونة الجامع لو صليتها في الجامع.',
    ),
    (
      Icons.favorite_outline,
      'ورد الصلاة على النبي',
      'زوّد بالعداد +1 أو الأزرار السريعة، ولو دوست غلط فيه «تراجع». الهدف اليومي تقدر تغيّره من الإعدادات.',
    ),
    (
      Icons.menu_book_outlined,
      'ختمة على قدّك',
      'اختار عدد الأيام، ووردي يقسّم الصفحات ويحسب ورد كل يوم. ورد النهاردة مش متأخر طول ما اليوم لسه شغال.',
    ),
    (
      Icons.local_fire_department_outlined,
      'تحديات ٣٠ يوم',
      'تحدي الفجر في وقتها، وتحدي صلاة في الجامع كل يوم. سلسلة وشارات تشجيع عند ٧ و١٤ و٢١ و٣٠ يوم.',
    ),
    (
      Icons.insights_outlined,
      'قضاء وإحصائيات ونسخة احتياطية',
      'القضاء بيتحسب من أول استخدام، والإحصائيات بتميّز أيام قبل أول استخدام. من الإعدادات تقدر تصدّر نسخة احتياطية وتستوردها.',
    ),
  ];

  Future<void> _finish() async {
    if (widget.replay) {
      if (mounted) Navigator.of(context).pop();
    } else {
      await widget.store.finishOnboarding();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('طريقة الاستخدام'),
        actions: [TextButton(onPressed: _finish, child: const Text('تخطي'))],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            children: [
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _pages.length,
                  onPageChanged: (v) => setState(() => _page = v),
                  itemBuilder: (context, i) {
                    final page = _pages[i];
                    return ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        const Pill(
                          text: 'مثال — مش بياناتك',
                          color: Palette.gold,
                          icon: Icons.check_circle_outline,
                        ),
                        const SizedBox(height: 24),
                        Icon(page.$1, size: 72, color: Palette.brand),
                        const SizedBox(height: 20),
                        Text(
                          page.$2,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          page.$3,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                        const SizedBox(height: 24),
                        Panel(
                          child: Text(
                            i == 0
                                ? 'مثال: الفجر — في وقتها ✓ · في الجامع ✓'
                                : i == 1
                                ? 'مثال: ١٢٥ من ٢٠٠ · فاضل ٧٥'
                                : i == 2
                                ? 'مثال: ورد النهاردة ٢١ صفحة · على الخطة'
                                : i == 3
                                ? 'مثال: سلسلة ٧ أيام · شارة الأسبوع الأول'
                                : 'مثال: آخر ٣٠ يوم من أول استخدامك بس',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _pages.length; i++)
                    Container(
                      width: 8,
                      height: 8,
                      margin: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i == _page ? Palette.brand : Palette.line,
                      ),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    if (_page > 0)
                      OutlinedButton(
                        onPressed: () => _controller.previousPage(
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeOut,
                        ),
                        child: const Text('السابق'),
                      ),
                    const Spacer(),
                    FilledButton(
                      onPressed: _page == _pages.length - 1
                          ? _finish
                          : () => _controller.nextPage(
                              duration: const Duration(milliseconds: 250),
                              curve: Curves.easeOut,
                            ),
                      child: Text(
                        _page == _pages.length - 1 ? 'ابدأ من الصفر' : 'التالي',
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
  }
}
