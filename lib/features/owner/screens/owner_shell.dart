import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/exit_guard.dart';

/// Frame around the 5 owner tabs: Dashboard, Appointments, Services, Offers, More.
class OwnerShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;
  const OwnerShell({super.key, required this.navigationShell});

  @override
  Widget build(BuildContext context) {
    return ExitGuard(navigationShell: navigationShell, child: Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) => navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        ),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: 'Dashboard'),
          NavigationDestination(icon: Icon(Icons.calendar_month_outlined), selectedIcon: Icon(Icons.calendar_month), label: 'Bookings'),
          NavigationDestination(icon: Icon(Icons.content_cut), label: 'Services'),
          NavigationDestination(icon: Icon(Icons.local_offer_outlined), selectedIcon: Icon(Icons.local_offer), label: 'Offers'),
          NavigationDestination(icon: Icon(Icons.more_horiz), label: 'More'),
        ],
      ),
    ));
  }
}
