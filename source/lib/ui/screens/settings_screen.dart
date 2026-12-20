import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/prayer_times.dart';
import '../../core/theme.dart';
import '../../data/store.dart';
import '../dialogs.dart';
import '../widgets/common.dart';
import 'onboarding_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.store});

  final WardiStore store;

  @override
  Widget build(BuildContext context) {
    final data = store.data;
    final dark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: Text(
              'الإعدادات',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                children: [
                  const SectionLabel('مدينة مواقيت الصلاة'),
                  Panel(
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'المواقيت بتتحسب فلكيًا بدون نت بطريقة مصر.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                        DropdownButton<String>(
                          value: cityByKey(data.cityKey).key,
                          underline: const SizedBox.shrink(),
                          items: [
                            for (final city in egyptCities)
                              DropdownMenuItem(
                                value: city.key,
                                child: Text(city.label),
                              ),
                          ],
                          onChanged: (value) {
                            if (value != null) store.setCity(value);
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const SectionLabel('هدف الصلاة على النبي'),
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${data.salawatTarget} في اليوم',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'العدّاد بيمشي لحد الرقم ده كل يوم.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final preset in const [100, 200, 300, 500])
                              ChoiceChip(
                                label: Text('$preset'),
                                selected: data.salawatTarget == preset,
                                onSelected: (_) =>
                                    store.setSalawatTarget(preset),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            OutlinedButton(
                              onPressed: () => store.setSalawatTarget(
                                data.salawatTarget - 10,
                              ),
                              child: const Text('− 10'),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton(
                              onPressed: () => store.setSalawatTarget(
                                data.salawatTarget + 10,
                              ),
                              child: const Text('+ 10'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const SectionLabel('الختمة'),
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          data.hasPlan
                              ? '${data.planDays} يوم · ${data.planPages} صفحة'
                              : 'مفيش خطة شغالة',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          data.hasPlan
                              ? 'قرأت ${data.pagesRead} صفحة لحد دلوقتي.'
                              : 'ابدأ ختمة وحدّد كام يوم.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 10),
                        FilledButton(
                          onPressed: () async {
                            final plan = await showPlanDialog(
                              context,
                              initialDays: data.planDays,
                              initialPages: data.planPages,
                            );
                            if (plan != null) {
                              await store.startPlan(
                                days: plan.days,
                                pages: plan.pages,
                              );
                            }
                          },
                          child: Text(
                            data.hasPlan
                                ? 'خطة جديدة من النهاردة'
                                : 'ابدأ ختمة',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const SectionLabel('الشكل'),
                  Panel(
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'الوضع الليلي',
                                style: Theme.of(context).textTheme.bodyLarge,
                              ),
                              Text(
                                'أريح للعين بالليل',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: data.dark,
                          onChanged: (_) => store.toggleDark(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const SectionLabel('بياناتك'),
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'كل حاجة محفوظة على جهازك بس. مفيش حساب ومفيش سيرفر. اعمل نسخة احتياطية قبل تغيير الجهاز أو مسح بيانات المتصفح.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton(
                              onPressed: () async {
                                await Clipboard.setData(
                                  ClipboardData(text: store.exportBackup()),
                                );
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'اتنسخت النسخة الاحتياطية، احفظها في مكان آمن.',
                                      ),
                                    ),
                                  );
                                }
                              },
                              child: const Text('تصدير نسخة احتياطية'),
                            ),
                            OutlinedButton(
                              onPressed: () async {
                                final controller = TextEditingController();
                                final ok = await showDialog<bool>(
                                  context: context,
                                  builder: (dialogContext) => AlertDialog(
                                    title: const Text('استيراد نسخة احتياطية'),
                                    content: TextField(
                                      controller: controller,
                                      maxLines: 8,
                                      decoration: const InputDecoration(
                                        hintText:
                                            'الصق نص النسخة الاحتياطية هنا',
                                      ),
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(dialogContext, false),
                                        child: const Text('إلغاء'),
                                      ),
                                      FilledButton(
                                        onPressed: () =>
                                            Navigator.pop(dialogContext, true),
                                        child: const Text('استيراد'),
                                      ),
                                    ],
                                  ),
                                );
                                if (ok == true) {
                                  final imported = await store.importBackup(
                                    controller.text,
                                  );
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          imported
                                              ? 'تم استيراد النسخة الاحتياطية.'
                                              : 'النص ده مش نسخة احتياطية صحيحة.',
                                        ),
                                      ),
                                    );
                                  }
                                }
                              },
                              child: const Text('استيراد نسخة'),
                            ),
                            OutlinedButton(
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => OnboardingScreen(
                                    store: store,
                                    replay: true,
                                  ),
                                ),
                              ),
                              child: const Text('طريقة الاستخدام'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Palette.red,
                            side: BorderSide(
                              color: dark ? Palette.darkLine : Palette.line,
                            ),
                          ),
                          onPressed: () async {
                            final ok = await showConfirm(
                              context,
                              title: 'مسح كل البيانات؟',
                              body: 'هتتشال الصلوات والقضاء وعدّاد الصلاة على النبي وخطة الختمة. مش هينفع ترجع.',
                              confirmLabel: 'امسح',
                              destructive: true,
                            );
                            if (ok) {
                              await store.resetEverything();
                              if (context.mounted) Navigator.of(context).pop();
                            }
                          },
                          child: const Text('مسح كل البيانات'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'وردي · 1.3.2',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'تطبيق صغير يتابع معاك صلواتك، ورد الصلاة على النبي، وختمة القرآن. بدون نت وبدون حساب.',
                          style: Theme.of(context).textTheme.bodySmall,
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
