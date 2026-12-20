import 'package:material_ui/material_ui.dart';

import 'core/theme.dart';
import 'data/amiri_font.dart';
import 'data/store.dart';
import 'ui/screens/home_screen.dart';
import 'ui/screens/onboarding_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadAmiriQuranFont();
  final store = WardiStore();
  await store.load();
  runApp(WardiApp(store: store));
}

class WardiApp extends StatelessWidget {
  const WardiApp({super.key, required this.store});

  final WardiStore store;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) => MaterialApp(
        title: 'وردي',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(dark: store.dark),
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, child) => Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        ),
        home: store.data.onboardingSeen
            ? HomeScreen(store: store)
            : OnboardingScreen(store: store),
      ),
    );
  }
}
