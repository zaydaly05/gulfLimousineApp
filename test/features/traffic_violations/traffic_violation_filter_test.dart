import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/features/traffic_violations/services/traffic_violation_filter.dart';
import 'package:gulflimousine_travel/features/traffic_violations/services/traffic_violation_service.dart';

const _omar = {
  'customerName': 'Omar Saleh',
  'user_email': 'omar@example.com',
  'phone': '0100',
  'car_name': 'S-Class',
  'ticketNumber': 'T-77',
  'status': 'pending',
  'sourceType': TrafficViolationService.sourceBooking,
};

void main() {
  test('the default filter matches everything', () {
    expect(const TrafficViolationFilter().matches(_omar), isTrue);
  });

  test('status must match unless it is "all"', () {
    expect(
      const TrafficViolationFilter(status: 'pending').matches(_omar),
      isTrue,
    );
    expect(
      const TrafficViolationFilter(status: 'paid').matches(_omar),
      isFalse,
    );
  });

  test('source must match unless it is "all"', () {
    expect(
      const TrafficViolationFilter(source: TrafficViolationService.sourceGift)
          .matches(_omar),
      isFalse,
    );
  });

  test('query searches name, email, phone, car and ticket, ignoring case', () {
    for (final q in [
      'omar',
      'EXAMPLE',
      '0100',
      's-class',
      't-77',
      '  Saleh ',
    ]) {
      expect(
        TrafficViolationFilter(query: q).matches(_omar),
        isTrue,
        reason: q,
      );
    }
    expect(const TrafficViolationFilter(query: 'bmw').matches(_omar), isFalse);
  });

  test('copyWith changes only the given field', () {
    const f = TrafficViolationFilter(status: 'paid', query: 'x');
    final g = f.copyWith(source: TrafficViolationService.sourceGift);
    expect(
      [g.status, g.source, g.query],
      ['paid', TrafficViolationService.sourceGift, 'x'],
    );
  });
}
