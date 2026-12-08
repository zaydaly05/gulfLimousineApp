import 'package:flutter/material.dart';

/// Pushes [page] on top of the current route.
Future<T?> openPage<T>(BuildContext context, Widget page) {
  return Navigator.push<T>(context, MaterialPageRoute(builder: (_) => page));
}
