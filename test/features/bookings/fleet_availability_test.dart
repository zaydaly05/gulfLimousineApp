import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/features/bookings/services/booking_service.dart';

void main() {
  test('freeOf gives the free count for a colour, 0 when unknown', () {
    final a = FleetAvailability.fromJson({
      'totalAvailable': 3,
      'colors': [
        {'name': 'Black', 'total': 4, 'available': 2},
        {'name': 'White', 'total': 1, 'available': 1},
      ],
    });
    expect(a.freeOf('Black'), 2);
    expect(a.freeOf('White'), 1);
    expect(a.freeOf('Red'), 0);
  });
}
