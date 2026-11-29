import 'package:flutter/material.dart';

class HeatcheckScaffold extends StatelessWidget {
  final Widget child;

  const HeatcheckScaffold({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(child: child),
    );
  }
}