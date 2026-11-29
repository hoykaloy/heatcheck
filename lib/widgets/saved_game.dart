import 'package:flutter/material.dart';

import 'package:heatcheck/widgets/saved_team_row.dart';

class SavedGame {
  final int orangeScore;
  final int blackScore;
  final List<String> orangeTeam;
  final List<String> blackTeam;
  final Map<String, int> playerPoints;
  final DateTime savedAt;

  const SavedGame({
    required this.orangeScore,
    required this.blackScore,
    required this.orangeTeam,
    required this.blackTeam,
    required this.playerPoints,
    required this.savedAt,
  });
}

class SavedGameCard extends StatelessWidget {
  final SavedGame game;

  const SavedGameCard({
    super.key,
    required this.game,
  });

  String get _savedTime {
    final hour = game.savedAt.hour;
    final minute = game.savedAt.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF11131B),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFF202332)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.save,
                color: Color(0xFFFF6A00),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Saved Game',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                _savedTime,
                style: const TextStyle(
                  color: Color(0xFF8D93A6),
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Orange ${game.orangeScore} - ${game.blackScore} Black',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w900,
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 14),
          SavedTeamRow(
            title: 'Orange Team',
            players: game.orangeTeam,
            playerPoints: game.playerPoints,
            color: const Color(0xFFFF6A00),
          ),
          const SizedBox(height: 10),
          SavedTeamRow(
            title: 'Black Team',
            players: game.blackTeam,
            playerPoints: game.playerPoints,
            color: const Color(0xFF8D93A6),
          ),
        ],
      ),
    );
  }
}