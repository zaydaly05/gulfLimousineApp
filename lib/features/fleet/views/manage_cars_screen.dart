import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/mvvm/view_model_builder.dart';
import '../../../core/utils/live_refresh.dart';
import '../../../core/utils/navigation.dart';
import '../../../core/utils/safe_insets.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/language_picker.dart';
import '../../../core/widgets/skeleton_list.dart';
import '../models/car.dart';
import '../view_models/manage_cars_view_model.dart';
import '../widgets/admin_car_card.dart';
import 'add_car_screen.dart';

/// Admin: the fleet, with photo upload, edit and delete.
class ManageCarsScreen extends StatelessWidget {
  const ManageCarsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(context.t('manageCars')),
        backgroundColor: Colors.black,
        actions: const [
          LanguageToggleButton(dark: true, showText: false),
          SizedBox(width: 4),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: context.t('addCar'),
        backgroundColor: Colors.orange,
        child: const Icon(Icons.add, color: Colors.black),
        onPressed: () => openPage(context, const AddCarScreen()),
      ),
      body: ViewModelBuilder<ManageCarsViewModel>(
        create: ManageCarsViewModel.new,
        builder: (context, vm) => Stack(
          children: [
            RefreshIndicator(
              onRefresh: liveDataRefresh,
              child: _CarList(vm: vm),
            ),
            if (vm.isBusy)
              Container(
                color: Colors.black.withValues(alpha: 0.6),
                child: const Center(
                  child: CircularProgressIndicator(color: Colors.orange),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CarList extends StatelessWidget {
  const _CarList({required this.vm});

  final ManageCarsViewModel vm;

  @override
  Widget build(BuildContext context) {
    if (vm.error != null) return ErrorView(error: vm.error, dark: true);
    if (vm.isLoading) return const SkeletonList(itemHeight: 96, dark: true);
    final cars = vm.cars;
    if (cars.isEmpty) {
      return EmptyState(
        icon: Icons.directions_car_outlined,
        message: context.t('noCars'),
        dark: true,
      );
    }
    return ListCascade(
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        // Bottom room so the + button never covers the last car.
        padding: const EdgeInsets.fromLTRB(
          16,
          16,
          16,
          88,
        ).withSafeBottom(context),
        itemCount: cars.length,
        itemBuilder: (context, index) {
          final car = cars[index];
          return FadeSlideIn(
            key: ValueKey(car.id),
            index: index,
            child: AdminCarCard(
              car: car,
              onUploadImage: () => _uploadImage(context, car.id),
              onDelete: () => _confirmDelete(context, car),
            ),
          );
        },
      ),
    );
  }

  Future<void> _uploadImage(BuildContext context, String carId) async {
    final messenger = ScaffoldMessenger.of(context);
    final changesSaved = context.t('changesSaved');
    try {
      if (await vm.uploadImage(carId)) messenger.showInfo(changesSaved);
    } catch (e) {
      messenger.showError(e, title: tr('uploadFailed'));
    }
  }

  void _confirmDelete(BuildContext context, Car car) {
    unawaited(
      showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: Colors.grey.shade900,
          title: Text(
            context.t('delete'),
            style: const TextStyle(color: Colors.white),
          ),
          content: Text(
            context.t('cannotBeUndone'),
            style: const TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              child: Text(context.t('cancel')),
              onPressed: () => Navigator.pop(dialogContext),
            ),
            TextButton(
              child: Text(
                context.t('delete'),
                style: const TextStyle(color: Colors.red),
              ),
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                if (dialogContext.mounted) Navigator.pop(dialogContext);
                try {
                  final imageKept = await vm.deleteCar(car);
                  if (imageKept) {
                    messenger.showInfo(tr('carDeletedButItsImage'));
                  }
                } catch (e) {
                  messenger.showError(e);
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
