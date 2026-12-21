import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wardi/core/prayer_times.dart';
import 'package:wardi/data/models.dart';
import 'package:wardi/data/store.dart';
import 'package:wardi/main.dart';
import 'package:wardi/ui/screens/today_screen.dart';
import 'package:wardi/ui/widgets/common.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final today = DateTime(2026, 12, 19, 5, 30);

  Future<WardiStore> pumpApp(WidgetTester tester) async {
    // A tall viewport so every panel on a screen is built and tappable.
    tester.view.physicalSize = const Size(1000, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final store = WardiStore();
    await store.load(now: today);
    store.data.onboardingSeen = true;
    await tester.pumpWidget(WardiApp(store: store));
    await tester.pumpAndSettle();
    return store;
  }

  testWidgets('the first screen lists the five prayers and the date', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.text('السبت 19 ديسمبر 2026'), findsOneWidget);
    for (final prayer in allPrayers) {
      expect(find.text(prayer.label), findsWidgets);
    }
    expect(find.text('فاضل 5 صلوات النهاردة.'), findsOneWidget);
  });

  testWidgets('tapping a prayer records it on time', (tester) async {
    final store = await pumpApp(tester);
    await tester.tap(find.text('في وقتها').first);
    await tester.pumpAndSettle();
    expect(store.data.stateOn(store.todayKey, Prayer.fajr), PrayerState.onTime);
    expect(find.text('فاضل 4 صلوات النهاردة.'), findsOneWidget);
  });

  testWidgets('the salawat counter takes quick additions', (tester) async {
    final store = await pumpApp(tester);
    await tester.tap(find.text('+25').first);
    await tester.pumpAndSettle();
    expect(store.data.salawatOn(store.todayKey), 25);
    expect(find.text('فاضل 175'), findsOneWidget);
  });

  testWidgets('the khatma can be started from today', (tester) async {
    final store = await pumpApp(tester);
    await tester.tap(find.text('ابدأ ختمة'));
    await tester.pumpAndSettle();
    expect(find.text('خطة الختمة'), findsOneWidget);
    await tester.tap(find.text('ابدأ'));
    await tester.pumpAndSettle();
    expect(store.data.hasPlan, isTrue);
    expect(store.data.planDays, 30);
    expect(find.textContaining('ورد النهاردة 21 صفحة'), findsWidgets);
  });

  testWidgets('the qada tab shows a clean slate on a fresh install', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('القضاء'));
    await tester.pumpAndSettle();
    expect(find.text('مفيش قضاء عليك'), findsOneWidget);
  });

  testWidgets('the stats tab shows the month grid', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('إحصائيات'));
    await tester.pumpAndSettle();
    expect(find.text('آخر ٣٠ يوم'), findsOneWidget);
    expect(find.text('الالتزام بالصلوات — آخر ٣٠ يوم'), findsOneWidget);
  });

  testWidgets('settings change the salawat target', (tester) async {
    final store = await pumpApp(tester);
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('300'));
    await tester.pumpAndSettle();
    expect(store.data.salawatTarget, 300);
  });

  testWidgets('first run shows labelled examples then starts from zero', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final store = WardiStore();
    await store.load(now: today);
    await tester.pumpWidget(WardiApp(store: store));
    await tester.pumpAndSettle();
    expect(find.text('طريقة الاستخدام'), findsOneWidget);
    expect(find.text('مثال — مش بياناتك'), findsOneWidget);
    await tester.tap(find.text('تخطي'));
    await tester.pumpAndSettle();
    expect(store.data.onboardingSeen, isTrue);
    expect(store.data.prayers, isEmpty);
    expect(find.text('فاضل 5 صلوات النهاردة.'), findsOneWidget);
  });

  testWidgets('salawat overflow is labelled beyond the target', (tester) async {
    final store = await pumpApp(tester);
    await store.addSalawat(700);
    await tester.pumpAndSettle();
    expect(find.text('700'), findsOneWidget);
    expect(find.text('الهدف 200 ✓'), findsOneWidget);
    expect(find.textContaining('عدّيت هدفك بـ500'), findsOneWidget);
  });

  testWidgets('onboarding title uses bundled font family', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = WardiStore();
    await store.load(now: today);
    await tester.pumpWidget(WardiApp(store: store));
    await tester.pumpAndSettle();
    final title = tester.widget<Text>(find.text('سجّل صلواتك'));
    expect(title.style?.fontFamily, 'PlexArabic');
  });

  testWidgets('khatma days are typed freely, wird shows real pages', (
    tester,
  ) async {
    final store = await pumpApp(tester);
    await tester.tap(find.text('ابدأ ختمة'));
    await tester.pumpAndSettle();
    expect(find.text('30 يوم'), findsNothing);
    expect(find.text('60 يوم'), findsNothing);
    await tester.enterText(find.byType(TextField), '٤٥');
    await tester.pumpAndSettle();
    expect(find.textContaining('14 صفحة في اليوم'), findsOneWidget);
    await tester.tap(find.text('ابدأ'));
    await tester.pumpAndSettle();
    expect(store.data.planDays, 45);
    expect(
      find.textContaining('ورد النهاردة من صفحة 1 لصفحة 14'),
      findsWidgets,
    );
    await tester.tap(find.text('اقرأ ورد النهاردة'));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pump();
    expect(find.textContaining('المصحف · صفحة ١'), findsOneWidget);
    expect(find.textContaining('ٱلْفَاتِحَةِ'), findsWidgets);
    await tester.tap(find.text('خلصت الصفحة دي'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(store.data.pagesRead, 1);
    expect(find.textContaining('المصحف · صفحة ٢'), findsOneWidget);
  });

  testWidgets('challenges tab shows fajr and mosque challenges', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('التحديات'));
    await tester.pumpAndSettle();
    expect(find.text('تحدي الفجر ٣٠ يوم'), findsOneWidget);
    expect(find.text('تحدي الصلاة في الجامع ٣٠ يوم'), findsOneWidget);
  });

  testWidgets('a prayer whose time has not come cannot be recorded', (
    tester,
  ) async {
    final store = await pumpApp(tester);
    // 05:30 is after fajr and well before isha.
    final onTime = find.widgetWithText(StateChip, 'في وقتها');
    final madeUp = find.widgetWithText(StateChip, 'قضاء');
    expect(onTime, findsNWidgets(allPrayers.length));
    // A locked chip still takes the tap, so it can say why it is out of reach,
    // but tapping it records nothing.
    expect(tester.widget<StateChip>(onTime.at(4)).locked, isTrue);
    expect(tester.widget<StateChip>(madeUp.at(4)).locked, isTrue);
    await tester.tap(onTime.at(4));
    await tester.pumpAndSettle();
    expect(find.textContaining('لسه ما جاش وقت العشاء'), findsOneWidget);
    await tester.tap(madeUp.at(4));
    await tester.pumpAndSettle();
    expect(store.data.stateOn(store.todayKey, Prayer.isha), isNull);
    expect(store.data.prayers, isEmpty);
  });

  testWidgets('a prayer row keeps the name and time on one line', (
    tester,
  ) async {
    final store = await pumpApp(tester);
    final name = tester.getCenter(find.text('الفجر'));
    final time = tester.getCenter(
      find.text(formatTime(store.prayerTimes.startOf(Prayer.fajr))),
    );
    final buttons = tester.getCenter(
      find.widgetWithText(StateChip, 'في وقتها').first,
    );
    expect((name.dy - time.dy).abs(), lessThan(2));
    expect(buttons.dy, greaterThan(name.dy + 10));
    expect(buttons.dy, greaterThan(time.dy + 10));
  });

  testWidgets('the city sits on its own line above the next prayer', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.byIcon(Icons.place_outlined), findsOneWidget);
    final city = tester.getCenter(find.text('القاهرة'));
    final next = tester.getCenter(find.textContaining('دلوقتي ·'));
    expect(city.dy, lessThan(next.dy));
  });

  testWidgets('the empty streak pill is spelled سلسلة', (tester) async {
    await pumpApp(tester);
    expect(find.text('ابدأ سلسلة'), findsOneWidget);
  });

  testWidgets('the date is written in both calendars', (tester) async {
    await pumpApp(tester);
    expect(find.text('السبت 19 ديسمبر 2026'), findsOneWidget);
    expect(find.text('10 رجب 1448 هـ'), findsOneWidget);
  });

  testWidgets('the salawat target is written once', (tester) async {
    await pumpApp(tester);
    expect(find.text('فاضل 200'), findsOneWidget);
    expect(find.text('من 200'), findsNothing);
  });

  testWidgets('the khatma card stays slim until a plan starts', (tester) async {
    final store = await pumpApp(tester);
    final card = find.byKey(const Key('khatma-card'));
    final slim = tester.getSize(card).height;
    expect(slim, lessThan(110));
    expect(find.text('افتح المصحف'), findsNothing);
    await tester.tap(find.text('ابدأ ختمة'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ابدأ'));
    await tester.pumpAndSettle();
    expect(store.data.hasPlan, isTrue);
    expect(tester.getSize(card).height, greaterThan(slim + 80));
  });

  testWidgets('the app bar icons keep their labels', (tester) async {
    await pumpApp(tester);
    expect(find.byTooltip('الإعدادات'), findsOneWidget);
    expect(find.byTooltip('ليلي'), findsOneWidget);
  });

  testWidgets('the counter buttons sit in two even rows', (tester) async {
    await pumpApp(tester);
    const top = ['+1', '+10', '+25', '+50'];
    const bottom = ['+100', '−1', 'تراجع', 'تصفير'];
    Rect button(String label) => tester.getRect(
      find.ancestor(of: find.text(label), matching: find.byType(InkWell)).first,
    );
    final rects = {
      for (final label in [...top, ...bottom]) label: button(label),
    };
    // Every button of a row shares one line.
    for (final row in [top, bottom]) {
      final y = rects[row.first]!.center.dy;
      for (final label in row) {
        expect(rects[label]!.center.dy, closeTo(y, 0.5), reason: label);
        expect(rects[label]!.width, closeTo(rects[row.first]!.width, 0.5));
      }
    }
    // The two rows are separate lines, and nothing is left on a row alone.
    expect(rects['+1']!.center.dy, isNot(closeTo(rects['+100']!.center.dy, 1)));
    expect(rects['تراجع']!.center.dy, closeTo(rects['تصفير']!.center.dy, 0.5));
  });

  testWidgets('a locked prayer says why when it is tapped', (tester) async {
    await pumpApp(tester);
    expect(find.byIcon(Icons.lock_outline), findsWidgets);
    // At 5:30 in the morning the last prayer of the day has not come yet.
    await tester.tap(find.text('قضاء').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('لسه ما جاش وقت العشاء'), findsOneWidget);
  });

  testWidgets('the times card keeps one short line under the next prayer', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.textContaining('الشروق'), findsOneWidget);
    expect(find.textContaining('حساب فلكي بدون نت · طريقة مصر'), findsNothing);
  });

  testWidgets('the today list leaves room for the navigation bar', (
    tester,
  ) async {
    await pumpApp(tester);
    final list = tester.widget<ListView>(
      find.descendant(
        of: find.byType(TodayScreen),
        matching: find.byType(ListView),
      ),
    );
    final padding = list.padding as EdgeInsets;
    expect(padding.bottom, greaterThanOrEqualTo(40));
  });
}
