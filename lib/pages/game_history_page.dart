import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

@immutable
class GameHistoryRecord {
  final String id;
  final DateTime savedAt;
  final String team1Name;
  final String team2Name;
  final int team1Score;
  final int team2Score;
  final List<String> team1Players;
  final List<String> team2Players;

  const GameHistoryRecord({
    required this.id,
    required this.savedAt,
    required this.team1Name,
    required this.team2Name,
    required this.team1Score,
    required this.team2Score,
    required this.team1Players,
    required this.team2Players,
  });

  bool get isTie => team1Score == team2Score;

  bool get team1Won => team1Score > team2Score;

  bool get team2Won => team2Score > team1Score;

  String get winningTeamName {
    if (isTie) {
      return 'Tie Game';
    }

    return team1Won ? team1Name : team2Name;
  }

  int get winningScore {
    if (isTie) {
      return team1Score;
    }

    return team1Won ? team1Score : team2Score;
  }

  int get losingScore {
    if (isTie) {
      return team2Score;
    }

    return team1Won ? team2Score : team1Score;
  }

  List<String> get winningPlayers {
    if (isTie) {
      return [...team1Players, ...team2Players];
    }

    return team1Won ? team1Players : team2Players;
  }

  String get losingTeamName {
    if (isTie) {
      return 'Tie';
    }

    return team1Won ? team2Name : team1Name;
  }

  List<String> get losingPlayers {
    if (isTie) {
      return const [];
    }

    return team1Won ? team2Players : team1Players;
  }

  Map<String, Object> toJson() {
    return {
      'id': id,
      'savedAt': savedAt.toIso8601String(),
      'team1Name': team1Name,
      'team2Name': team2Name,
      'team1Score': team1Score,
      'team2Score': team2Score,
      'team1Players': team1Players,
      'team2Players': team2Players,
    };
  }

  factory GameHistoryRecord.fromJson(Map<String, dynamic> json) {
    final savedAtValue =
        json['savedAt'] ??
        json['saved_at'] ??
        json['timestamp'] ??
        json['date'];

    final parsedDate = DateTime.tryParse(savedAtValue?.toString() ?? '');

    return GameHistoryRecord(
      id:
          json['id']?.toString() ??
          parsedDate?.millisecondsSinceEpoch.toString() ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      savedAt: parsedDate ?? DateTime.now(),
      team1Name:
          json['team1Name']?.toString() ??
          json['insideTeamName']?.toString() ??
          json['orangeTeamName']?.toString() ??
          'Inside',
      team2Name:
          json['team2Name']?.toString() ??
          json['outsideTeamName']?.toString() ??
          json['blackTeamName']?.toString() ??
          'Outside',
      team1Score: _readInt(
        json['team1Score'] ??
            json['insideTeamScore'] ??
            json['insideScore'] ??
            json['orangeTeamScore'] ??
            json['orangeScore'],
      ),
      team2Score: _readInt(
        json['team2Score'] ??
            json['outsideTeamScore'] ??
            json['outsideScore'] ??
            json['blackTeamScore'] ??
            json['blackScore'],
      ),
      team1Players: _readPlayers(
        json['team1Players'] ??
            json['insideTeamPlayers'] ??
            json['insidePlayers'] ??
            json['orangeTeamPlayers'] ??
            json['orangeTeam'],
      ),
      team2Players: _readPlayers(
        json['team2Players'] ??
            json['outsideTeamPlayers'] ??
            json['outsidePlayers'] ??
            json['blackTeamPlayers'] ??
            json['blackTeam'],
      ),
    );
  }

  static int _readInt(dynamic value) {
    if (value is int) {
      return value;
    }

    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static List<String> _readPlayers(dynamic value) {
    if (value is! List) {
      return const [];
    }

    return value
        .map((player) {
          if (player is Map) {
            return player['name']?.toString() ?? '';
          }

          return player.toString();
        })
        .map((player) => player.trim())
        .where((player) => player.isNotEmpty)
        .toList(growable: false);
  }
}

class GameHistoryStorage {
  const GameHistoryStorage._();

  static const String defaultStorageKey = 'saved_games';

  static final ValueNotifier<int> changes = ValueNotifier<int>(0);

  static Future<List<GameHistoryRecord>> loadGames({
    String storageKey = defaultStorageKey,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final storedValue = preferences.get(storageKey);

    if (storedValue == null) {
      return <GameHistoryRecord>[];
    }

    if (storedValue is List<String>) {
      return _decodeGames(storedValue);
    }

    if (storedValue is String) {
      final games = _decodeJsonString(storedValue);

      await _writeGames(
        preferences,
        games,
        storageKey: storageKey,
      );

      return games;
    }

    await preferences.remove(storageKey);
    return <GameHistoryRecord>[];
  }

  static Future<void> saveGames(
    List<GameHistoryRecord> games, {
    String storageKey = defaultStorageKey,
  }) async {
    final preferences = await SharedPreferences.getInstance();

    await _writeGames(
      preferences,
      games,
      storageKey: storageKey,
    );

    changes.value++;
  }

  static Future<void> addGame(
    GameHistoryRecord game, {
    String storageKey = defaultStorageKey,
  }) async {
    final games = await loadGames(storageKey: storageKey);

    games
      ..removeWhere((savedGame) => savedGame.id == game.id)
      ..add(game)
      ..sort((a, b) => b.savedAt.compareTo(a.savedAt));

    await saveGames(
      games,
      storageKey: storageKey,
    );
  }

  static Future<void> _writeGames(
    SharedPreferences preferences,
    List<GameHistoryRecord> games, {
    required String storageKey,
  }) async {
    final encodedGames = games
        .map((game) => jsonEncode(game.toJson()))
        .toList(growable: false);

    final existingValue = preferences.get(storageKey);

    if (existingValue != null && existingValue is! List<String>) {
      final removed = await preferences.remove(storageKey);

      if (!removed) {
        throw StateError('The existing game history could not be replaced.');
      }
    }

    final saved = await preferences.setStringList(
      storageKey,
      encodedGames,
    );

    if (!saved) {
      throw StateError('Game history could not be saved.');
    }

    await preferences.reload();

    final verifiedValue = preferences.getStringList(storageKey);

    if (verifiedValue == null ||
        verifiedValue.length != encodedGames.length ||
        !_sameEncodedGames(verifiedValue, encodedGames)) {
      throw StateError('Game history could not be verified after saving.');
    }
  }

  static bool _sameEncodedGames(
    List<String> first,
    List<String> second,
  ) {
    if (first.length != second.length) {
      return false;
    }

    for (var index = 0; index < first.length; index++) {
      if (first[index] != second[index]) {
        return false;
      }
    }

    return true;
  }

  static List<GameHistoryRecord> _decodeJsonString(
    String encodedJson,
  ) {
    if (encodedJson.trim().isEmpty) {
      return <GameHistoryRecord>[];
    }

    try {
      final decoded = jsonDecode(encodedJson);

      if (decoded is List) {
        final games = decoded
            .whereType<Map>()
            .map(
              (game) => GameHistoryRecord.fromJson(
                Map<String, dynamic>.from(game),
              ),
            )
            .toList();

        games.sort((a, b) => b.savedAt.compareTo(a.savedAt));
        return games;
      }

      if (decoded is Map) {
        return [
          GameHistoryRecord.fromJson(
            Map<String, dynamic>.from(decoded),
          ),
        ];
      }
    } on FormatException {
      return <GameHistoryRecord>[];
    }

    return <GameHistoryRecord>[];
  }

  static List<GameHistoryRecord> _decodeGames(
    List<String> encodedGames,
  ) {
    final games = <GameHistoryRecord>[];

    for (final encodedGame in encodedGames) {
      try {
        final decoded = jsonDecode(encodedGame);

        if (decoded is Map) {
          games.add(
            GameHistoryRecord.fromJson(
              Map<String, dynamic>.from(decoded),
            ),
          );
        }
      } on FormatException {
        continue;
      }
    }

    games.sort((a, b) => b.savedAt.compareTo(a.savedAt));
    return games;
  }
}

class GameHistoryPage extends StatefulWidget {
  final String storageKey;

  const GameHistoryPage({
    super.key,
    this.storageKey = GameHistoryStorage.defaultStorageKey,
  });

  @override
  State<GameHistoryPage> createState() => _GameHistoryPageState();
}

class _GameHistoryPageState extends State<GameHistoryPage>
    with WidgetsBindingObserver {
  static const Color _backgroundColor = Color(0xFF090A0F);
  static const Color _surfaceColor = Color(0xFF151821);
  static const Color _orangeColor = Color(0xFFFF6A00);

  List<GameHistoryRecord> _games = const [];
  bool _isLoading = true;
  bool _isRefreshing = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    GameHistoryStorage.changes.addListener(_handleStorageChanged);
    _loadGames();
  }

  @override
  void didUpdateWidget(covariant GameHistoryPage oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.storageKey != widget.storageKey) {
      _loadGames();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadGames(showLoadingIndicator: false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    GameHistoryStorage.changes.removeListener(_handleStorageChanged);
    super.dispose();
  }

  void _handleStorageChanged() {
    _loadGames(showLoadingIndicator: false);
  }

  Future<void> _loadGames({
    bool showLoadingIndicator = true,
  }) async {
    if (_isRefreshing) {
      return;
    }

    _isRefreshing = true;

    if (showLoadingIndicator && mounted) {
      setState(() {
        _isLoading = true;
        _loadError = null;
      });
    }

    try {
      final games = await GameHistoryStorage.loadGames(
        storageKey: widget.storageKey,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _games = games;
        _isLoading = false;
        _loadError = null;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _loadError = 'Game history could not be loaded.';
        _isLoading = false;
      });
    } finally {
      _isRefreshing = false;
    }
  }

  Future<void> _deleteGame(GameHistoryRecord game) async {
    final originalGames = List<GameHistoryRecord>.from(_games);

    setState(() {
      _games = _games.where((item) => item.id != game.id).toList();
    });

    try {
      await GameHistoryStorage.saveGames(
        _games,
        storageKey: widget.storageKey,
      );

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Game deleted'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () async {
              await GameHistoryStorage.saveGames(
                originalGames,
                storageKey: widget.storageKey,
              );
            },
          ),
        ),
      );
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _games = originalGames;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('The game could not be deleted.'),
        ),
      );
    }
  }

  Future<void> _confirmClearHistory() async {
    final shouldClear = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: _surfaceColor,
          title: const Text('Clear game history?'),
          content: const Text(
            'All saved games will be permanently removed.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.redAccent,
              ),
              child: const Text('Clear History'),
            ),
          ],
        );
      },
    );

    if (shouldClear != true) {
      return;
    }

    final originalGames = List<GameHistoryRecord>.from(_games);

    setState(() {
      _games = const [];
    });

    try {
      await GameHistoryStorage.saveGames(
        const [],
        storageKey: widget.storageKey,
      );
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _games = originalGames;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Game history could not be cleared.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        backgroundColor: _backgroundColor,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Game History',
          style: TextStyle(
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          if (_games.isNotEmpty)
            IconButton(
              tooltip: 'Clear history',
              onPressed: _confirmClearHistory,
              icon: const Icon(Icons.delete_sweep_outlined),
            ),
        ],
      ),
      body: RefreshIndicator(
        color: _orangeColor,
        backgroundColor: _surfaceColor,
        onRefresh: () => _loadGames(showLoadingIndicator: false),
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: _orangeColor,
        ),
      );
    }

    if (_loadError != null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 120),
          Icon(
            Icons.error_outline_rounded,
            size: 64,
            color: Colors.redAccent.withValues(alpha: 0.85),
          ),
          const SizedBox(height: 18),
          Text(
            _loadError!,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 18),
          Center(
            child: FilledButton.icon(
              onPressed: _loadGames,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try Again'),
            ),
          ),
        ],
      );
    }

    if (_games.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: const [
          SizedBox(height: 110),
          _EmptyHistory(),
        ],
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      itemCount: _games.length,
      separatorBuilder: (_, _) => const SizedBox(height: 14),
      itemBuilder: (context, index) {
        final game = _games[index];

        return Dismissible(
          key: ValueKey(game.id),
          direction: DismissDirection.endToStart,
          confirmDismiss: (_) => _confirmDeleteGame(),
          onDismissed: (_) => _deleteGame(game),
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 24),
            decoration: BoxDecoration(
              color: Colors.redAccent,
              borderRadius: BorderRadius.circular(22),
            ),
            child: const Icon(
              Icons.delete_outline_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
          child: _GameResultCard(
            game: game,
            position: index + 1,
            onDelete: () => _deleteGame(game),
          ),
        );
      },
    );
  }

  Future<bool> _confirmDeleteGame() async {
    return await showDialog<bool>(
          context: context,
          builder: (context) {
            return AlertDialog(
              backgroundColor: _surfaceColor,
              title: const Text('Delete game?'),
              content: const Text(
                'This game will be removed from your history.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.redAccent,
                  ),
                  child: const Text('Delete'),
                ),
              ],
            );
          },
        ) ??
        false;
  }
}

class _GameResultCard extends StatefulWidget {
  final GameHistoryRecord game;
  final int position;
  final VoidCallback onDelete;

  const _GameResultCard({
    required this.game,
    required this.position,
    required this.onDelete,
  });

  @override
  State<_GameResultCard> createState() => _GameResultCardState();
}

class _GameResultCardState extends State<_GameResultCard>
    with SingleTickerProviderStateMixin {
  static const Color _surfaceColor = Color(0xFF151821);
  static const Color _surfaceHighlightColor = Color(0xFF202430);
  static const Color _orangeColor = Color(0xFFFF6A00);
  static const Color _winnerColor = Color(0xFFFF8A1F);
  static const Color _mutedTextColor = Color(0xFF9A9EAA);

  bool _isExpanded = false;

  void _toggleExpanded() {
    setState(() {
      _isExpanded = !_isExpanded;
    });
  }

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    final winnerPlayers = game.winningPlayers;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _toggleExpanded,
        borderRadius: BorderRadius.circular(22),
        child: AnimatedSize(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeInOutCubic,
          alignment: Alignment.topCenter,
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: _surfaceColor,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: game.isTie
                    ? Colors.white.withValues(alpha: 0.12)
                    : _winnerColor.withValues(alpha: 0.65),
                width: game.isTie ? 1 : 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.28),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(),
                if (_isExpanded) ...[
                  _buildScoreSection(),
                  if (winnerPlayers.isNotEmpty) _buildWinnerPlayers(),
                  const SizedBox(height: 14),
                ] else
                  _buildCompressedScoreSection(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 8, 10),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _surfaceHighlightColor,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Text(
              '${widget.position}',
              style: const TextStyle(
                color: _mutedTextColor,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _formatDate(widget.game.savedAt),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _formatTime(widget.game.savedAt),
                  style: const TextStyle(
                    color: _mutedTextColor,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          AnimatedRotation(
            turns: _isExpanded ? 0.5 : 0,
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeInOutCubic,
            child: const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: _mutedTextColor,
            ),
          ),
          PopupMenuButton<String>(
            color: _surfaceHighlightColor,
            iconColor: _mutedTextColor,
            onSelected: (value) {
              if (value == 'delete') {
                widget.onDelete();
              }
            },
            itemBuilder: (context) {
              return const [
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(
                        Icons.delete_outline_rounded,
                        color: Colors.redAccent,
                      ),
                      SizedBox(width: 10),
                      Text('Delete game'),
                    ],
                  ),
                ),
              ];
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCompressedScoreSection() {
    final game = widget.game;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 2, 18, 14),
      child: Row(
        children: [
          Expanded(
            child: Text(
              game.team1Name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: game.team1Won ? _winnerColor : Colors.white70,
                fontSize: 13,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.8,
              ),
            ),
          ),
          Text(
            '${game.team1Score}',
            style: TextStyle(
              color: game.team1Won ? Colors.white : Colors.white70,
              fontSize: 24,
              fontWeight: FontWeight.w900,
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              '–',
              style: TextStyle(
                color: Colors.white54,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Text(
            '${game.team2Score}',
            style: TextStyle(
              color: game.team2Won ? Colors.white : Colors.white70,
              fontSize: 24,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              game.team2Name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: game.team2Won ? _winnerColor : Colors.white70,
                fontSize: 13,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.8,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScoreSection() {
    final game = widget.game;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: game.isTie
              ? [
                  _surfaceHighlightColor,
                  _surfaceHighlightColor.withValues(alpha: 0.72),
                ]
              : [
                  _orangeColor.withValues(alpha: 0.30),
                  _winnerColor.withValues(alpha: 0.10),
                ],
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                game.isTie
                    ? Icons.balance_rounded
                    : Icons.emoji_events_rounded,
                color: game.isTie ? Colors.white70 : _winnerColor,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                game.isTie ? 'FINAL · TIE' : 'WINNER',
                style: TextStyle(
                  color: game.isTie ? Colors.white70 : _winnerColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.3,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    Text(
                      game.team1Name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: game.team1Won
                            ? _winnerColor
                            : Colors.white70,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${game.team1Score}',
                      style: TextStyle(
                        color: game.team1Won
                            ? Colors.white
                            : Colors.white70,
                        fontSize: 38,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14),
                child: Text(
                  '–',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 34,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      game.team2Name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: game.team2Won
                            ? _winnerColor
                            : Colors.white70,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${game.team2Score}',
                      style: TextStyle(
                        color: game.team2Won
                            ? Colors.white
                            : Colors.white70,
                        fontSize: 38,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWinnerPlayers() {
    final game = widget.game;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            game.isTie ? 'PLAYERS' : 'WINNING PLAYERS',
            style: const TextStyle(
              color: _winnerColor,
              fontSize: 12,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: game.winningPlayers.map((player) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: _orangeColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _orangeColor.withValues(alpha: 0.40),
                  ),
                ),
                child: Text(
                  player,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  static String _formatDate(DateTime value) {
    final localDate = value.toLocal();

    const weekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];

    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    return '${weekdays[localDate.weekday - 1]}, '
        '${months[localDate.month - 1]} '
        '${localDate.day}, ${localDate.year}';
  }

  static String _formatTime(DateTime value) {
    final localTime = value.toLocal();
    final hour = localTime.hour % 12 == 0 ? 12 : localTime.hour % 12;
    final minute = localTime.minute.toString().padLeft(2, '0');
    final period = localTime.hour >= 12 ? 'PM' : 'AM';

    return '$hour:$minute $period';
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 92,
          height: 92,
          decoration: BoxDecoration(
            color: const Color(0xFF151821),
            borderRadius: BorderRadius.circular(28),
          ),
          child: const Icon(
            Icons.history_rounded,
            color: Color(0xFFFF6A00),
            size: 46,
          ),
        ),
        const SizedBox(height: 22),
        const Text(
          'No Saved Games',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Completed games will appear here with their final score, '
          'winning team, players, date, and time.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Color(0xFF9A9EAA),
            fontSize: 14,
            height: 1.45,
          ),
        ),
      ],
    );
  }
}