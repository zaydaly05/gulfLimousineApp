import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/features/traffic_violations/services/traffic_violation_filter.dart';
import 'package:gulflimousine_travel/features/traffic_violations/view_models/traffic_violations_view_model.dart';

void main() {
  test('totals paid and pending tickets and filters the list', () async {
    final db = FakeFirebaseFirestore();
    final tickets = db.collection('traffic_violations');
    await tickets.doc('old').set({
      'status': 'pending',
      'amount': 100,
      'customerName': 'Ali',
      'createdAt': Timestamp.fromDate(DateTime(2026)),
    });
    await tickets.doc('new').set({
      'status': 'paid',
      'amount': 50,
      'customerName': 'Mona',
      'createdAt': Timestamp.fromDate(DateTime(2027)),
    });
    await tickets.doc('waived').set({'status': 'waived', 'amount': 999});

    final vm = TrafficViolationsViewModel(stream: tickets.snapshots());
    addTearDown(vm.dispose);
    await pumpEventQueue();

    expect(vm.pendingTotal, 100);
    expect(vm.pending.map((d) => d.id), ['old']);
    expect(vm.paidTotal, 50);
    expect(vm.visible.first.id, 'new');
    vm.filter = const TrafficViolationFilter(query: 'ali');
    expect(vm.visible.map((d) => d.id), ['old']);
  });
}
