import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/features/trips/view_models/odometer_view_model.dart';

void main() {
  final photo = Uint8List(1);
  const booking = {
    'days': 2,
    'total_amount': 1000,
    'odometer': {'startKm': 1000},
  };

  OdometerViewModel build({
    bool isStart = false,
    int? read,
    List<String>? log,
    bool uploadFails = false,
  }) => OdometerViewModel(
    'b1',
    booking,
    isStart: isStart,
    readKm: (_) async => read,
    upload: (bytes, filename) async {
      log?.add('upload');
      return uploadFails ? null : {'secure_url': 'u', 'public_id': 'p'};
    },
    record: ({
      required bookingId,
      required km,
      required photoUrl,
      required photoPublicId,
      required isStart,
    }) async => log?.add('record $km $photoUrl $isStart'),
  );

  test('reads the km from the photo', () async {
    final vm = build(read: 1234);
    expect(await vm.setPhoto(photo), 1234);
    expect(vm.photo, photo);
    expect(vm.isReadingPhoto, isFalse);
  });

  test('checks the reading and the photo before sending', () async {
    final vm = build();
    expect(await vm.submit('abc'), isFalse);
    expect(vm.error, isNotNull);
    expect(await vm.submit('1200'), isFalse); // no photo
    await vm.setPhoto(photo);
    expect(await vm.submit('999'), isFalse); // below the pickup reading
  });

  test('uploads once and records the reading', () async {
    final log = <String>[];
    final vm = build(log: log);
    await vm.setPhoto(photo);
    expect(await vm.submit('1,300'), isTrue);
    expect(log, ['upload', 'record 1300 u false']);
  });

  test('a failed upload is shown, nothing recorded', () async {
    final log = <String>[];
    final vm = build(log: log, uploadFails: true);
    await vm.setPhoto(photo);
    expect(await vm.submit('1300'), isFalse);
    expect(vm.error, isNotNull);
    expect(log, ['upload']);
  });

  test('previews the extra km charge on return', () {
    final vm = build();
    final preview = vm.billingFor('1500')!;
    expect(preview.billing.drivenKm, 500);
    expect(preview.base, 1000);
    expect(preview.finalAmount, greaterThan(1000));
    expect(vm.billingFor('900'), isNull);
    expect(vm.rentalDays, 2);
  });
}
