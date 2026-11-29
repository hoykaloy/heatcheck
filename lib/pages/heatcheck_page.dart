import 'dart:async';

import 'package:flutter/material.dart';
import 'package:heatcheck/pages/edit_roster_page.dart';
import 'package:heatcheck/pages/game_history_page.dart';

enum _PlayerStat {
  offensiveRebound,
  defensiveRebound,
  assist,
  steal,
  turnover,
  block,
  foul,
  score,
}

extension _PlayerStatExtension on _PlayerStat {
  String get label {
    return switch (this) {
      _PlayerStat.offensiveRebound => 'ORs',
      _PlayerStat.defensiveRebound => 'DRs',
      _PlayerStat.assist => 'Assts',
      _PlayerStat.steal => 'Stls',
      _PlayerStat.turnover => 'TOs',
      _PlayerStat.block => 'Blks',
      _PlayerStat.foul => 'Fouls',
      _PlayerStat.score => 'Pts',
    };
  }
}

class HeatcheckPage extends StatefulWidget {
  const HeatcheckPage({super.key});

  @override
  State<HeatcheckPage> createState() => _HeatcheckPageState();
}

class _HeatcheckPageState extends State<HeatcheckPage> {
  static const Color _backgroundColor = Color(0xFF090A0F);
  static const Color _surfaceColor = Color(0xFF151821);
  static const Color _surfaceHighlightColor = Color(0xFF202430);
  static const Color _team1Color = Color(0xFFFF6A00);
  static const Color _team2Color = Color(0xFFFF6A00);
  static const Color _mutedTextColor = Color(0xFF9A9EAA);

  final RosterController _rosterController = RosterController.instance;
  final Object _statSelectionTapRegionGroup = Object();
  final List<String> _team1Players = [];
  final List<String> _team2Players = [];
  final Map<String, int> _playerPoints = {};
  final Map<String, Map<_PlayerStat, int>> _playerStats = {};

  Timer? _gameTimer;

  int _team1Score = 0;
  int _team2Score = 0;
  int _remainingSeconds = 10 * 60;

  bool _clockRunning = false;
  bool _gameStarted = false;
  bool _gameEnded = false;

  _PlayerStat? _selectedStat;

  @override
  void initState() {
    super.initState();
    _rosterController.addListener(_syncRosterPlayers);
    _rosterController.load();
    _syncRosterPlayers();
  }

  @override
  void dispose() {
    _rosterController.removeListener(_syncRosterPlayers);
    _gameTimer?.cancel();
    super.dispose();
  }

  void _syncRosterPlayers() {
    if (!mounted) {
      return;
    }

    final insidePlayers = _rosterController.insidePlayers;
    final outsidePlayers = _rosterController.outsidePlayers;
    final activePlayers = {
      ...insidePlayers,
      ...outsidePlayers,
    };

    setState(() {
      _team1Players
        ..clear()
        ..addAll(insidePlayers);

      _team2Players
        ..clear()
        ..addAll(outsidePlayers);

      _playerPoints.removeWhere(
        (player, points) => !activePlayers.contains(player),
      );

      _playerStats.removeWhere(
        (player, stats) => !activePlayers.contains(player),
      );

      for (final player in activePlayers) {
        _playerPoints.putIfAbsent(player, () => 0);
        _playerStats.putIfAbsent(
          player,
          () => {
            for (final stat in _PlayerStat.values) stat: 0,
          },
        );
      }
    });
  }

  void _selectStat(_PlayerStat stat) {
    setState(() {
      _selectedStat = stat;
    });
  }

  void _clearSelectedStat() {
    if (_selectedStat == null) {
      return;
    }

    setState(() {
      _selectedStat = null;
    });
  }

  void _addSelectedStatToPlayer(String player, bool isTeam1) {
    final selectedStat = _selectedStat;

    if (selectedStat == null) {
      return;
    }

    setState(() {
      final stats = _playerStats.putIfAbsent(
        player,
        () => {
          for (final stat in _PlayerStat.values) stat: 0,
        },
      );

      stats[selectedStat] = (stats[selectedStat] ?? 0) + 1;

      if (selectedStat == _PlayerStat.score) {
        _playerPoints[player] = (_playerPoints[player] ?? 0) + 1;

        if (isTeam1) {
          _team1Score++;
        } else {
          _team2Score++;
        }
      }

      _selectedStat = null;
    });
  }

  void _toggleClock() {
    if (_gameEnded) {
      return;
    }

    if (_clockRunning) {
      _pauseClock();
    } else {
      _startClock();
    }
  }

  void _startClock() {
    if (_remainingSeconds <= 0 || _gameEnded) {
      return;
    }

    _gameTimer?.cancel();

    setState(() {
      _clockRunning = true;
      _gameStarted = true;
    });

    _gameTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (_remainingSeconds <= 1) {
        timer.cancel();

        setState(() {
          _remainingSeconds = 0;
          _clockRunning = false;
        });

        _showTimeExpiredMessage();
        return;
      }

      setState(() {
        _remainingSeconds--;
      });
    });
  }

  void _pauseClock() {
    _gameTimer?.cancel();

    setState(() {
      _clockRunning = false;
    });
  }

  Future<void> _endGame() async {
    if (_gameEnded) {
      return;
    }

    final wasClockRunning = _clockRunning;

    _gameTimer?.cancel();

    setState(() {
      _clockRunning = false;
    });

    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: _surfaceColor,
          title: const Text(
            'Save this game?',
            style: TextStyle(
              color: Colors.white,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('No'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Yes'),
            ),
          ],
        );
      },
    );

    if (!mounted) {
      return;
    }

    if (result == null) {
      if (wasClockRunning) {
        _startClock();
      }

      return;
    }

    if (result) {
      final savedAt = DateTime.now();

      try {
        await GameHistoryStorage.addGame(
          GameHistoryRecord(
            id: savedAt.microsecondsSinceEpoch.toString(),
            savedAt: savedAt,
            team1Name: 'Inside',
            team2Name: 'Outside',
            team1Score: _team1Score,
            team2Score: _team2Score,
            team1Players: List<String>.from(_team1Players),
            team2Players: List<String>.from(_team2Players),
          ),
        );
      } catch (error, stackTrace) {
        debugPrint('Game save failed: $error');
        debugPrintStack(stackTrace: stackTrace);

        if (!mounted) {
          return;
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('The game could not be saved: $error'),
          ),
        );

        if (wasClockRunning) {
          _startClock();
        }

        return;
      }
    }

    if (!mounted) {
      return;
    }

    _resetGame();
  }

  Future<void> _confirmNoSaveReset() async {
    final wasClockRunning = _clockRunning;

    _gameTimer?.cancel();

    setState(() {
      _clockRunning = false;
    });

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: _surfaceColor,
          title: const Text(
            'Are you sure?',
            style: TextStyle(
              color: Colors.white,
            ),
          ),
          content: const Text(
            'This game will reset without being saved.',
            style: TextStyle(
              color: _mutedTextColor,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Reset'),
            ),
          ],
        );
      },
    );

    if (!mounted) {
      return;
    }

    if (confirmed == true) {
      _resetGame();
      return;
    }

    if (wasClockRunning) {
      _startClock();
    }
  }

  void _resetGame() {
    _gameTimer?.cancel();

    setState(() {
      _team1Score = 0;
      _team2Score = 0;
      _remainingSeconds = 10 * 60;
      _clockRunning = false;
      _gameStarted = false;
      _gameEnded = false;
      _selectedStat = null;

      for (final player in _playerPoints.keys) {
        _playerPoints[player] = 0;
      }

      for (final stats in _playerStats.values) {
        for (final stat in _PlayerStat.values) {
          stats[stat] = 0;
        }
      }
    });
  }

  void _showTimeExpiredMessage() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Time expired.'),
      ),
    );
  }

  String get _formattedClock {
    final minutes = _remainingSeconds ~/ 60;
    final seconds = _remainingSeconds % 60;

    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        backgroundColor: _backgroundColor,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/heat_check_logo.png',
              width: 34,
              height: 34,
              fit: BoxFit.contain,
            ),
            const SizedBox(width: 10),
            const Text(
              'Heat Check',
              style: TextStyle(
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            _buildScoreboard(),
            _buildStatSelector(),
            Expanded(
              child: _buildTeamLists(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScoreboard() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      padding: const EdgeInsets.fromLTRB(12, 18, 12, 14),
      decoration: BoxDecoration(
        color: _surfaceColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFF252935),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _TeamScoreDisplay(
                  teamName: 'INSIDE',
                  score: _team1Score,
                  teamColor: _team1Color,
                  alignment: CrossAxisAlignment.start,
                ),
              ),
              _ClockDisplay(
                formattedClock: _formattedClock,
                clockRunning: _clockRunning,
                gameEnded: _gameEnded,
              ),
              Expanded(
                child: _TeamScoreDisplay(
                  teamName: 'OUTSIDE',
                  score: _team2Score,
                  teamColor: _team2Color,
                  alignment: CrossAxisAlignment.end,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: 190,
            child: FilledButton.icon(
              onPressed:
                  _remainingSeconds == 0 || _gameEnded ? null : _toggleClock,
              style: FilledButton.styleFrom(
                backgroundColor:
                    _clockRunning ? _surfaceHighlightColor : _team1Color,
                foregroundColor: Colors.white,
                disabledBackgroundColor: _surfaceHighlightColor,
                disabledForegroundColor: _mutedTextColor,
                padding: const EdgeInsets.symmetric(vertical: 13),
              ),
              icon: Icon(
                _clockRunning ? Icons.pause_rounded : Icons.play_arrow_rounded,
              ),
              label: Text(
                _gameEnded
                    ? 'Game ended'
                    : _clockRunning
                        ? 'Pause'
                        : _gameStarted
                            ? 'Resume'
                            : 'Start Game',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _gameEnded ? null : _endGame,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.redAccent,
                    disabledForegroundColor: const Color(0xFF555A67),
                    side: BorderSide(
                      color: _gameEnded
                          ? const Color(0xFF343844)
                          : Colors.redAccent.withValues(alpha: 0.55),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(
                    Icons.stop_circle_outlined,
                    size: 19,
                  ),
                  label: const Text(
                    'End Game',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _confirmNoSaveReset,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(
                      color: Color(0xFF343844),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(
                    Icons.restart_alt_rounded,
                    size: 19,
                  ),
                  label: const Text(
                    'No Save Reset',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatSelector() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
      child: TapRegion(
        groupId: _statSelectionTapRegionGroup,
        onTapOutside: (_) => _clearSelectedStat(),
        child: Row(
          children: [
            Expanded(
              child: _StatIconButton(
                icon: Icons.vertical_align_top_rounded,
                label: 'Offensive rebound',
                selected: _selectedStat == _PlayerStat.offensiveRebound,
                onTap: () => _selectStat(_PlayerStat.offensiveRebound),
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: _StatIconButton(
                icon: Icons.vertical_align_bottom_rounded,
                label: 'Defensive rebound',
                selected: _selectedStat == _PlayerStat.defensiveRebound,
                onTap: () => _selectStat(_PlayerStat.defensiveRebound),
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: _StatIconButton(
                icon: Icons.handshake_rounded,
                label: 'Assist',
                selected: _selectedStat == _PlayerStat.assist,
                onTap: () => _selectStat(_PlayerStat.assist),
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: _StatIconButton(
                icon: Icons.swipe_rounded,
                label: 'Steal',
                selected: _selectedStat == _PlayerStat.steal,
                onTap: () => _selectStat(_PlayerStat.steal),
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: _StatIconButton(
                icon: Icons.sync_alt_rounded,
                label: 'Turnover',
                selected: _selectedStat == _PlayerStat.turnover,
                onTap: () => _selectStat(_PlayerStat.turnover),
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: _StatIconButton(
                icon: Icons.block_rounded,
                label: 'Block',
                selected: _selectedStat == _PlayerStat.block,
                onTap: () => _selectStat(_PlayerStat.block),
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: _StatIconButton(
                icon: Icons.warning_amber_rounded,
                label: 'Foul',
                selected: _selectedStat == _PlayerStat.foul,
                onTap: () => _selectStat(_PlayerStat.foul),
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: _StatIconButton(
                icon: Icons.sports_basketball_rounded,
                label: 'Score',
                selected: _selectedStat == _PlayerStat.score,
                onTap: () => _selectStat(_PlayerStat.score),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTeamLists() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _TeamPlayerList(
              teamName: 'INSIDE',
              players: _team1Players,
              teamColor: _team1Color,
              playerStats: _playerStats,
              tapRegionGroupId: _statSelectionTapRegionGroup,
              onPlayerTap: (player) => _addSelectedStatToPlayer(player, true),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _TeamPlayerList(
              teamName: 'OUTSIDE',
              players: _team2Players,
              teamColor: _team2Color,
              playerStats: _playerStats,
              tapRegionGroupId: _statSelectionTapRegionGroup,
              onPlayerTap: (player) => _addSelectedStatToPlayer(player, false),
            ),
          ),
        ],
      ),
    );
  }
}

class _TeamScoreDisplay extends StatelessWidget {
  final String teamName;
  final int score;
  final Color teamColor;
  final CrossAxisAlignment alignment;

  const _TeamScoreDisplay({
    required this.teamName,
    required this.score,
    required this.teamColor,
    required this.alignment,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: alignment,
      children: [
        Text(
          teamName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: teamColor,
            fontSize: 13,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          score.toString(),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 42,
            height: 1,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}

class _ClockDisplay extends StatelessWidget {
  final String formattedClock;
  final bool clockRunning;
  final bool gameEnded;

  const _ClockDisplay({
    required this.formattedClock,
    required this.clockRunning,
    required this.gameEnded,
  });

  @override
  Widget build(BuildContext context) {
    final status = switch ((gameEnded, clockRunning)) {
      (true, _) => 'FINAL',
      (false, true) => 'RUNNING',
      (false, false) => 'PAUSED',
    };

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        children: [
          Text(
            formattedClock,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 31,
              fontWeight: FontWeight.w900,
              fontFeatures: [
                FontFeature.tabularFigures(),
              ],
            ),
          ),
          const SizedBox(height: 5),
          Text(
            status,
            style: const TextStyle(
              color: Color(0xFF9A9EAA),
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatIconButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _StatIconButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      triggerMode: TooltipTriggerMode.longPress,
      preferBelow: false,
      child: Material(
        color: selected
            ? const Color(0xFFFF6A00)
            : const Color(0xFF151821),
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: selected
                    ? const Color(0xFFFF8A33)
                    : const Color(0xFF252935),
              ),
            ),
            child: Icon(
              icon,
              color: Colors.white,
              size: 18,
            ),
          ),
        ),
      ),
    );
  }
}

class _TeamPlayerList extends StatelessWidget {
  final String teamName;
  final List<String> players;
  final Color teamColor;
  final Map<String, Map<_PlayerStat, int>> playerStats;
  final Object tapRegionGroupId;
  final ValueChanged<String> onPlayerTap;

  const _TeamPlayerList({
    required this.teamName,
    required this.players,
    required this.teamColor,
    required this.playerStats,
    required this.tapRegionGroupId,
    required this.onPlayerTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF151821),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF252935),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
            child: Text(
              teamName,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: teamColor,
                fontSize: 12,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.1,
              ),
            ),
          ),
          const Divider(
            height: 1,
            thickness: 1,
            color: Color(0xFF252935),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 6),
              itemCount: players.length,
              separatorBuilder: (context, index) => const Divider(
                height: 1,
                thickness: 1,
                indent: 12,
                endIndent: 12,
                color: Color(0xFF202430),
              ),
              itemBuilder: (context, index) {
                final player = players[index];
                final stats = playerStats[player] ??
                    {
                      for (final stat in _PlayerStat.values) stat: 0,
                    };
                final recordedStats = [
                  for (final stat in _PlayerStat.values)
                    if ((stats[stat] ?? 0) > 0) stat,
                ];

                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 10,
                  ),
                  child: Column(
                    children: [
                      TapRegion(
                        groupId: tapRegionGroupId,
                        child: SizedBox(
                          width: double.infinity,
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () => onPlayerTap(player),
                              borderRadius: BorderRadius.circular(6),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 8,
                                ),
                                child: Text(
                                  player,
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (recordedStats.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        SizedBox(
                          width: double.infinity,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.center,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                for (
                                  var index = 0;
                                  index < recordedStats.length;
                                  index++
                                ) ...[
                                  if (index > 0) const SizedBox(width: 6),
                                  Text(
                                    '${stats[recordedStats[index]] ?? 0} ${recordedStats[index].label}',
                                    maxLines: 1,
                                    style: const TextStyle(
                                      color: Color(0xFF9A9EAA),
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}