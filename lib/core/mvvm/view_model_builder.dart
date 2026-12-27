import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import 'view_model.dart';

/// Binds a view to its [ViewModel] with Provider: creates it once, rebuilds
/// [builder] whenever it notifies, and disposes it when the view goes away.
/// Widgets below can also read it with `context.watch<T>()` or
/// `context.read<T>()`.
///
/// ```dart
/// ViewModelBuilder<ManageBookingsViewModel>(
///   create: ManageBookingsViewModel.new,
///   builder: (context, vm) => ...,
/// )
/// ```
class ViewModelBuilder<T extends ViewModel> extends StatelessWidget {
  const ViewModelBuilder({
    super.key,
    required this.create,
    required this.builder,
  });

  final T Function() create;
  final Widget Function(BuildContext context, T viewModel) builder;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider<T>(
    create: (_) => create(),
    child: Consumer<T>(
      builder: (context, viewModel, _) => builder(context, viewModel),
    ),
  );
}
