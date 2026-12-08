import 'package:flutter/widgets.dart';

import 'view_model.dart';

/// Binds a view to its [ViewModel]: creates it once, rebuilds [builder]
/// whenever it notifies, and disposes it when the view goes away.
///
/// ```dart
/// ViewModelBuilder<ManageBookingsViewModel>(
///   create: ManageBookingsViewModel.new,
///   builder: (context, vm) => ...,
/// )
/// ```
class ViewModelBuilder<T extends ViewModel> extends StatefulWidget {
  const ViewModelBuilder({
    super.key,
    required this.create,
    required this.builder,
  });

  final T Function() create;
  final Widget Function(BuildContext context, T viewModel) builder;

  @override
  State<ViewModelBuilder<T>> createState() => _ViewModelBuilderState<T>();
}

class _ViewModelBuilderState<T extends ViewModel>
    extends State<ViewModelBuilder<T>> {
  late final T _viewModel = widget.create();

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _viewModel,
    builder: (context, _) => widget.builder(context, _viewModel),
  );
}
