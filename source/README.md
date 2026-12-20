# وردي — Daily Worship Tracker

An Arabic, right-to-left Flutter app for keeping a daily worship routine: the five
prayers, the prayers you owe (قضاء), a salawat counter toward a daily target, and a
Quran khatma plan that redistributes itself when you fall behind.

Everything lives on the device. No account, no backend, no network calls.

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
  silently leaving the plan behind. Progress is tracked per day, so the history
  survives a reload.
- **A month at a glance.** A 30-day grid shaded by how many prayers were recorded,
  a seven-day salawat chart, and an on-time rate per prayer.
- **Streaks.** Consecutive complete days (all five prayers recorded) and consecutive
  days that met the salawat target. An unfinished today does not break a streak.

## How the numbers are worked out

- A day is a `YYYY-MM-DD` key. Day arithmetic runs in UTC, so a daylight-saving
  switch can never turn a day into 23 or 25 hours.
- A day is **complete** when all five prayers are recorded, whether on time or made
  up. On-time counts are separate from that.
- **Qada debt** counts past days only (today is not over), from the first day the
  app was used, up to 120 days back.
- **Today's khatma portion** is `ceil(pages left / days left including today)`,
  minus whatever was already read today. `pages left` is the whole plan's remainder,
  which is why falling behind raises the portion.
- The plan's **expected** page count is `ceil(total × days elapsed / total days)`;
  the difference from what was read is the behind/ahead figure.

## Screens

| Tab | What is there |
| --- | --- |
| النهاردة | Date, streak chips, the five prayers, the salawat ring, today's Quran portion |
| الختمة | Progress ring, today's portion, a seven-day reading chart, plan details |
| القضاء | Total owed, then each past day with its missing prayers |
| إحصائيات | Totals, the 30-day grid, the salawat chart, on-time rates |
| الإعدادات | Salawat target, khatma plan, dark mode, erase all data |

## Running it

```bash
flutter pub get
flutter test
flutter run -d chrome
```

A production web build:

```bash
flutter build web --release --base-href /wardi/ --no-web-resources-cdn
```

## Project layout

```
lib/
  core/
    dates.dart     day keys, Arabic dates, UTC-safe day arithmetic
    theme.dart     palette and Material theme, light and dark
    worship.dart   streaks, qada debt, khatma arithmetic, statistics (pure)
  data/
    models.dart    prayers, prayer states, the stored document
    store.dart     load, mutate, save to shared_preferences
  ui/
    dialogs.dart   plan, pages and confirm dialogs
    widgets/       panels, chips, ring, bar strip, heat grid
    screens/       today, khatma, qada, stats, settings
test/
  worship_test.dart  the rules: streaks, debt, plan arithmetic, storage shape
  store_test.dart    saving, reloading, corrupt data, clamping
  widget_test.dart   the real screens: recording a prayer, the counter, the plan
```

## Privacy

No analytics, no accounts, no personal data. The app writes one JSON document to
`shared_preferences` on the device and reads nothing else.

## License

MIT — see [LICENSE](LICENSE).
