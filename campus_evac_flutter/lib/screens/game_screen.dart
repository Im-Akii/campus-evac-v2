import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:flutter/services.dart';

import '../client.dart';
import '../game/game_connection.dart';
import '../game/seat_store.dart';
import '../game/sound.dart';
import '../ui/material.dart';
import '../ui/theme.dart';
import '../world/campus_scene.dart';
import 'evacuee_view.dart';
import 'lobby_view.dart';
import 'result_view.dart';
import 'warden_desk.dart';

/// Holds the seats this tab is playing: one normally, or both when somebody
/// plays alone. Each seat has its own connection and only its own clues.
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

  /// The view the last sounds were played for.
  GameView? _heard;

  bool get _solo => _seats.length > 1;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
    // Both seats hear the same game, so one is enough when playing alone.
    _seats.first.addListener(_playChanges);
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

  void _playChanges() {
    final now = _seats.first.view;
    final before = _heard;
    _heard = now;
    if (now == null || before == null) return;
    if (now.phase != before.phase) {
      if (now.phase == GamePhase.escaped) playCue(Cue.escaped);
      if (now.phase == GamePhase.failed) playCue(Cue.failed);
    }
    if (now.phase != GamePhase.playing) return;
    if (now.puzzlesSolved > before.puzzlesSolved) playCue(Cue.right);
    if (now.wrongAnswers > before.wrongAnswers) playCue(Cue.wrong);
    if (now.secondsLeft <= 30 &&
        now.secondsLeft.ceil() < before.secondsLeft.ceil()) {
      playCue(Cue.tick);
    }
  }

  bool _onKey(KeyEvent event) {
    if (!_running) return false;
    if (event.physicalKey == PhysicalKeyboardKey.keyM) {
      if (event is KeyDownEvent) soundOn.value = !soundOn.value;
      return true;
    }
    if (!_solo) return false;
    if (event.logicalKey != LogicalKeyboardKey.tab) return false;
    if (event is KeyDownEvent) _switchSeat();
    return true;
  }

  bool get _running {
    final phase = _seats[_active].view?.phase;
    return phase == GamePhase.playing || phase == GamePhase.paused;
  }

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
          return _Notice(ended, action: 'Back to start', onPressed: _leave);
        }
        final view = seat.view;
        if (view == null || _seats.any((s) => s.view == null)) {
          return const _Notice('Connecting to the campus');
        }
        // Loads the campus while the players are still in the lobby.
        if (_seats.any((s) => s.view!.role == PlayerRole.evacuee)) _campus;
        return switch (view.phase) {
          GamePhase.lobby => LobbyView(
            view: view,
            solo: _solo,
            onStart: () => seat.act(InputType.start),
            onSwap: () => seat.act(InputType.swapRoles),
            onLeave: _leave,
          ),
          GamePhase.playing || GamePhase.paused => _buildGame(seat),
          GamePhase.escaped || GamePhase.failed => ResultView(
            result: view.result!,
            onAgain: () => seat.act(InputType.playAgain),
            onLeave: _leave,
          ),
        };
      },
    ),
  );

  Widget _buildGame(GameConnection active) => Stack(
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
                  )
                : WardenDesk(view: seat.view!),
          ),
        ),
      // Under the timer in the 3D view, clear of the puzzle panel.
      if (active.view!.role == PlayerRole.evacuee)
        const Positioned(right: 20, top: 96, child: _SoundButton()),
      Positioned(
        right: 20,
        bottom: 20,
        child: Row(
          spacing: 12,
          children: [
            if (active.view!.role == PlayerRole.warden) const _SoundButton(),
            if (_solo)
              FilledButton(
                onPressed: _switchSeat,
                child: Text(
                  active.view!.role == PlayerRole.evacuee
                      ? 'Go to the security desk (Tab)'
                      : 'Go to the evacuee (Tab)',
                ),
              ),
          ],
        ),
      ),
      if (!active.online)
        const _Banner('Connection lost. Trying to rejoin.')
      else if (active.view!.phase == GamePhase.paused)
        _Banner(
          'Your partner dropped out. The clock is stopped for '
          '${active.view!.rejoinSecondsLeft?.ceil() ?? 0} seconds.',
        ),
    ],
  );
}

class _SoundButton extends StatelessWidget {
  const _SoundButton();

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: soundOn,
    builder: (context, on, _) => FilledButton(
      style: FilledButton.styleFrom(backgroundColor: Sign.ink),
      onPressed: () => soundOn.value = !on,
      child: Text(on ? 'Sound on (M)' : 'Sound off (M)'),
    ),
  );
}

class _Banner extends StatelessWidget {
  const _Banner(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      margin: const EdgeInsets.all(24),
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 22),
      color: Sign.yellow,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: Theme.of(
          context,
        ).textTheme.titleLarge!.copyWith(fontWeight: FontWeight.w800).sign,
      ),
    ),
  );
}

class _Notice extends StatelessWidget {
  const _Notice(this.text, {this.action, this.onPressed});
  final String text;
  final String? action;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(text, style: Theme.of(context).textTheme.headlineSmall),
        if (action != null) ...[
          const SizedBox(height: 20),
          FilledButton(onPressed: onPressed, child: Text(action!)),
        ],
      ],
    ),
  );
}
