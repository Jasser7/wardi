import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wardi/data/models.dart';
import 'package:wardi/data/store.dart';
import 'package:wardi/main.dart';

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
}
