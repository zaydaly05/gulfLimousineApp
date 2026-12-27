import 'package:flutter/widgets.dart';

import 'fade_slide_in.dart';

/// [children], each gliding in one after another the first time the
/// screen opens. Use in any `children:` list (Column, ListView, Form).
/// Lists of documents use [ListCascade] with keyed [FadeSlideIn] items
/// instead, so items keep their entrance across rebuilds.
List<Widget> cascadeIn(
  List<Widget> children, {
  EnterFrom from = EnterFrom.below,
}) => [
  for (var i = 0; i < children.length; i++)
    FadeSlideIn(
      key: ValueKey('entrance-$i'),
      index: i,
      from: from,
      child: children[i],
    ),
];

/// A column whose children [cascadeIn] when the screen first opens. For
/// forms and detail screens.
class EntranceCascade extends StatelessWidget {
  const EntranceCascade({
    super.key,
    required this.children,
    this.crossAxisAlignment = CrossAxisAlignment.start,
  });

  final List<Widget> children;
  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: crossAxisAlignment,
      children: cascadeIn(children),
    );
  }
}
