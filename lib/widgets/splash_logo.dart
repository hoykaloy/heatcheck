import 'package:flutter/material.dart';

class SplashLogo extends StatelessWidget {
  const SplashLogo({
    super.key,
    this.size = 20,
    this.showProgressIndicator = false,
  });

  final double size;
  final bool showProgressIndicator;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Heat Check loading',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'assets/heat_check_logo.png',
            width: size,
            height: size,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.high,
            errorBuilder: (context, error, stackTrace) {
              return Icon(
                Icons.sports_basketball,
                size: size,
                color: Theme.of(context).colorScheme.primary,
              );
            },
          ),
          if (showProgressIndicator) ...[
            const SizedBox(height: 24),
            const CircularProgressIndicator(),
          ],
        ],
      ),
    );
  }
}