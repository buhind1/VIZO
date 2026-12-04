/// How a photographer accepts bookings. Each photographer chooses one in
/// their settings.
enum BookingMode {
  /// Confirmed and charged as soon as the client pays.
  instant,

  /// The client's card is authorised; the charge is captured only when the
  /// photographer accepts within their response window.
  request;

  static BookingMode fromName(String? value) => BookingMode.values.firstWhere(
        (mode) => mode.name == value,
        orElse: () => BookingMode.request,
      );
}
