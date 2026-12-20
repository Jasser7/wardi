import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../data/models.dart';

/// Asks in how many days the user wants to finish the khatma. The number is
/// typed freely — no fixed presets — and the 604 mushaf pages are split
/// over it.
Future<({int days, int pages})?> showPlanDialog(
  BuildContext context, {
  int initialDays = 30,
  int initialPages = 604,
}) {
  final daysController = TextEditingController(text: '$initialDays');
  return showDialog<({int days, int pages})>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) {
        final days = parseArabicNumber(daysController.text);
        final valid = days != null && days >= 1 && days <= 365;
        return AlertDialog(
          title: const Text('خطة الختمة'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'عايز تختم المصحف (604 صفحة) في كام يوم؟ اكتب الرقم اللي يناسبك، وهو يقسّملك الورد كل يوم.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 14),
              TextField(
                controller: daysController,
                keyboardType: TextInputType.number,
                autofocus: true,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'عدد الأيام',
                  hintText: 'مثال: ٤٥',
                ),
              ),
              const SizedBox(height: 10),
              Text(
                valid
                    ? 'وردك هيبقى حوالي ${(604 / days).ceil()} صفحة في اليوم.'
                    : 'اكتب رقم من ١ ل٣٦٥ يوم.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: valid
                  ? () =>
                        Navigator.of(context)
                            .pop((days: clampPlanDays(days), pages: 604))
                  : null,
              child: const Text('ابدأ'),
            ),
          ],
        );
      },
    ),
  );
}

/// Parses a number typed with Western or Arabic-Indic digits.
int? parseArabicNumber(String raw) {
  final western = raw.trim().replaceAllMapped(
    RegExp(r'[٠-٩۰-۹]'),
    (m) => '${'٠١٢٣٤٥٦٧٨٩۰۱۲۳۴۵۶۷۸۹'.indexOf(m.group(0)!) % 10}',
  );
  return int.tryParse(western);
}

/// Asks for a number of pages to log.
Future<int?> showPagesDialog(
  BuildContext context, {
  String title = 'سجّل صفحات',
  int initial = 1,
}) {
  final controller = TextEditingController(text: '$initial');
  return showDialog<int>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        autofocus: true,
        decoration: const InputDecoration(labelText: 'عدد الصفحات'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          onPressed: () {
            final value = int.tryParse(controller.text.trim());
            if (value == null) return;
            Navigator.of(context).pop(value.clamp(1, 604));
          },
          child: const Text('سجّل'),
        ),
      ],
    ),
  );
}

/// A yes/no question with a red confirm button when the action is destructive.
Future<bool> showConfirm(
  BuildContext context, {
  required String title,
  required String body,
  String confirmLabel = 'تمام',
  bool destructive = false,
}) async {
  final answer = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(backgroundColor: Palette.red)
              : null,
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return answer ?? false;
}
