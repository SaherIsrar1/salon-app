import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/appointments/viewmodels/appointments_view_model.dart';
import 'features/auth/viewmodels/auth_view_model.dart';
import 'features/blocked_time/viewmodels/blocked_time_view_model.dart';
import 'features/booking/viewmodels/booking_view_model.dart';
import 'features/gallery/viewmodels/gallery_view_model.dart';
import 'features/staff/viewmodels/staff_view_model.dart';
import 'features/wellness/viewmodels/wellness_view_model.dart';
import 'features/chat/viewmodels/chat_view_model.dart';
import 'features/leave/viewmodels/leave_view_model.dart';
import 'features/deals/viewmodels/offers_view_model.dart';
import 'features/notifications/viewmodels/notifications_view_model.dart';
import 'features/reviews/viewmodels/reviews_view_model.dart';
import 'features/salon_settings/viewmodels/salon_settings_view_model.dart';
import 'features/services/viewmodels/services_view_model.dart';

/// Root of the app.
/// 1) MultiProvider creates every view model ONCE so all screens share them.
///    "ProxyProvider" ones watch the signed-in person: when someone signs in or out they
///    reload (or clear) their data, so one person never sees another person's data.
/// 2) MaterialApp.router applies the theme and hands navigation to GoRouter.
class MomentsSalonApp extends StatelessWidget {
  const MomentsSalonApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthViewModel()),
        ChangeNotifierProvider(create: (_) => SalonSettingsViewModel()),
        ChangeNotifierProxyProvider<AuthViewModel, ServicesViewModel>(
          lazy: false, // load data as soon as someone signs in, not only when a screen asks for it
          create: (_) => ServicesViewModel(),
          update: (_, auth, vm) => vm!..bindUser(auth.userId),
        ),
        ChangeNotifierProxyProvider<AuthViewModel, OffersViewModel>(
          lazy: false, // load data as soon as someone signs in, not only when a screen asks for it
          create: (_) => OffersViewModel(),
          update: (_, auth, vm) => vm!..bindUser(auth.userId),
        ),
        ChangeNotifierProxyProvider<AuthViewModel, AppointmentsViewModel>(
          lazy: false, // load data as soon as someone signs in, not only when a screen asks for it
          create: (_) => AppointmentsViewModel(),
          update: (_, auth, vm) => vm!..bindUser(auth.userId),
        ),
        ChangeNotifierProxyProvider<AuthViewModel, ChatViewModel>(
          lazy: false, // load data as soon as someone signs in, not only when a screen asks for it
          create: (_) => ChatViewModel(),
          update: (_, auth, vm) => vm!..bindUser(auth.userId, isOwner: auth.isOwner),
        ),
        ChangeNotifierProxyProvider<AuthViewModel, NotificationsViewModel>(
          lazy: false, // load data as soon as someone signs in, not only when a screen asks for it
          create: (_) => NotificationsViewModel(),
          update: (_, auth, vm) => vm!..bindUser(auth.userId),
        ),
        ChangeNotifierProxyProvider<AuthViewModel, ReviewsViewModel>(
          lazy: false, // load data as soon as someone signs in, not only when a screen asks for it
          create: (_) => ReviewsViewModel(),
          update: (_, auth, vm) => vm!..bindUser(auth.userId),
        ),
        ChangeNotifierProxyProvider<AuthViewModel, WellnessViewModel>(
          lazy: false, // load data as soon as someone signs in, not only when a screen asks for it
          create: (_) => WellnessViewModel(),
          update: (_, auth, vm) => vm!..bindUser(auth.userId),
        ),
        ChangeNotifierProxyProvider<AuthViewModel, GalleryViewModel>(
          lazy: false, // load data as soon as someone signs in, not only when a screen asks for it
          create: (_) => GalleryViewModel(),
          update: (_, auth, vm) => vm!..bindUser(auth.userId),
        ),
        ChangeNotifierProxyProvider<AuthViewModel, StaffViewModel>(
          lazy: false, // load data as soon as someone signs in, not only when a screen asks for it
          create: (_) => StaffViewModel(),
          update: (_, auth, vm) => vm!..bindUser(auth.userId, isOwner: auth.isOwner),
        ),
        ChangeNotifierProxyProvider<AuthViewModel, LeaveViewModel>(
          lazy: false,
          create: (_) => LeaveViewModel(),
          update: (_, auth, vm) => vm!..bindUser(auth.userId, isOwner: auth.isOwner, isStaff: auth.isStaff),
        ),
        ChangeNotifierProxyProvider<AuthViewModel, BlockedTimeViewModel>(
          lazy: false, // load data as soon as someone signs in, not only when a screen asks for it
          create: (_) => BlockedTimeViewModel(),
          update: (_, auth, vm) => vm!..bindUser(auth.userId, isOwner: auth.isOwner),
        ),
        ChangeNotifierProvider(create: (_) => BookingViewModel()),
      ],
      child: const _AppView(),
    );
  }
}

class _AppView extends StatefulWidget {
  const _AppView();

  @override
  State<_AppView> createState() => _AppViewState();
}

class _AppViewState extends State<_AppView> {
  late final GoRouter _router = createRouter(context.read<AuthViewModel>());

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'Moments Salon',
      theme: AppTheme.light,
      routerConfig: _router,
    );
  }
}
