import '../../../core/l10n/locale_service.dart';

/// A chauffeur admins can assign to bookings.
class Chauffeur {
  const Chauffeur(this.id, this.data);

  final String id;
  final Map<String, dynamic> data;

  /// The saved name, empty when there is none (for edit forms).
  String get savedName => data['name']?.toString() ?? '';
  String get name => savedName.isEmpty ? tr('chauffeur') : savedName;
  String get phone => data['phone']?.toString() ?? '';

  /// Missing means active: older chauffeurs were saved without the flag.
  bool get active => data['active'] != false;
}
