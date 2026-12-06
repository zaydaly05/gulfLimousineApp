import 'dart:async';

import 'package:flutter/widgets.dart';

/// Scopes the entrance cascade of a list's [FadeSlideIn] items (keyed by
/// id) so it plays once, when the list first appears:
/// - an item already shown never replays, even when the list rebuilds it
///   at another position (an item above it removed or added);
/// - items first built after the opening window (scrolled into view, or
///   arriving later) appear in place, without a delay.
class ListCascade extends StatefulWidget {
  final Widget child;

  const ListCascade({super.key, required this.child});

  /// How long after the list appears new items still cascade in.
  static const window = Duration(seconds: 1);

  /// Whether the item keyed [key] should play its entrance. Records the
  /// item as shown. True when there is no [ListCascade] above [context].
  static bool shouldAnimate(BuildContext context, Key? key) {
    final scope = context
        .getInheritedWidgetOfExactType<_ListCascadeScope>()
        ?.state;
    if (scope == null || key == null) return true;
    final firstTime = scope._shown.add(key);
    return firstTime && scope._open;
  }

  @override
  State<ListCascade> createState() => _ListCascadeState();
}

class _ListCascadeState extends State<ListCascade> {
  final _shown = <Key>{};
  bool _open = true;
  late final Timer _close = Timer(ListCascade.window, () => _open = false);

  @override
  void initState() {
    super.initState();
    _close; // Starts the window.
  }

  @override
  void dispose() {
    _close.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _ListCascadeScope(state: this, child: widget.child);
}

class _ListCascadeScope extends InheritedWidget {
  final _ListCascadeState state;

  const _ListCascadeScope({required this.state, required super.child});

  @override
  bool updateShouldNotify(_ListCascadeScope old) => false;
}
