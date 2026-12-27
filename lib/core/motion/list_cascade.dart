import 'dart:async';

import 'package:flutter/widgets.dart';

/// How a list item should appear.
enum ListEntrance {
  /// Staggered with its neighbours: the list just opened.
  cascade,

  /// On its own: scrolled into view or added later.
  scrolledIn,

  /// In place: it was shown before.
  none,
}

/// Scopes the entrance cascade of a list's [FadeSlideIn] items (keyed by
/// id) so it plays once, when the list first appears:
/// - an item already shown never replays, even when the list rebuilds it
///   at another position (an item above it removed or added);
/// - items first built after the opening window (scrolled into view, or
///   arriving later) glide in quickly, without a delay.
class ListCascade extends StatefulWidget {
  final Widget child;

  const ListCascade({super.key, required this.child});

  /// How long after the list appears new items still cascade in.
  static const window = Duration(seconds: 1);

  /// How the item keyed [key] should appear. Records it as shown.
  /// A cascade when there is no [ListCascade] above [context].
  static ListEntrance entranceOf(BuildContext context, Key? key) {
    final scope = context
        .getInheritedWidgetOfExactType<_ListCascadeScope>()
        ?.state;
    if (scope == null || key == null) return ListEntrance.cascade;
    if (!scope._shown.add(key)) return ListEntrance.none;
    return scope._open ? ListEntrance.cascade : ListEntrance.scrolledIn;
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
