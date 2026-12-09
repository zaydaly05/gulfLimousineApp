import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/mvvm/view_model_builder.dart';
import '../../../core/utils/live_refresh.dart';
import '../../../core/utils/navigation.dart';
import '../../../core/utils/safe_insets.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/network_photo.dart';
import '../../bookings/views/booking_page.dart';
import '../models/favorite_car.dart';
import '../view_models/favorites_view_model.dart';

/// The user's saved cars; tap one to book it at today's price.
class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.t('favoritesTitle'))),
      body: RefreshIndicator(
        onRefresh: liveDataRefresh,
        child: ViewModelBuilder<FavoritesViewModel>(
          create: FavoritesViewModel.new,
          builder: (context, vm) {
            if (vm.error != null) return ErrorView(error: vm.error);
            if (vm.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }
            if (vm.cars.isEmpty) {
              return EmptyState(
                icon: Icons.favorite_border,
                message: context.t('noFavorites'),
              );
            }
            return _FavoriteList(vm: vm);
          },
        ),
      ),
    );
  }
}

class _FavoriteList extends StatelessWidget {
  const _FavoriteList({required this.vm});

  final FavoritesViewModel vm;

  Future<void> _toggle(BuildContext context, FavoriteCar car) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await vm.toggle(car);
    } catch (e) {
      messenger.showError(e);
    }
  }

  Future<void> _openRentSheet(BuildContext context, String carId) async {
    if (vm.isOpening(carId)) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final car = await vm.openCar(carId);
      if (!context.mounted) return;
      if (car == null) {
        messenger.showInfo(tr('carNoLongerAvailable'));
        return;
      }
      await openPage<void>(context, BookingPage(car: car));
    } catch (e) {
      messenger.showError(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cars = vm.cars;
    return ListCascade(
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16).withSafeBottom(context),
        itemCount: cars.length,
        itemBuilder: (context, index) {
          final car = cars[index];
          return FadeSlideIn(
            key: ValueKey(car.id),
            index: index,
            child: Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: NetworkPhoto(
                    url: car.imageUrl,
                    width: 56,
                    height: 56,
                    fallback: const Icon(Icons.directions_car),
                  ),
                ),
                title: Text(car.name),
                subtitle: Text(
                  '${car.brand} · ${tr('egpPerDay', args: {'amount': car.pricePerDay.toStringAsFixed(0)})}',
                ),
                trailing: IconButton(
                  tooltip: context.t('favorites'),
                  icon: const Icon(Icons.favorite, color: Colors.red),
                  onPressed: () => _toggle(context, car),
                ),
                onTap: () => _openRentSheet(context, car.id),
              ),
            ),
          );
        },
      ),
    );
  }
}
