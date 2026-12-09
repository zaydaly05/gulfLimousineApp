/// A rental the admin picked to attach a ticket to.
class PickedRental {
  final String sourceType;
  final String rentalId;
  final Map<String, dynamic> rentalData;

  const PickedRental({
    required this.sourceType,
    required this.rentalId,
    required this.rentalData,
  });
}
