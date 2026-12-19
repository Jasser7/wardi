import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../data/models.dart';

/// Asks for a khatma plan: how many days, over how many pages.
Future<({int days, int pages})?> showPlanDialog(
  BuildContext context, {
  int initialDays = 30,
  int initialPages = 604,
}) {
  final daysController = TextEditingController(text: '$initialDays');
  final pagesController = TextEditingController(text: '$initialPages');
  return showDialog<({int days, int pages})>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('خطة الختمة'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('قسّم المصحف على كام يوم، وهو يحسبلك ورد كل يوم لوحده.',
              style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 14),
          TextField(
            controller: daysController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'عدد الأيام'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: pagesController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'عدد الصفحات'),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            children: [
              for (final preset in const [30, 60, 90])
                ActionChip(
                  label: Text('$preset يوم'),
                  onPressed: () => daysController.text = '$preset',
                ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('إلغاء')),
        FilledButton(
          onPressed: () {
            final days = int.tryParse(daysController.text.trim());
            final pages = int.tryParse(pagesController.text.trim());
            if (days == null || pages == null) return;
            Navigator.of(context).pop((
              days: clampPlanDays(days),
              pages: clampPlanPages(pages),
            ));
          },
          child: const Text('ابدأ'),
        ),
      ],
    ),
  );
}

/// Asks for a number of pages to log.
Future<int?> showPagesDialog(BuildContext context, {String title = 'سجّل صفحات', int initial = 1}) {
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
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('إلغاء')),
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
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('إلغاء')),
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
