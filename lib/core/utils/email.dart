final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// Whether [email] (ignoring surrounding spaces) looks like an address.
bool isValidEmail(String email) => _emailPattern.hasMatch(email.trim());
