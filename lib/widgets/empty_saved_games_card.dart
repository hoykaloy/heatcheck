import 'package:flutter/material.dart';

class EmptySavedGamesCard extends StatelessWidget {
  const EmptySavedGamesCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF11131B),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFF202332)),
      ),
      child: const Text(
        'No saved games yet.',
        style: TextStyle(
          color: Color(0xFF8D93A6),
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}