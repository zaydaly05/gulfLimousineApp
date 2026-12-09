import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/features/auth/view_models/complete_profile_view_model.dart';

void main() {
  final bytes = Uint8List.fromList([1, 2, 3]);

  CompleteProfileViewModel build({
    String? uid = 'u1',
    bool uploadFails = false,
    List<String>? log,
  }) => CompleteProfileViewModel(
    uid: () => uid,
    upload: (data, filename) async {
      log?.add('upload $filename');
      return uploadFails ? null : {'url': filename};
    },
    save:
        (
          uid, {
          required nationalId,
          required phone,
          required nationalIdUpload,
          required licenseIdUpload,
        }) async => log?.add(
          'save $uid $nationalId $phone ${nationalIdUpload['url']} ${licenseIdUpload['url']}',
        ),
  );

  test('needs both pictures', () {
    final vm = build();
    expect(vm.hasBothImages, isFalse);
    vm.setImage(nationalId: true, bytes: bytes);
    expect(vm.hasBothImages, isFalse);
    vm.setImage(nationalId: false, bytes: bytes);
    expect(vm.hasBothImages, isTrue);
    expect(vm.nationalIdImage, bytes);
  });

  test('uploads both pictures, then saves the trimmed details', () async {
    final log = <String>[];
    final vm = build(log: log)
      ..setImage(nationalId: true, bytes: bytes)
      ..setImage(nationalId: false, bytes: bytes);
    await vm.submit(nationalId: ' 123 ', phone: ' 010 ');
    expect(log, [
      'upload national_id_u1.jpg',
      'upload license_id_u1.jpg',
      'save u1 123 010 national_id_u1.jpg license_id_u1.jpg',
    ]);
  });

  test('a failed upload does not save', () async {
    final log = <String>[];
    final vm = build(log: log, uploadFails: true)
      ..setImage(nationalId: true, bytes: bytes)
      ..setImage(nationalId: false, bytes: bytes);
    await expectLater(vm.submit(nationalId: '1', phone: '2'), throwsException);
    expect(log.any((l) => l.startsWith('save')), isFalse);
    expect(vm.isBusy, isFalse);
  });

  test('signed out fails without uploading', () async {
    final log = <String>[];
    final vm = build(uid: null, log: log)
      ..setImage(nationalId: true, bytes: bytes)
      ..setImage(nationalId: false, bytes: bytes);
    await expectLater(vm.submit(nationalId: '1', phone: '2'), throwsException);
    expect(log, isEmpty);
  });
}
