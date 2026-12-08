/// Firestore collection names, in one place so a rename or typo can't
/// split data across two collections.
abstract final class Collections {
  static const adminAlerts = 'admin_alerts';
  static const bookings = 'bookings';
  static const cars = 'cars';
  static const chauffeurs = 'chauffeurs';
  static const complimentaryRentals = 'complimentary_rentals';
  static const config = 'config';
  static const notifications = 'notifications';
  static const payments = 'payments';
  static const reviews = 'reviews';
  static const users = 'users';
}
