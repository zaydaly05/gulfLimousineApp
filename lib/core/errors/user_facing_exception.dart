/// An error whose [message] is already written for the customer, in their
/// language, so [friendlyError] shows it as is.
///
/// Features implement this for their own errors, so core never needs to
/// know about them.
abstract interface class UserFacingException implements Exception {
  String get message;
}
