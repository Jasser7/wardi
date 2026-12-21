# وردي — Daily Worship Tracker

An Arabic, right-to-left Flutter app for keeping a daily worship routine: the five
prayers, the prayers you owe (قضاء), a salawat counter toward a daily target, and a
Quran khatma plan that redistributes itself when you fall behind.

**Live demo:** https://jasser7.github.io/wardi/

Everything lives on the device. No account, no backend, no network calls.

## Screenshots

> Screenshots are illustrative examples with sample data, not a new user's empty first run.
> الصور توضيحية ببيانات مثال، وليست بيانات مستخدم جديد.

| النهاردة | الختمة | القضاء | إحصائيات |
| --- | --- | --- | --- |
| ![النهاردة](source/screenshots/02-tab0.png) | ![الختمة](source/screenshots/03-tab1.png) | ![القضاء](source/screenshots/04-tab2.png) | ![إحصائيات](source/screenshots/05-tab3.png) |

## What it does

- **The five prayers, three states.** Each prayer can be marked as prayed on time,
  made up later (قضاء), or left unrecorded. Tapping the same chip again clears it.
- **A qada list that counts itself.** Any past day with a prayer that was never
  recorded shows up in the القضاء tab. Marking one as made up takes it off the list,
  so the debt is always the real number.
- **A salawat counter with a target.** The daily target defaults to 200 and can be
  changed in settings. Quick buttons add 10, 25, 50 or 100 at a time; a ring shows
  how far through the day's target you are.
- **A khatma plan that catches up.** Give the plan a number of days and pages
  (604 by default). The app works out today's portion from what is actually left
  divided by the days remaining, so a missed day raises today's portion instead of
  silently leaving the plan behind.
- **A month at a glance.** A 30-day grid shaded by how many prayers were recorded,
  a seven-day salawat chart, and an on-time rate per prayer.
- **30-day challenges.** Fajr on time and at least one mosque prayer daily, with streaks, encouragement and 7/14/21/30-day badges.
- **First-run guide.** Five labelled example pages («مثال — مش بياناتك»), then the real app starts from zero.
- **Undo and backup.** Undo the last salawat/pages addition; export/import a JSON backup from Settings.
- **Streaks.** Consecutive complete days (all five prayers recorded) and consecutive
  days that met the salawat target. An unfinished today does not break a streak.

## Tech stack

- Flutter / Dart, Arabic RTL interface, light and dark mode
- Local persistence with `shared_preferences` — one JSON document on the device
- No backend, no account, no analytics

## Running it

The Flutter source lives in [`source/`](source/); the repository root holds the
published web build served by GitHub Pages.

```bash
cd source
flutter pub get
flutter test
flutter run -d chrome
```

## License

MIT — see [LICENSE](LICENSE).


## بالعربي

وردي تطبيق عربي لمتابعة الصلوات الخمس والقضاء وورد الصلاة على النبي وخطة ختمة القرآن،
مع صفحات طريقة استخدام في أول تشغيل وتحديات ٣٠ يوم للفجر والصلاة في الجامع.
البيانات محفوظة على الجهاز فقط، ويمكن تصدير نسخة احتياطية واستيرادها من الإعدادات.

## ملاحظة عن بناء الويب / Web build note

جذر المستودع هو **ناتج** `flutter build web` اللي GitHub Pages بيخدمه، والمصدر في [`source/`](source/).
أي تعديل يدوي في `index.html` أو `manifest.json` أو `og.jpg` في الجذر لازم يتعمل كمان في `source/web/`، وإلا أول rebuild هيمسحه.

The repository root is the **build output** served by GitHub Pages; the source lives in [`source/`](source/). Any manual edit to `index.html`, `manifest.json` or `og.jpg` at the root must also be made in `source/web/`, or the next build will overwrite it.
