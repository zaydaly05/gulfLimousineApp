import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/data/review_repository.dart';
import 'package:gulflimousine_travel/features/reviews/view_models/reviews_view_model.dart';

void main() {
  test('lists reviews newest first and deletes one', () async {
    final db = FakeFirebaseFirestore();
    await db.collection('reviews').doc('r1').set({
      'createdAt': 1,
      'rating': 4,
      'carName': 'S-Class',
      'userName': 'Mona',
      'comment': 'Great',
    });
    await db.collection('reviews').doc('r2').set({'createdAt': 2});

    final vm = ReviewsViewModel(repository: ReviewRepository(db));
    addTearDown(vm.dispose);
    await pumpEventQueue();
    expect(vm.reviews.map((r) => r.id), ['r2', 'r1']);
    final r1 = vm.reviews.last;
    expect(r1.rating, 4);
    expect(r1.carName, 'S-Class');
    expect(r1.userName, 'Mona');
    expect(r1.comment, 'Great');
    expect(vm.reviews.first.rating, 0);

    await vm.delete('r2');
    await pumpEventQueue();
    expect(vm.reviews.map((r) => r.id), ['r1']);
  });
}
