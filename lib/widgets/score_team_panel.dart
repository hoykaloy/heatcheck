import 'package:flutter/material.dart';

class ScoreTeamPanel extends StatelessWidget {
  final String title;
  final int score;
  final Color color;

  const ScoreTeamPanel({
    super.key,
    required this.title,
    required this.score,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF0D0F16),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFF202332)),
      ),
      child: Column(
        children: [
          Text(
            title.toUpperCase(),
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$score',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 54,
              height: 1,
              fontWeight: FontWeight.w900,
              letterSpacing: -2,
            ),
          ),
        ],
      ),
    );
  }
}