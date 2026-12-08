import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/data/payment_repository.dart';
import 'package:gulflimousine_travel/features/payments/view_models/payment_settings_view_model.dart';

void main() {
  late FakeFirebaseFirestore db;
  setUp(() => db = FakeFirebaseFirestore());

  test('loads switches and transfer details; missing methods are on', () async {
    await db.collection('config').doc('payments').set({
      'methods': {'cash': false},
      'instapayAddress': 'me@instapay',
      'walletNumber': '01012345678',
    });
    final vm = PaymentSettingsViewModel(repository: PaymentRepository(db));
    expect(vm.isLoading, isTrue);
    final details = (await vm.load())!;
    expect(vm.isLoading, isFalse);
    expect(vm.isEnabled('cash'), isFalse);
    expect(vm.isEnabled('card'), isTrue);
    expect(details.instapay, 'me@instapay');
    expect(details.walletNumber, '01012345678');
    expect(details.walletName, '');
  });

  test('saving needs at least one method on', () async {
    final vm = PaymentSettingsViewModel(repository: PaymentRepository(db));
    await vm.load();
    for (final k in vm.methodKeys) {
      vm.setEnabled(k, false);
    }
    expect(vm.anyEnabled, isFalse);
    vm.setEnabled('cash', true);
    expect(vm.anyEnabled, isTrue);
  });

  test('saves trimmed details and refreshes the app config', () async {
    var refreshed = 0;
    final vm = PaymentSettingsViewModel(
      repository: PaymentRepository(db),
      onSaved: () => refreshed++,
    );
    await vm.load();
    vm.setEnabled('card', false);
    await vm.save(instapay: ' x ', walletNumber: '', walletName: ' W ');
    final data = (await db.collection('config').doc('payments').get()).data()!;
    expect((data['methods'] as Map)['card'], isFalse);
    expect(data['instapayAddress'], 'x');
    expect(data['walletNumber'], '');
    expect(data['walletName'], 'W');
    expect(refreshed, 1);
  });
}
