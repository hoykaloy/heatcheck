import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum PlayerLocation {
  inside,
  outside,
  notIn,
}

extension PlayerLocationExtension on PlayerLocation {
  String get label {
    return switch (this) {
      PlayerLocation.inside => 'Inside',
      PlayerLocation.outside => 'Outside',
      PlayerLocation.notIn => 'Not In',
    };
  }
}

@immutable
class RosterPlayer {
  final String id;
  final String name;
  final PlayerLocation location;

  const RosterPlayer({
    required this.id,
    required this.name,
    required this.location,
  });

  RosterPlayer copyWith({
    String? id,
    String? name,
    PlayerLocation? location,
  }) {
    return RosterPlayer(
      id: id ?? this.id,
      name: name ?? this.name,
      location: location ?? this.location,
    );
  }

  Map<String, Object> toJson() {
    return {
      'id': id,
      'name': name,
      'location': location.name,
    };
  }

  factory RosterPlayer.fromJson(Map<String, dynamic> json) {
    final locationName = json['location'] as String? ?? '';

    return RosterPlayer(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      location: PlayerLocation.values.firstWhere(
        (location) => location.name == locationName,
        orElse: () => PlayerLocation.notIn,
      ),
    );
  }
}

@immutable
class PlayerSavedStats {
  final int games;
  final int points;
  final int offensiveRebounds;
  final int defensiveRebounds;
  final int assists;
  final int steals;
  final int turnovers;
  final int blocks;
  final int fouls;

  const PlayerSavedStats({
    this.games = 0,
    this.points = 0,
    this.offensiveRebounds = 0,
    this.defensiveRebounds = 0,
    this.assists = 0,
    this.steals = 0,
    this.turnovers = 0,
    this.blocks = 0,
    this.fouls = 0,
  });

  PlayerSavedStats add(PlayerSavedStats other) {
    return PlayerSavedStats(
      games: games + other.games,
      points: points + other.points,
      offensiveRebounds: offensiveRebounds + other.offensiveRebounds,
      defensiveRebounds: defensiveRebounds + other.defensiveRebounds,
      assists: assists + other.assists,
      steals: steals + other.steals,
      turnovers: turnovers + other.turnovers,
      blocks: blocks + other.blocks,
      fouls: fouls + other.fouls,
    );
  }
}

class RosterController extends ChangeNotifier {
  RosterController._();

  static final RosterController instance = RosterController._();

  static const String _storageKey = 'heatcheck_roster';

  final SharedPreferencesAsync _preferences = SharedPreferencesAsync();

  List<RosterPlayer> _players = const [];
  bool _isLoaded = false;

  List<RosterPlayer> get players => List.unmodifiable(_players);

  List<String> get mainRoster {
    return List.unmodifiable(_players.map((player) => player.name));
  }

  List<String> get insidePlayers {
    return List.unmodifiable(
      _players
          .where((player) => player.location == PlayerLocation.inside)
          .map((player) => player.name),
    );
  }

  List<String> get outsidePlayers {
    return List.unmodifiable(
      _players
          .where((player) => player.location == PlayerLocation.outside)
          .map((player) => player.name),
    );
  }

  List<String> get activePlayers {
    return List.unmodifiable([
      ...insidePlayers,
      ...outsidePlayers,
    ]);
  }

  bool get isLoaded => _isLoaded;

  Future<void> load() async {
    if (_isLoaded) {
      return;
    }

    final storedRoster = await _preferences.getString(_storageKey);

    if (storedRoster != null && storedRoster.isNotEmpty) {
      try {
        final decodedRoster = jsonDecode(storedRoster);

        if (decodedRoster case final List<dynamic> rosterList) {
          _players = rosterList
              .whereType<Map<String, dynamic>>()
              .map(RosterPlayer.fromJson)
              .where(
                (player) =>
                    player.id.isNotEmpty && player.name.trim().isNotEmpty,
              )
              .toList(growable: false);
        }
      } on FormatException {
        _players = const [];
      }
    }

    _isLoaded = true;
    notifyListeners();
  }

  Future<bool> addPlayer(String name) async {
    final trimmedName = name.trim();

    if (trimmedName.isEmpty) {
      return false;
    }

    final playerAlreadyExists = _players.any(
      (player) => player.name.toLowerCase() == trimmedName.toLowerCase(),
    );

    if (playerAlreadyExists) {
      return false;
    }

    final player = RosterPlayer(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: trimmedName,
      location: PlayerLocation.notIn,
    );

    _players = [
      ..._players,
      player,
    ];

    notifyListeners();
    await _save();

    return true;
  }

  Future<void> setPlayerLocation(
    String playerId,
    PlayerLocation location,
  ) async {
    _players = [
      for (final player in _players)
        if (player.id == playerId)
          player.copyWith(location: location)
        else
          player,
    ];

    notifyListeners();
    await _save();
  }

  Future<void> removePlayer(String playerId) async {
    _players = [
      for (final player in _players)
        if (player.id != playerId) player,
    ];

    notifyListeners();
    await _save();
  }

  Future<void> _save() async {
    final encodedRoster = jsonEncode(
      _players.map((player) => player.toJson()).toList(growable: false),
    );

    await _preferences.setString(_storageKey, encodedRoster);
  }
}

class EditRosterPage extends StatefulWidget {
  const EditRosterPage({super.key});

  @override
  State<EditRosterPage> createState() => _EditRosterPageState();
}

class _EditRosterPageState extends State<EditRosterPage> {
  static const Color _backgroundColor = Color(0xFF090A0F);
  static const Color _surfaceColor = Color(0xFF151821);
  static const Color _surfaceHighlightColor = Color(0xFF202430);
  static const Color _orangeColor = Color(0xFFFF6A00);
  static const Color _mutedTextColor = Color(0xFF9A9EAA);
  static const String _savedGamesStorageKey = 'heatcheck_saved_games';

  final RosterController _rosterController = RosterController.instance;
  final SharedPreferencesAsync _preferences = SharedPreferencesAsync();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  String _searchQuery = '';
  bool _isAddingPlayer = false;

  @override
  void initState() {
    super.initState();
    _rosterController.load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  List<RosterPlayer> get _filteredPlayers {
    final query = _searchQuery.trim().toLowerCase();

    if (query.isEmpty) {
      return _rosterController.players;
    }

    return _rosterController.players
        .where(
          (player) => player.name.toLowerCase().contains(query),
        )
        .toList(growable: false);
  }

  Future<void> _addSearchedPlayer() async {
    if (_isAddingPlayer) {
      return;
    }

    final playerName = _searchQuery.trim();

    if (playerName.isEmpty) {
      return;
    }

    setState(() {
      _isAddingPlayer = true;
    });

    final playerAdded = await _rosterController.addPlayer(playerName);

    if (!mounted) {
      return;
    }

    if (playerAdded) {
      _searchController.clear();

      setState(() {
        _searchQuery = '';
        _isAddingPlayer = false;
      });

      _searchFocusNode.unfocus();
      return;
    }

    setState(() {
      _isAddingPlayer = false;
    });
  }

  int _readStat(
    Map<String, dynamic> json,
    List<String> keys,
  ) {
    for (final key in keys) {
      final value = json[key];

      if (value is int) {
        return value;
      }

      if (value is num) {
        return value.toInt();
      }

      if (value is String) {
        final parsedValue = int.tryParse(value);

        if (parsedValue != null) {
          return parsedValue;
        }
      }
    }

    return 0;
  }

  String _readPlayerName(Map<String, dynamic> json) {
    for (final key in const [
      'name',
      'player',
      'playerName',
      'player_name',
    ]) {
      final value = json[key];

      if (value is String && value.trim().isNotEmpty) {
        return value.trim();
      }
    }

    return '';
  }

  PlayerSavedStats _statsFromJson(
    Map<String, dynamic> json, {
    required bool countGame,
  }) {
    final nestedStats = json['stats'];

    final statsJson = nestedStats is Map
        ? nestedStats.map(
            (key, value) => MapEntry(key.toString(), value),
          )
        : json;

    return PlayerSavedStats(
      games: countGame ? 1 : 0,
      points: _readStat(
        statsJson,
        const ['points', 'point', 'pts', 'score'],
      ),
      offensiveRebounds: _readStat(
        statsJson,
        const [
          'offensiveRebounds',
          'offensiveRebound',
          'offensive_rebounds',
          'offensive_rebound',
          'oreb',
          'ors',
        ],
      ),
      defensiveRebounds: _readStat(
        statsJson,
        const [
          'defensiveRebounds',
          'defensiveRebound',
          'defensive_rebounds',
          'defensive_rebound',
          'dreb',
          'drs',
        ],
      ),
      assists: _readStat(
        statsJson,
        const ['assists', 'assist', 'ast'],
      ),
      steals: _readStat(
        statsJson,
        const ['steals', 'steal', 'stl'],
      ),
      turnovers: _readStat(
        statsJson,
        const ['turnovers', 'turnover', 'tos', 'to'],
      ),
      blocks: _readStat(
        statsJson,
        const ['blocks', 'block', 'blk'],
      ),
      fouls: _readStat(
        statsJson,
        const ['fouls', 'foul', 'pf'],
      ),
    );
  }

  PlayerSavedStats _readStatsFromGame(
    dynamic game,
    String playerName,
  ) {
    if (game is! Map) {
      return const PlayerSavedStats();
    }

    final gameJson = game.map(
      (key, value) => MapEntry(key.toString(), value),
    );

    final normalizedPlayerName = playerName.trim().toLowerCase();
    var gameStats = const PlayerSavedStats();
    var playerFound = false;

    final playerStats = gameJson['playerStats'];

    if (playerStats is Map) {
      for (final entry in playerStats.entries) {
        final entryName = entry.key.toString().trim().toLowerCase();

        if (entryName != normalizedPlayerName || entry.value is! Map) {
          continue;
        }

        final statJson = (entry.value as Map).map(
          (key, value) => MapEntry(key.toString(), value),
        );

        gameStats = gameStats.add(
          _statsFromJson(
            statJson,
            countGame: true,
          ),
        );
        playerFound = true;
      }
    }

    for (final key in const [
      'players',
      'playerStatsList',
      'insidePlayers',
      'outsidePlayers',
      'team1Players',
      'team2Players',
    ]) {
      final players = gameJson[key];

      if (players is! List) {
        continue;
      }

      for (final playerData in players) {
        if (playerData is String) {
          if (!playerFound &&
              playerData.trim().toLowerCase() == normalizedPlayerName) {
            gameStats = gameStats.add(
              const PlayerSavedStats(games: 1),
            );
            playerFound = true;
          }

          continue;
        }

        if (playerData is! Map) {
          continue;
        }

        final playerJson = playerData.map(
          (key, value) => MapEntry(key.toString(), value),
        );

        if (_readPlayerName(playerJson).toLowerCase() != normalizedPlayerName) {
          continue;
        }

        gameStats = gameStats.add(
          _statsFromJson(
            playerJson,
            countGame: !playerFound,
          ),
        );
        playerFound = true;
      }
    }

    return gameStats;
  }

  Future<PlayerSavedStats> _loadPlayerSavedStats(
    String playerName,
  ) async {
    final storedGames = await _preferences.getString(_savedGamesStorageKey);

    if (storedGames == null || storedGames.isEmpty) {
      return const PlayerSavedStats();
    }

    try {
      final decodedGames = jsonDecode(storedGames);

      final games = switch (decodedGames) {
        final List<dynamic> gameList => gameList,
        final Map<String, dynamic> gameMap
            when gameMap['games'] is List<dynamic> =>
          gameMap['games'] as List<dynamic>,
        final Map<String, dynamic> gameMap => [gameMap],
        _ => const <dynamic>[],
      };

      var totalStats = const PlayerSavedStats();

      for (final game in games) {
        totalStats = totalStats.add(
          _readStatsFromGame(game, playerName),
        );
      }

      return totalStats;
    } on FormatException {
      return const PlayerSavedStats();
    }
  }

  Future<void> _showPlayerStats(RosterPlayer player) async {
    final stats = await _loadPlayerSavedStats(player.name);

    if (!mounted) {
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxWidth: 420),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: _surfaceColor,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: _surfaceHighlightColor,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.query_stats_rounded,
                      color: _orangeColor,
                      size: 26,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        player.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        Navigator.of(dialogContext).pop();
                      },
                      icon: const Icon(Icons.close_rounded),
                      color: _mutedTextColor,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'SAVED GAME STATS',
                  style: TextStyle(
                    color: _mutedTextColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 16),
                _PlayerStatGrid(stats: stats),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        backgroundColor: _backgroundColor,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Edit Roster',
          style: TextStyle(
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: AnimatedBuilder(
          animation: _rosterController,
          builder: (context, child) {
            if (!_rosterController.isLoaded) {
              return const Center(
                child: CircularProgressIndicator(
                  color: _orangeColor,
                ),
              );
            }

            final filteredPlayers = _filteredPlayers;

            return CustomScrollView(
              keyboardDismissBehavior:
                  ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                  sliver: SliverToBoxAdapter(
                    child: _RosterSearchCard(
                      controller: _searchController,
                      focusNode: _searchFocusNode,
                      onChanged: (query) {
                        setState(() {
                          _searchQuery = query;
                        });
                      },
                      onClear: () {
                        _searchController.clear();
                        setState(() {
                          _searchQuery = '';
                        });
                        _searchFocusNode.requestFocus();
                      },
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
                  sliver: SliverToBoxAdapter(
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'MAIN ROSTER',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                        Text(
                          '${_rosterController.players.length} players',
                          style: const TextStyle(
                            color: _mutedTextColor,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_rosterController.players.isEmpty &&
                    _searchQuery.trim().isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: _EmptyRoster(),
                  )
                else if (filteredPlayers.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _NoSearchResults(
                      playerName: _searchQuery.trim(),
                      isAddingPlayer: _isAddingPlayer,
                      onAddPlayer: _addSearchedPlayer,
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    sliver: SliverList.separated(
                      itemCount: filteredPlayers.length,
                      separatorBuilder: (context, index) {
                        return const SizedBox(height: 10);
                      },
                      itemBuilder: (context, index) {
                        final player = filteredPlayers[index];

                        return Dismissible(
                          key: ValueKey(player.id),
                          direction: DismissDirection.endToStart,
                          background: const SizedBox.shrink(),
                          secondaryBackground: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.symmetric(horizontal: 22),
                            decoration: BoxDecoration(
                              color: Colors.redAccent,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: const Icon(
                              Icons.delete_rounded,
                              color: Colors.white,
                            ),
                          ),
                          confirmDismiss: (direction) async {
                            return await showDialog<bool>(
                                  context: context,
                                  builder: (dialogContext) {
                                    return AlertDialog(
                                      backgroundColor: _surfaceColor,
                                      surfaceTintColor: Colors.transparent,
                                      title: const Text(
                                        'Delete player?',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      content: Text(
                                        'All data for ${player.name} will be deleted. This cannot be undone.',
                                        style: const TextStyle(
                                          color: _mutedTextColor,
                                          height: 1.4,
                                        ),
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () {
                                            Navigator.of(dialogContext)
                                                .pop(false);
                                          },
                                          child: const Text('Cancel'),
                                        ),
                                        FilledButton(
                                          onPressed: () {
                                            Navigator.of(dialogContext)
                                                .pop(true);
                                          },
                                          style: FilledButton.styleFrom(
                                            backgroundColor: Colors.redAccent,
                                            foregroundColor: Colors.white,
                                          ),
                                          child: const Text('Delete'),
                                        ),
                                      ],
                                    );
                                  },
                                ) ??
                                false;
                          },
                          onDismissed: (direction) {
                            _rosterController.removePlayer(player.id);
                          },
                          child: _PlayerRosterCard(
                            player: player,
                            onTap: () => _showPlayerStats(player),
                            onLocationChanged: (location) {
                              _rosterController.setPlayerLocation(
                                player.id,
                                location,
                              );
                            },
                          ),
                        );
                      },
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _RosterSearchCard extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const _RosterSearchCard({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: _EditRosterPageState._surfaceColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _EditRosterPageState._surfaceHighlightColor,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: TextField(
          controller: controller,
          focusNode: focusNode,
          textInputAction: TextInputAction.search,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
          decoration: InputDecoration(
            labelText: 'Search roster',
            labelStyle: const TextStyle(
              color: _EditRosterPageState._mutedTextColor,
            ),
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: _EditRosterPageState._orangeColor,
            ),
            suffixIcon: ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (context, value, child) {
                if (value.text.isEmpty) {
                  return const SizedBox.shrink();
                }

                return IconButton(
                  onPressed: onClear,
                  icon: const Icon(Icons.close_rounded),
                  color: _EditRosterPageState._mutedTextColor,
                );
              },
            ),
            filled: true,
            fillColor: _EditRosterPageState._backgroundColor,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: _EditRosterPageState._surfaceHighlightColor,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(
                color: _EditRosterPageState._orangeColor,
                width: 1.5,
              ),
            ),
          ),
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class _PlayerRosterCard extends StatelessWidget {
  final RosterPlayer player;
  final VoidCallback onTap;
  final ValueChanged<PlayerLocation> onLocationChanged;

  const _PlayerRosterCard({
    required this.player,
    required this.onTap,
    required this.onLocationChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _EditRosterPageState._surfaceColor,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: _EditRosterPageState._surfaceHighlightColor,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Text(
                      player.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 184,
                  child: SegmentedButton<PlayerLocation>(
                    segments: const [
                      ButtonSegment<PlayerLocation>(
                        value: PlayerLocation.inside,
                        label: Text('Inside'),
                      ),
                      ButtonSegment<PlayerLocation>(
                        value: PlayerLocation.outside,
                        label: Text('Outside'),
                      ),
                      ButtonSegment<PlayerLocation>(
                        value: PlayerLocation.notIn,
                        label: Text('Not In'),
                      ),
                    ],
                    selected: {player.location},
                    showSelectedIcon: false,
                    style: ButtonStyle(
                      visualDensity: VisualDensity.compact,
                      minimumSize: const WidgetStatePropertyAll(
                        Size(0, 36),
                      ),
                      padding: const WidgetStatePropertyAll(
                        EdgeInsets.symmetric(horizontal: 6),
                      ),
                      foregroundColor:
                          WidgetStateProperty.resolveWith((states) {
                        if (states.contains(WidgetState.selected)) {
                          return Colors.white;
                        }

                        return _EditRosterPageState._mutedTextColor;
                      }),
                      backgroundColor:
                          WidgetStateProperty.resolveWith((states) {
                        if (states.contains(WidgetState.selected)) {
                          return _EditRosterPageState._orangeColor;
                        }

                        return _EditRosterPageState._backgroundColor;
                      }),
                      side: WidgetStateProperty.all(
                        const BorderSide(
                          color: _EditRosterPageState._surfaceHighlightColor,
                        ),
                      ),
                      textStyle: WidgetStateProperty.all(
                        const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    onSelectionChanged: (selection) {
                      onLocationChanged(selection.first);
                    },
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

class _PlayerStatGrid extends StatelessWidget {
  final PlayerSavedStats stats;

  const _PlayerStatGrid({
    required this.stats,
  });

  @override
  Widget build(BuildContext context) {
    final statItems = [
      ('Games', stats.games),
      ('Points', stats.points),
      ('ORs', stats.offensiveRebounds),
      ('DRs', stats.defensiveRebounds),
      ('Assists', stats.assists),
      ('Steals', stats.steals),
      ('TOs', stats.turnovers),
      ('Blocks', stats.blocks),
      ('Fouls', stats.fouls),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: statItems.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 1.35,
      ),
      itemBuilder: (context, index) {
        final stat = statItems[index];

        return Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            color: _EditRosterPageState._backgroundColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _EditRosterPageState._surfaceHighlightColor,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                stat.$2.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                stat.$1,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _EditRosterPageState._mutedTextColor,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _EmptyRoster extends StatelessWidget {
  const _EmptyRoster();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.fromLTRB(32, 48, 32, 120),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.groups_outlined,
            color: _EditRosterPageState._mutedTextColor,
            size: 56,
          ),
          SizedBox(height: 16),
          Text(
            'No players added',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Add a player to begin building your roster.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _EditRosterPageState._mutedTextColor,
              fontSize: 14,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _NoSearchResults extends StatelessWidget {
  final String playerName;
  final bool isAddingPlayer;
  final VoidCallback onAddPlayer;

  const _NoSearchResults({
    required this.playerName,
    required this.isAddingPlayer,
    required this.onAddPlayer,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 48, 32, 120),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.search_off_rounded,
            color: _EditRosterPageState._mutedTextColor,
            size: 56,
          ),
          const SizedBox(height: 16),
          const Text(
            'No players found',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'No players match "$playerName".',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _EditRosterPageState._mutedTextColor,
              fontSize: 14,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: isAddingPlayer ? null : onAddPlayer,
            style: FilledButton.styleFrom(
              backgroundColor: _EditRosterPageState._orangeColor,
              foregroundColor: Colors.white,
              disabledBackgroundColor:
                  _EditRosterPageState._surfaceHighlightColor,
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 14,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: isAddingPlayer
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.person_add_alt_1_rounded),
            label: Text(
              isAddingPlayer
                  ? 'Adding...'
                  : 'Add "$playerName" to roster',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}