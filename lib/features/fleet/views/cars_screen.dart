import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/mvvm/view_model_builder.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/live_refresh.dart';
import '../../../core/utils/navigation.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/language_picker.dart';
import '../../../core/widgets/skeleton_list.dart';
import '../view_models/cars_view_model.dart';
import '../widgets/car_card.dart';
import 'favorites_screen.dart';

/// The customer's car catalog: search, brand filter and favourites.
class CarsScreen extends StatelessWidget {
  const CarsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.t('availableCars')),
        actions: [
          const LanguageToggleButton(dark: true, showText: false),
          IconButton(
            tooltip: context.t('favorites'),
            icon: const Icon(Icons.favorite),
            onPressed: () => openPage(context, const FavoritesScreen()),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: liveDataRefresh,
        color: AppTheme.accent,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ViewModelBuilder<CarsViewModel>(
            create: CarsViewModel.new,
            builder: (context, vm) => Column(
              children: [
                TextField(
                  decoration: InputDecoration(
                    hintText: context.t('searchHint'),
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: Colors.grey.shade100,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onChanged: vm.search,
                ),
                const SizedBox(height: 12),
                if (vm.value != null) _BrandChips(vm: vm),
                const SizedBox(height: 16),
                Expanded(child: _CarList(vm: vm)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BrandChips extends StatelessWidget {
  const _BrandChips({required this.vm});

  final CarsViewModel vm;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final brand in vm.brands)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: FilterChip(
                label: Text(
                  brand == CarsViewModel.allBrands ? context.t('all') : brand,
                ),
                selected: vm.selectedBrand == brand,
                onSelected: (_) {
                  unawaited(Haptics.selection());
                  vm.selectBrand(brand);
                },
                selectedColor: AppTheme.accent.withValues(alpha: 0.3),
              ),
            ),
        ],
      ),
    );
  }
}

class _CarList extends StatelessWidget {
  const _CarList({required this.vm});

  final CarsViewModel vm;

  Future<void> _toggleFavorite(
    BuildContext context,
    Map<String, dynamic> car,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await vm.toggleFavorite(car);
    } catch (e) {
      messenger.showError(e);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (vm.error != null) return ErrorView(error: vm.error);
    if (vm.isLoading) {
      return const SkeletonList(itemHeight: 260, padding: EdgeInsets.zero);
    }
    if (vm.value?.isEmpty ?? true) {
      return EmptyState(
        icon: Icons.directions_car_outlined,
        message: context.t('noCars'),
      );
    }
    final cars = vm.visibleCars;
    if (cars.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: 300,
            child: Center(child: Text(context.t('noCarsMatch'))),
          ),
        ],
      );
    }
    return ListCascade(
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: cars.length,
        itemBuilder: (context, index) {
          final car = cars[index];
          final id = car['id'] as String;
          // Keyed by car id: a stream update keeps each card's state, so
          // cards already shown don't replay; a newly arriving car does.
          return FadeSlideIn(
            key: ValueKey(id),
            index: index,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: RentableCarCard(
                car: car,
                isFavorite: vm.isFavorite(id),
                onToggleFavorite: () => _toggleFavorite(context, car),
              ),
            ),
          );
        },
      ),
    );
  }
}
