import 'package:flutter/widgets.dart';

import 'fade_slide_in.dart';

/// A column whose children glide in one after another the first time the
/// screen opens. For forms and detail screens; lists use [ListCascade] with
/// keyed [FadeSlideIn] items instead.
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
      children: [
        for (var i = 0; i < children.length; i++)
          FadeSlideIn(
            key: ValueKey('entrance-$i'),
            index: i,
            child: children[i],
          ),
      ],
    );
  }
}
