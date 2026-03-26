import 'package:flutter/material.dart';


class FocusNavigationLayer extends StatelessWidget {
  final Widget child;

  const FocusNavigationLayer({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return FocusTraversalGroup(
      child: child,
    );
  }
}

