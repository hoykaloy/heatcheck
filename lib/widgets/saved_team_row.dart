import 'package:flutter/material.dart';

class SavedTeamRow extends StatelessWidget {
  final String title;
  final List<String> players;
  final Map<String, int> playerPoints;
  final Color color;

  const SavedTeamRow({
    super.key,
    required this.title,
    required this.players,
    required this.playerPoints,
    required this.color,
  });

  String get _playerSummary {
    return players
        .map((player) => '$player (${playerPoints[player] ?? 0})')
        .join(', ');
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 7,
          backgroundColor: color,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            '$title: $_playerSummary',
            style: const TextStyle(
              color: Color(0xFFADB3C7),
              fontSize: 13,
              fontWeight: FontWeight.w700,
              height: 1.3,
            ),
          ),
        ),
      ],
    );
  }
}