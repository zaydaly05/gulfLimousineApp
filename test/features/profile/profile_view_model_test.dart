import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/features/profile/view_models/profile_view_model.dart';

void main() {
  test('loads the profile, falling back to the sign-in email', () async {
    final vm = ProfileViewModel(
      uid: () => 'u1',
      authEmail: () => 'a@b.c',
      loadProfile: (uid) async => {
        'name': 'Ali',
        'phone_number': '010',
        'profile_image_url': 'https://avatar',
      },
    );
    expect(vm.isLoading, isTrue);
    final details = (await vm.load())!;
    expect(vm.isLoading, isFalse);
    expect(details.name, 'Ali');
    expect(details.email, 'a@b.c');
    expect(details.phone, '010');
    expect(vm.urlOf(ProfilePhoto.avatar), 'https://avatar');
  });

  test('signed out stops loading with nothing', () async {
    final vm = ProfileViewModel(uid: () => null);
    expect(await vm.load(), isNull);
    expect(vm.isLoading, isFalse);
  });

  test('saves fields and uploads only newly picked photos', () async {
    final uploads = <String>[];
    Map<String, dynamic>? saved;
    final vm = ProfileViewModel(
      uid: () => 'u1',
      upload: (bytes, filename) async {
        uploads.add(filename);
        return {'secure_url': 'https://$filename', 'public_id': filename};
      },
      update: (uid, fields) async => saved = fields,
    )..pick(ProfilePhoto.license, Uint8List(1));
    expect(vm.pickedOf(ProfilePhoto.license), isNotNull);

    await vm.save(name: ' Ali ', phone: ' 010 ', nationalId: ' 1 ');
    expect(uploads, ['license_id_u1.jpg']);
    expect(saved!['name'], 'Ali');
    expect(saved!['phone_number'], '010');
    expect(saved!['license_id_url'], 'https://license_id_u1.jpg');
    expect(saved!.containsKey('profile_image_url'), isFalse);
  });
}
