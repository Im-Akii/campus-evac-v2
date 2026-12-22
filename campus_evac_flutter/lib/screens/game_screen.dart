import 'dart:async';

import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:flutter/services.dart';

import '../client.dart';
import '../game/game_connection.dart';
import '../game/seat_store.dart';
import '../game/sound.dart';
import '../ui/material.dart';
import '../ui/panels.dart';
import '../ui/seat_controls.dart';
import '../ui/theme.dart';
import '../world/campus_scene.dart';
import 'evacuee_view.dart';
import 'lobby_view.dart';
import 'result_view.dart';
import 'warden_desk.dart';

/// Holds the seats this tab is playing: one normally, or both when somebody
/// plays alone. Each seat has its own connection and only its own evidence.
class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.tickets});

  final List<SeatTicket> tickets;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final List<GameConnection> _seats = [
    for (final ticket in widget.tickets) GameConnection(client, ticket),
  ];
  int _active = 0;

  CampusScene? _loadedCampus;
  CampusScene get _campus =>
      _loadedCampus ??= CampusScene()..prepare().ignore();

  /// Plays the sounds that go with what changes in the game.
  late final _sounds = SoundEffects(
    roles: () => {for (final seat in _seats) ?seat.view?.role},
  );

  bool get _solo => _seats.length > 1;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
    // Both seats hear the same game, so one is enough when playing alone.
    _seats.first.addListener(_onChange);
    // Builds the campus while the players are still in the lobby, just after
    // the lobby itself is on screen.
    Timer(const Duration(milliseconds: 400), () {
      if (mounted) _campus;
    });
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    for (final seat in _seats) {
      seat.dispose();
    }
    _loadedCampus?.scene.dispose();
    super.dispose();
  }

  void _onChange() {
    final view = _seats.first.view;
    if (view != null) _sounds.follow(view);
    // A new game starts in the evacuee's seat, where the tutorial begins.
    if (_solo && view?.phase == GamePhase.lobby) {
      _active = _seats.indexWhere(
        (seat) => seat.view?.role == PlayerRole.evacuee,
      );
      if (_active < 0) _active = 0;
    }
  }

  bool _onKey(KeyEvent event) {
    if (!_running) return false;
    void Function()? action;
    if (event.physicalKey == PhysicalKeyboardKey.keyM) {
      action = () => soundOn.value = !soundOn.value;
    } else if (event.physicalKey == PhysicalKeyboardKey.keyH) {
      action = _askHint;
    } else if (_solo && event.logicalKey == LogicalKeyboardKey.tab) {
      action = _switchSeat;
    }
    if (action == null) return false;
    if (event is KeyDownEvent) action();
    return true;
  }

  bool get _running {
    final phase = _seats[_active].view?.phase;
    return phase == GamePhase.playing || phase == GamePhase.paused;
  }

  void _askHint() => _seats[_active].act(InputType.askHint);

  void _switchSeat() => setState(() => _active = (_active + 1) % _seats.length);

  void _leave() {
    writeSeat(null);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ListenableBuilder(
      listenable: Listenable.merge(_seats),
      builder: (context, _) {
        final seat = _seats[_active];
        final ended = _seats.map((s) => s.ended).nonNulls.firstOrNull;
        if (ended != null) {
          return _Message(ended, action: 'Back to start', onPressed: _leave);
        }
        final view = seat.view;
        if (view == null || _seats.any((s) => s.view == null)) {
          return const _Message('Connecting to the campus');
        }
        return switch (view.phase) {
          GamePhase.lobby => LobbyView(
            view: view,
            solo: _solo,
            onStart: () => seat.act(InputType.start),
            onSwap: () => seat.act(InputType.swapRoles),
            onDifficulty: (name) => seat.act(InputType.setDifficulty, name),
            onLeave: _leave,
          ),
          GamePhase.playing || GamePhase.paused => _buildGame(seat),
          GamePhase.escaped || GamePhase.failed => ResultView(
            view: view,
            onAgain: () => seat.act(InputType.playAgain),
            onLeave: _leave,
          ),
        };
      },
    ),
  );

  Widget _buildGame(GameConnection active) {
    Widget controls(GameView view) => SeatControls(
      view: view,
      onHint: _askHint,
      onSwitch: _solo ? _switchSeat : null,
    );
    final view = active.view!;
    return Stack(
      fit: StackFit.expand,
      children: [
        // Both seats stay mounted when playing alone, so switching is instant.
        for (final seat in _seats)
          Offstage(
            key: ValueKey(seat.ticket.token),
            offstage: seat != active,
            child: TickerMode(
              enabled: seat == active,
              child: seat.view!.role == PlayerRole.evacuee
                  ? EvacueeView(
                      connection: seat,
                      campus: _campus,
                      active: seat == active,
                      controls: controls(seat.view!),
                    )
                  : WardenDesk(
                      connection: seat,
                      campus: _campus,
                      active: seat == active,
                      controls: controls(seat.view!),
                    ),
            ),
          ),
        SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 84, 16, 0),
              child: NoticeHolder(notice: view.notice),
            ),
          ),
        ),
        if (!active.online)
          const _Banner('Connection lost. Trying to rejoin.')
        else if (view.phase == GamePhase.paused)
          _Banner(
            'Your partner dropped out. The clock is stopped for '
            '${view.rejoinSecondsLeft?.ceil() ?? 0} seconds.',
          ),
      ],
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Sign.night.withValues(alpha: 0.6),
    child: Center(
      child: Container(
        margin: const EdgeInsets.all(24),
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 22),
        decoration: BoxDecoration(
          color: Sign.amber,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 14,
          children: [
            const Icon(Icons.sync_problem, color: Sign.night, size: 30),
            Flexible(child: Text(text, style: strong(21, Sign.night))),
          ],
        ),
      ),
    ),
  );
}

class _Message extends StatelessWidget {
  const _Message(this.text, {this.action, this.onPressed});
  final String text;
  final String? action;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(text, textAlign: TextAlign.center, style: strong(24)),
          if (action != null) ...[
            const SizedBox(height: 20),
            FilledButton(onPressed: onPressed, child: Text(action!)),
          ],
        ],
      ),
    ),
  );
}
