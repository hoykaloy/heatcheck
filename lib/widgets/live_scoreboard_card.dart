import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class LiveScoreboardCard extends StatefulWidget {
  final int orangeScore;
  final int blackScore;
  final VoidCallback onReset;

  const LiveScoreboardCard({
    super.key,
    required this.orangeScore,
    required this.blackScore,
    required this.onReset,
  });

  @override
  State<LiveScoreboardCard> createState() => _LiveScoreboardCardState();
}

class _LiveScoreboardCardState extends State<LiveScoreboardCard> {
  static const int _defaultTimerSeconds = 600;

  Timer? _timer;
  int _timerSeconds = _defaultTimerSeconds;
  int _resetTimerSeconds = _defaultTimerSeconds;
  bool _isTimerRunning = false;

  String get _formattedTimer {
    final minutes = _timerSeconds ~/ 60;
    final seconds = _timerSeconds % 60;

    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  void _startTimer() {
    if (_isTimerRunning || _timerSeconds == 0) {
      return;
    }

    setState(() {
      _isTimerRunning = true;
    });

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_timerSeconds <= 1) {
        timer.cancel();

        setState(() {
          _timerSeconds = 0;
          _isTimerRunning = false;
        });

        return;
      }

      setState(() {
        _timerSeconds--;
      });
    });
  }

  void _stopTimer() {
    _timer?.cancel();

    setState(() {
      _isTimerRunning = false;
    });
  }

  void _resetTimer() {
    _timer?.cancel();

    setState(() {
      _timerSeconds = _resetTimerSeconds;
      _isTimerRunning = false;
    });
  }

  Future<void> _setTimer() async {
    final minutesController = TextEditingController(
      text: (_timerSeconds ~/ 60).toString(),
    );
    final secondsController = TextEditingController(
      text: (_timerSeconds % 60).toString().padLeft(2, '0'),
    );

    final selectedSeconds = await showDialog<int>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF141722),
          title: const Text(
            'Set Timer',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
            ),
          ),
          content: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: minutesController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Minutes',
                    labelStyle: TextStyle(color: Color(0xFF8D93A6)),
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  ':',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Expanded(
                child: TextField(
                  controller: secondsController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(2),
                  ],
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Seconds',
                    labelStyle: TextStyle(color: Color(0xFF8D93A6)),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final minutes =
                    int.tryParse(minutesController.text.trim()) ?? 0;
                final seconds =
                    int.tryParse(secondsController.text.trim()) ?? 0;
                final totalSeconds = (minutes * 60) + seconds.clamp(0, 59);

                Navigator.of(context).pop(totalSeconds);
              },
              child: const Text('Set'),
            ),
          ],
        );
      },
    );

    minutesController.dispose();
    secondsController.dispose();

    if (selectedSeconds == null) {
      return;
    }

    _timer?.cancel();

    setState(() {
      _timerSeconds = selectedSeconds;
      _resetTimerSeconds = selectedSeconds;
      _isTimerRunning = false;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF141722),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'LIVE SCOREBOARD',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              TextButton(
                onPressed: widget.onReset,
                child: const Text('Reset Score'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _ScoreDisplay(
                  teamName: 'Team 1',
                  score: widget.orangeScore,
                  color: const Color(0xFFFF6A00),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  '-',
                  style: TextStyle(
                    color: Color(0xFF8D93A6),
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Expanded(
                child: _ScoreDisplay(
                  teamName: 'Team 2',
                  score: widget.blackScore,
                  color: Colors.black,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFF090A0F),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: const Color(0xFF2A2E3A),
              ),
            ),
            child: Column(
              children: [
                const Text(
                  'GAME CLOCK',
                  style: TextStyle(
                    color: Color(0xFF8D93A6),
                    fontSize: 11,
                    letterSpacing: 1.8,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _formattedTimer,
                  style: const TextStyle(
                    color: Color(0xFFFFD166),
                    fontSize: 46,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 3,
                    fontFeatures: [
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: _setTimer,
                      child: const Text('Set'),
                    ),
                    OutlinedButton(
                      onPressed: _resetTimer,
                      child: const Text('Reset'),
                    ),
                    FilledButton(
                      onPressed: _isTimerRunning ? null : _startTimer,
                      child: const Text('Start'),
                    ),
                    FilledButton.tonal(
                      onPressed: _isTimerRunning ? _stopTimer : null,
                      child: const Text('Stop'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ScoreDisplay extends StatelessWidget {
  final String teamName;
  final int score;
  final Color color;

  const _ScoreDisplay({
    required this.teamName,
    required this.score,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 38,
          height: 38,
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
        const SizedBox(height: 8),
        Text(
          teamName,
          style: const TextStyle(
            color: Color(0xFF8D93A6),
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '$score',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 42,
            fontWeight: FontWeight.w900,
            fontFeatures: [
              FontFeature.tabularFigures(),
            ],
          ),
        ),
      ],
    );
  }
}