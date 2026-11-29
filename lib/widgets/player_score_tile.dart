import 'package:flutter/material.dart';

class PlayerScoreTile extends StatelessWidget {
  final String player;
  final int points;
  final VoidCallback onTap;

  const PlayerScoreTile({
    super.key,
    required this.player,
    required this.points,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      child: Material(
        color: const Color(0xFF0D0F16),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFF202332)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.person,
                  color: Color(0xFF8D93A6),
                  size: 17,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    player,
                    style: const TextStyle(
                      color: Color(0xFFADB3C7),
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 7),
                Text(
                  '$points pts',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}