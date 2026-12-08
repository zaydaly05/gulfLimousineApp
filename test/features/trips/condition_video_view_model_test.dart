import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/features/trips/view_models/condition_video_view_model.dart';

void main() {
  final video = File('trip.mp4');

  test('asks for a video before sending', () async {
    final vm = ConditionVideoViewModel('b1', isPickup: true);
    expect(await vm.submit(), isFalse);
    expect(vm.error, isNotNull);
  });

  test('uploads the video and records it on the booking', () async {
    final recorded = <String>[];
    final vm = ConditionVideoViewModel(
      'b1',
      isPickup: false,
      upload: (file) async => {'secure_url': 'u', 'public_id': 'p'},
      record: ({
        required bookingId,
        required videoUrl,
        required videoPublicId,
        required isPickup,
      }) async => recorded.add('$bookingId $videoUrl $videoPublicId $isPickup'),
    )..video = video;
    expect(vm.error, isNull);
    expect(await vm.submit(), isTrue);
    expect(recorded, ['b1 u p false']);
  });

  test('a failed upload is shown and nothing is recorded', () async {
    var recorded = false;
    final vm = ConditionVideoViewModel(
      'b1',
      isPickup: true,
      upload: (file) async => null,
      record: ({
        required bookingId,
        required videoUrl,
        required videoPublicId,
        required isPickup,
      }) async => recorded = true,
    )..video = video;
    expect(await vm.submit(), isFalse);
    expect(vm.error, isNotNull);
    expect(vm.isBusy, isFalse);
    expect(recorded, isFalse);
  });
}
