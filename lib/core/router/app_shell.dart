import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_colors.dart';
import '../widgets/chat_bubble_button.dart';
import 'app_routes.dart';

/// 5 sekmeli alt menü + sağ altta yüzen AI Koç baloncuğu.
class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.navigationShell,
    required this.location,
  });

  final StatefulNavigationShell navigationShell;

  /// Geçerli rota. AI baloncuğu yalnızca sekme ana ekranlarında görünür;
  /// alt sayfalarda (ör. program detayı) alttaki butonlarla çakışmasın.
  final String location;

  static const _tabRoots = {
    AppRoutes.home,
    AppRoutes.workouts,
    AppRoutes.nutrition,
    AppRoutes.progress,
    AppRoutes.profile,
  };

  static const _destinations = [
    NavigationDestination(
      icon: Icon(Icons.home_outlined),
      selectedIcon: Icon(Icons.home_rounded),
      label: 'Ana Sayfa',
    ),
    NavigationDestination(
      icon: Icon(Icons.fitness_center_outlined),
      selectedIcon: Icon(Icons.fitness_center_rounded),
      label: 'Antrenman',
    ),
    NavigationDestination(
      icon: Icon(Icons.restaurant_outlined),
      selectedIcon: Icon(Icons.restaurant_rounded),
      label: 'Beslenme',
    ),
    NavigationDestination(
      icon: Icon(Icons.insights_outlined),
      selectedIcon: Icon(Icons.insights_rounded),
      label: 'İlerleme',
    ),
    NavigationDestination(
      icon: Icon(Icons.person_outline_rounded),
      selectedIcon: Icon(Icons.person_rounded),
      label: 'Profil',
    ),
  ];

  void _onTap(int index) {
    navigationShell.goBranch(
      index,
      // Aktif sekmeye tekrar basılırsa o sekmenin köküne dön.
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      floatingActionButton: _tabRoots.contains(location)
          ? ChatBubbleButton(onPressed: () => context.push(AppRoutes.aiCoach))
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: _onTap,
          destinations: _destinations,
        ),
      ),
    );
  }
}
