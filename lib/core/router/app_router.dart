import 'package:go_router/go_router.dart';

import '../../features/appointments/screens/appointment_details_screen.dart';
import '../../features/appointments/screens/my_appointments_screen.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/auth/screens/register_screen.dart';
import '../../features/auth/screens/splash_screen.dart';
import '../../features/auth/viewmodels/auth_view_model.dart';
import '../../features/booking/screens/booking_date_time_screen.dart';
import '../../features/booking/screens/booking_review_screen.dart';
import '../../features/booking/screens/booking_success_screen.dart';
import '../../features/chat/screens/chat_screen.dart';
import '../../features/help/screens/help_screen.dart';
import '../../features/leave/screens/owner_leave_screen.dart';
import '../../features/leave/screens/staff_leave_screen.dart';
import '../../features/customer/screens/customer_shell.dart';
import '../../features/deals/screens/deals_screen.dart';
import '../../features/home/screens/home_screen.dart';
import '../../features/notifications/screens/notifications_screen.dart';
import '../../features/owner/screens/owner_appointment_details_screen.dart';
import '../../features/owner/screens/owner_appointments_screen.dart';
import '../../features/owner/screens/owner_customers_screen.dart';
import '../../features/owner/screens/owner_dashboard_screen.dart';
import '../../features/owner/screens/owner_messages_screen.dart';
import '../../features/owner/screens/owner_more_screen.dart';
import '../../features/owner/screens/owner_reviews_screen.dart';
import '../../features/owner/screens/owner_offers_screen.dart';
import '../../features/owner/screens/owner_reports_screen.dart';
import '../../features/owner/screens/owner_service_edit_screen.dart';
import '../../features/owner/screens/owner_services_screen.dart';
import '../../features/owner/screens/owner_settings_screen.dart';
import '../../features/owner/screens/owner_shell.dart';
import '../../features/owner/screens/owner_blocked_time_screen.dart';
import '../../features/owner/screens/owner_gallery_screen.dart';
import '../../features/owner/screens/owner_offer_edit_screen.dart';
import '../../features/owner/screens/owner_staff_screen.dart';
import '../../features/owner/screens/owner_wellness_screen.dart';
import '../../features/profile/screens/profile_screen.dart';
import '../../features/staff/screens/staff_account_screen.dart';
import '../../features/staff/screens/staff_appointment_details_screen.dart';
import '../../features/staff/screens/staff_schedule_screen.dart';
import '../../features/staff/screens/staff_shell.dart';
import '../../features/staff/screens/staff_today_screen.dart';
import '../../features/wellness/screens/wellness_screen.dart';
import '../../features/reviews/screens/write_review_screen.dart';
import '../../features/services/screens/service_details_screen.dart';
import '../../features/services/screens/services_screen.dart';

/// All screens and their web-style addresses live here.
///
///  - Tab screens (Home, Services...) sit inside a "shell" that draws the bottom bar.
///  - Every other screen (details, booking steps, chat...) opens full-screen on top.
///  - The `redirect` function is the traffic officer: it decides who may open what.
GoRouter createRouter(AuthViewModel auth) {
  const publicRoutes = ['/splash', '/login', '/register'];

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: auth, // re-run `redirect` whenever sign-in state changes
    redirect: (context, state) {
      final location = state.matchedLocation;
      final isPublic = publicRoutes.contains(location);

      // Still loading the saved session at app start: stay on the splash screen.
      if (auth.isRestoring && location == '/splash') return null;
      if (!auth.isLoggedIn) return isPublic ? null : '/login';

      // Signed in: send people away from the sign-in screens to their own home.
      if (isPublic) return auth.homeRoute;

      // Role protection: each role only opens its own area. (The database enforces this
      // again with Row Level Security, so hiding screens is never the only protection.)
      final area = location.startsWith('/owner')
          ? UserRole.owner
          : (location.startsWith('/staff') ? UserRole.staff : UserRole.customer);
      if (area != auth.role) return auth.homeRoute;
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),

      // ---------------- Customer tabs ----------------
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => CustomerShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/services', builder: (_, _) => const ServicesScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/deals', builder: (_, _) => const DealsScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/bookings', builder: (_, _) => const MyAppointmentsScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen()),
          ]),
        ],
      ),

      // ---------------- Customer full-screen pages ----------------
      GoRoute(
        path: '/service/:id',
        builder: (_, state) => ServiceDetailsScreen(serviceId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/booking/date', builder: (_, _) => const BookingDateTimeScreen()),
      GoRoute(path: '/booking/review', builder: (_, _) => const BookingReviewScreen()),
      GoRoute(
        path: '/booking/success/:id',
        builder: (_, state) => BookingSuccessScreen(appointmentId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/appointment/:id',
        builder: (_, state) => AppointmentDetailsScreen(appointmentId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/review/:id',
        builder: (_, state) => WriteReviewScreen(appointmentId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/chat', builder: (_, _) => const ChatScreen()),
      GoRoute(
        path: '/owner/chat/:customerId',
        builder: (_, state) => ChatScreen(customerId: state.pathParameters['customerId']),
      ),
      GoRoute(path: '/notifications', builder: (_, _) => const NotificationsScreen()),
      GoRoute(path: '/wellness', builder: (_, _) => const WellnessScreen()),
      GoRoute(path: '/help', builder: (_, _) => const HelpScreen()),

      // ---------------- Staff tabs ----------------
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => StaffShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: '/staff/today', builder: (_, _) => const StaffTodayScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/staff/schedule', builder: (_, _) => const StaffScheduleScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/staff/account', builder: (_, _) => const StaffAccountScreen()),
          ]),
        ],
      ),
      GoRoute(
        path: '/staff/appointment/:id',
        builder: (_, state) => StaffAppointmentDetailsScreen(appointmentId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/staff/notifications', builder: (_, _) => const NotificationsScreen()),
      GoRoute(path: '/staff/leave', builder: (_, _) => const StaffLeaveScreen()),
      GoRoute(path: '/staff/chat', builder: (_, _) => const ChatScreen()),
      GoRoute(path: '/owner/leave', builder: (_, _) => const OwnerLeaveScreen()),

      // ---------------- Owner tabs ----------------
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => OwnerShell(navigationShell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: '/owner/dashboard', builder: (_, _) => const OwnerDashboardScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/owner/appointments', builder: (_, _) => const OwnerAppointmentsScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/owner/services', builder: (_, _) => const OwnerServicesScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/owner/offers', builder: (_, _) => const OwnerOffersScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/owner/more', builder: (_, _) => const OwnerMoreScreen()),
          ]),
        ],
      ),

      // ---------------- Owner full-screen pages ----------------
      GoRoute(
        path: '/owner/appointment/:id',
        builder: (_, state) =>
            OwnerAppointmentDetailsScreen(appointmentId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/owner/service/:id',
        builder: (_, state) => OwnerServiceEditScreen(serviceId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/owner/offer/:id',
        builder: (_, state) => OwnerOfferEditScreen(
          offerId: state.pathParameters['id']!,
          template: state.uri.queryParameters['template'],
        ),
      ),
      GoRoute(path: '/owner/staff', builder: (_, _) => const OwnerStaffScreen()),
      GoRoute(path: '/owner/wellness', builder: (_, _) => const OwnerWellnessScreen()),
      GoRoute(path: '/owner/reviews', builder: (_, _) => const OwnerReviewsScreen()),
      GoRoute(path: '/owner/gallery', builder: (_, _) => const OwnerGalleryScreen()),
      GoRoute(path: '/owner/blocked', builder: (_, _) => const OwnerBlockedTimeScreen()),
      GoRoute(path: '/owner/customers', builder: (_, _) => const OwnerCustomersScreen()),
      GoRoute(path: '/owner/messages', builder: (_, _) => const OwnerMessagesScreen()),
      GoRoute(path: '/owner/reports', builder: (_, _) => const OwnerReportsScreen()),
      GoRoute(path: '/owner/settings', builder: (_, _) => const OwnerSettingsScreen()),
    ],
  );
}
