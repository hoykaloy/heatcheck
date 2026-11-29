import 'package:flutter/material.dart';

class TeamPickerCard extends StatelessWidget {
  final String title;
  final int teamScore;
  final List<String> players;
  final Map<String, int> playerPoints;
  final Color color;
  final ValueChanged<String> onPlayerTap;

  const TeamPickerCard({
    super.key,
    required this.title,
    required this.teamScore,
    required this.players,
    required this.playerPoints,
    required this.color,
    required this.onPlayerTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF141722),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: color == Colors.black
                      ? Border.all(
                          color: const Color(0xFF8D93A6),
                        )
                      : null,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                '$teamScore',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (players.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'No players assigned',
                style: TextStyle(
                  color: Color(0xFF8D93A6),
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            )
          else
            ...players.map(
              (player) => InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => onPlayerTap(player),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          player,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Text(
                        '${playerPoints[player] ?? 0} pts',
                        style: const TextStyle(
                          color: Color(0xFF8D93A6),
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}