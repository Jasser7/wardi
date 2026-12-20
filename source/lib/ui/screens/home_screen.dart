import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../data/store.dart';
import 'challenges_screen.dart';
import 'qada_screen.dart';
import 'quran_screen.dart';
import 'settings_screen.dart';
import 'stats_screen.dart';
import 'today_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.store});

  final WardiStore store;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.store.liveClock) {
      _timer = Timer.periodic(
        const Duration(seconds: 30),
        (_) => widget.store.refreshToday(),
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  static const _titles = ['وردي', 'الختمة', 'التحديات', 'القضاء', 'إحصائيات'];

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: Text(
              _titles[_index],
              style: Theme.of(context).textTheme.titleLarge,
            ),
            actions: [
              IconButton(
                tooltip: store.dark ? 'نهاري' : 'ليلي',
                onPressed: store.toggleDark,
                icon: Icon(
                  store.dark
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined,
                  size: 21,
                ),
              ),
              IconButton(
                tooltip: 'الإعدادات',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => SettingsScreen(store: store),
                  ),
                ),
                icon: const Icon(Icons.settings_outlined, size: 21),
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: SafeArea(
            top: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: IndexedStack(
                  index: _index,
                  children: [
                    TodayScreen(store: store),
                    QuranScreen(store: store),
                    ChallengesScreen(store: store),
                    QadaScreen(store: store),
                    StatsScreen(store: store),
                  ],
                ),
              ),
            ),
          ),
          bottomNavigationBar: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: NavigationBar(
                selectedIndex: _index,
                onDestinationSelected: (value) =>
                    setState(() => _index = value),
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.today_outlined),
                    selectedIcon: Icon(Icons.today),
                    label: 'النهاردة',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.menu_book_outlined),
                    selectedIcon: Icon(Icons.menu_book),
                    label: 'الختمة',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.local_fire_department_outlined),
                    selectedIcon: Icon(Icons.local_fire_department_outlined),
                    label: 'التحديات',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.history_outlined),
                    selectedIcon: Icon(Icons.history),
                    label: 'القضاء',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.insights_outlined),
                    selectedIcon: Icon(Icons.insights),
                    label: 'إحصائيات',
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
