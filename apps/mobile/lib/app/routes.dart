abstract final class AppRoutes {
  static const home = '/';
  static const explore = '/explore';
  static const bookings = '/bookings';
  static const account = '/account';
  static const settings = '/account/settings';
  static const notifications = '/notifications';
  static const search = '/search';
  static const searchResults = '/search/results';
  static const favorites = '/favorites';
  static const editProfile = '/account/edit';
  static const dashboard = '/account/dashboard';
  static const dashboardProfile = '/account/dashboard/profile';
  static const dashboardCategories = '/account/dashboard/categories';
  static const dashboardAreas = '/account/dashboard/areas';
  static const dashboardBooking = '/account/dashboard/booking';
  static const dashboardBookingAdvanced =
      '/account/dashboard/booking/advanced';
  static const dashboardHolidays =
      '/account/dashboard/booking/advanced/holidays';
  static const dashboardPackages = '/account/dashboard/packages';
  static const dashboardPackageEditor = '/account/dashboard/packages/edit';
  static const dashboardPortfolio = '/account/dashboard/portfolio';

  /// A photographer's public page.
  static String photographer(String id) => '/photographer/$id';

  /// All of a photographer's photos and clips.
  static String photographerWork(String id) => '/photographer/$id/work';

  /// One photo or clip, full screen. [filter] keeps swiping to photos or
  /// clips only.
  static String photographerWorkItem(
    String id,
    String itemId, {
    String filter = 'all',
  }) =>
      '/photographer/$id/work/${Uri.encodeComponent(itemId)}?filter=$filter';

  static const signIn = '/sign-in';
  static const verifyCode = '/sign-in/verify';
  static const signUp = '/sign-up';
  static const forgotPassword = '/forgot-password';
  static const onboarding = '/onboarding';
}
