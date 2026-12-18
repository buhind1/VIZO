import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vizo_core/vizo_core.dart';

import '../features/account/presentation/account_page.dart';
import '../features/account/presentation/edit_profile_page.dart';
import '../features/auth/presentation/forgot_password_page.dart';
import '../features/auth/presentation/onboarding_page.dart';
import '../features/auth/presentation/sign_in_page.dart';
import '../features/auth/presentation/sign_up_page.dart';
import '../features/auth/presentation/verify_code_page.dart';
import '../features/bookings/presentation/bookings_page.dart';
import '../features/home/presentation/home_page.dart';
import '../features/discovery/presentation/favorites_page.dart';
import '../features/discovery/presentation/search_page.dart';
import '../features/discovery/presentation/search_results_page.dart';
import '../features/explore/presentation/explore_page.dart';
import '../features/notifications/presentation/notifications_page.dart';
import '../features/photographer/presentation/booking_setup_page.dart';
import '../features/photographer/presentation/dashboard_page.dart';
import '../features/photographer/presentation/editors.dart';
import '../features/photographer/presentation/holidays_page.dart';
import '../features/photographer/presentation/packages_pages.dart';
import '../features/photographer_public/presentation/photographer_work_page.dart';
import '../features/photographer_public/presentation/public_photographer_page.dart';
import '../features/photographer_public/presentation/work_filter.dart';
import '../features/photographer_public/presentation/work_viewer_page.dart';
import '../features/portfolio/presentation/portfolio_manager_page.dart';
import '../features/settings/presentation/settings_page.dart';
import 'app_shell.dart';
import 'routes.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: AppRoutes.home,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell, location: state.uri.path),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const HomePage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.explore,
                builder: (context, state) => ExplorePage(
                  initialCategoryId: int.tryParse(
                    state.uri.queryParameters['category'] ?? '',
                  ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.bookings,
                builder: (context, state) => const BookingsPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.account,
                builder: (context, state) => const AccountPage(),
                routes: [
                  GoRoute(
                    path: 'settings',
                    builder: (context, state) => const SettingsPage(),
                  ),
                  GoRoute(
                    path: 'edit',
                    builder: (context, state) => const EditProfilePage(),
                  ),
                  GoRoute(
                    path: 'dashboard',
                    builder: (context, state) =>
                        const PhotographerDashboardPage(),
                    routes: [
                      GoRoute(
                        path: 'profile',
                        builder: (context, state) => const ProProfilePage(),
                      ),
                      GoRoute(
                        path: 'categories',
                        builder: (context, state) => const MyCategoriesPage(),
                      ),
                      GoRoute(
                        path: 'areas',
                        builder: (context, state) => const ServiceAreasPage(),
                      ),
                      GoRoute(
                        path: 'booking',
                        builder: (context, state) => const BookingSetupPage(),
                        routes: [
                          GoRoute(
                            path: 'advanced',
                            builder: (context, state) =>
                                const BookingSettingsPage(),
                            routes: [
                              GoRoute(
                                path: 'holidays',
                                builder: (context, state) =>
                                    const HolidaysPage(),
                              ),
                            ],
                          ),
                        ],
                      ),
                      GoRoute(
                        path: 'portfolio',
                        builder: (context, state) =>
                            const PortfolioManagerPage(),
                      ),
                      GoRoute(
                        path: 'packages',
                        builder: (context, state) => const PackagesPage(),
                        routes: [
                          GoRoute(
                            path: 'edit',
                            builder: (context, state) => PackageEditorPage(
                              package: state.extra as PhotoPackage?,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      // Opens above the bottom navigation.
      GoRoute(
        path: AppRoutes.notifications,
        builder: (context, state) => const NotificationsPage(),
      ),
      GoRoute(
        path: AppRoutes.search,
        builder: (context, state) => const SearchPage(),
        routes: [
          GoRoute(
            path: 'results',
            builder: (context, state) => SearchResultsPage(
              request: state.extra is SearchRequest
                  ? state.extra! as SearchRequest
                  : const SearchRequest(SearchFilters()),
            ),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.favorites,
        builder: (context, state) => const FavoritesPage(),
      ),
      GoRoute(
        path: AppRoutes.signIn,
        builder: (context, state) => const SignInPage(),
        routes: [
          GoRoute(
            path: 'verify',
            builder: (context, state) => VerifyCodePage(
              email: state.uri.queryParameters['email'] ?? '',
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/photographer/:id',
        builder: (context, state) => PublicPhotographerPage(
          photographerId: state.pathParameters['id']!,
        ),
        routes: [
          GoRoute(
            path: 'work',
            builder: (context, state) => PhotographerWorkPage(
              photographerId: state.pathParameters['id']!,
            ),
            routes: [
              GoRoute(
                path: ':item',
                builder: (context, state) => WorkViewerPage(
                  photographerId: state.pathParameters['id']!,
                  itemId: state.pathParameters['item']!,
                  filter: WorkFilter.parse(
                    state.uri.queryParameters['filter'],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.signUp,
        builder: (context, state) => const SignUpPage(),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (context, state) => const ForgotPasswordPage(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingPage(),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
