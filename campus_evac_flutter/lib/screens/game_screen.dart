import 'dart:async';

import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart' show RoomId;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../client.dart';
import '../game/browser.dart';
import '../game/game_connection.dart';
import '../game/invite.dart';
import '../game/read_view.dart';
import '../game/seat_store.dart';
import '../game/sound.dart';
import '../game/talk.dart';
import '../game/voice.dart';
import '../ui/material.dart';
import '../ui/panels.dart';
import '../ui/phone_size.dart';
import '../ui/talk_panel.dart';
import '../ui/theme.dart';
import '../ui/touch.dart';
import '../world/campus_scene.dart';
import 'evacuee_hud.dart' show EvacueeHud;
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
    for (final ticket in widget.tickets) GameConnection(newClient, ticket),
  ];
  int _active = 0;

  /// The messages to the partner, unless one person plays both seats.
  late final Talk? _talk = _solo ? null : Talk(_seats.single);

  /// Keeps what the partner just said going when the game starts, instead of
  /// showing it all over again.
  final _news = GlobalKey();

  CampusScene? _loadedCampus;

  CampusScene get _campus =>
      _loadedCampus ??= CampusScene()..prepare().ignore();

  /// Plays the sounds that go with what changes in the game.
  late final _sounds = SoundEffects(
    roles: () => {for (final seat in _seats) ?seat.view?.role},
  );

  final _voices = VoicePlayer();
  late final _guide = VoiceGuide(roles: _sounds.roles, say: _voices.say);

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
    _voices.load().ignore();
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    keepScreenOn(false);
    _talk?.dispose();
    _voices.dispose();
    for (final seat in _seats) {
      seat.dispose();
    }
    _loadedCampus?.dispose();
    super.dispose();
  }

  void _onChange() {
    final view = _seats.first.view;
    if (view != null) {
      _sounds.follow(view);
      _guide.follow(view);
    }
    keepScreenOn(_running);
    // A new game starts in the evacuee's seat, where the tutorial begins.
    if (_solo && view?.phase == GamePhase.lobby) {
      _active = _seats.indexWhere(
        (seat) => seat.view?.role == PlayerRole.evacuee,
      );
      if (_active < 0) _active = 0;
    }
  }

  bool _onKey(KeyEvent event) {
    final talk = _talk;
    if (talk != null &&
        talk.isOpen &&
        event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.escape) {
      // Only after the seat had its turn, so that one press does not close the
      // screen the evacuee is reading as well.
      scheduleMicrotask(talk.close);
      return true;
    }
    if (isTyping || !(_running || _inLobby)) return false;
    void Function()? action;
    if (talk != null && event.physicalKey == PhysicalKeyboardKey.keyT) {
      action = talk.toggle;
    } else if (!_running) {
      return false;
    } else if (event.physicalKey == PhysicalKeyboardKey.keyM) {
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

  bool get _inLobby => _seats[_active].view?.phase == GamePhase.lobby;

  void _askHint() => _seats[_active].act(InputType.askHint);

  void _switchSeat() => setState(() => _active = (_active + 1) % _seats.length);

  void _leave() {
    writeSeat(null);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    // A phone's keyboard goes over the game, not under it. The messages make
    // space for it themselves.
    resizeToAvoidBottomInset: false,
    body: ListenableBuilder(
      listenable: Listenable.merge([..._seats, usesTouch]),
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
          GamePhase.lobby => _withTalk(
            LobbyView(
              view: view,
              solo: _solo,
              talk: _talk,
              onInvite: kIsWeb ? () => _invite(view.code) : null,
              onStart: () => seat.act(InputType.start),
              onSwap: () => seat.act(InputType.swapRoles),
              onLevel: (name) => seat.act(InputType.setLevel, name),
              onLeave: _leave,
            ),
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

  /// Hands the link to a phone's own share menu, or copies it. True if it was
  /// copied.
  Future<bool> _invite(String code) async {
    final link = inviteLink(Uri.base, code);
    if (usesTouch.value && await shareLink(link)) return false;
    await Clipboard.setData(ClipboardData(text: link));
    return true;
  }

  /// The lobby with the messages on top.
  Widget _withTalk(Widget lobby) => Stack(
    fit: StackFit.expand,
    children: [
      lobby,
      if (_talk case final talk?) ...[
        SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: PartnerSays(talk, key: _news),
            ),
          ),
        ),
        TalkLayer(talk, lift: WayOnBelow.height),
      ],
    ],
  );

  Widget _buildGame(GameConnection active) {
    final view = active.view!;
    return Stack(
      fit: StackFit.expand,
      children: [
        // Both seats stay mounted when playing alone, so switching is instant.
        for (final seat in _seats)
          _Seat(
            key: ValueKey(seat.ticket.token),
            connection: seat,
            active: seat == active,
            build: () => _buildSeat(seat, active: seat == active),
          ),
        SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                _noticeTop(MediaQuery.sizeOf(context), view),
                16,
                0,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  NoticeHolder(notice: view.notice),
                  VoiceCaption(_voices.speaking),
                  if (_talk case final talk?) PartnerSays(talk, key: _news),
                ],
              ),
            ),
          ),
        ),
        if (_talk case final talk?) TalkLayer(talk),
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

  /// How far down the news goes: below the buttons in a narrow window, and at
  /// the very top of a low one, where a terminal needs the rest. It never
  /// covers the tutorial.
  static double _noticeTop(Size size, GameView view) {
    if (view.role == PlayerRole.evacuee && view.missionRoom == RoomId.foyer) {
      return EvacueeHud.belowTutorial(size);
    }
    return size.width < 760
        ? 124
        : isLow(size)
        ? 66
        : size.height < 680
        ? 12
        : 84;
  }

  Widget _buildSeat(GameConnection seat, {required bool active}) {
    final onSwitch = _solo ? _switchSeat : null;
    return seat.view!.role == PlayerRole.evacuee
        ? EvacueeView(
            connection: seat,
            campus: _campus,
            active: active,
            talk: _talk,
            onHint: _askHint,
            onSwitch: onSwitch,
          )
        : WardenDesk(
            connection: seat,
            campus: _campus,
            active: active,
            talk: _talk,
            onHint: _askHint,
            onSwitch: onSwitch,
          );
  }
}

/// One seat of the game. It is drawn again when something changes for that
/// seat, and left alone while the player looks at the other one.
class _Seat extends StatefulWidget {
  const _Seat({
    super.key,
    required this.connection,
    required this.active,
    required this.build,
  });

  final GameConnection connection;
  final bool active;
  final Widget Function() build;

  @override
  State<_Seat> createState() => _SeatState();
}

class _SeatState extends State<_Seat> {
  Widget? _drawn;
  (bool active, GameView? view, bool online, bool touch)? _drawnFor;

  @override
  Widget build(BuildContext context) {
    final seat = widget.connection;
    final now = (widget.active, seat.view, seat.online, usesTouch.value);
    if (now != _drawnFor && (widget.active || _drawnFor?.$1 != false)) {
      _drawnFor = now;
      _drawn = widget.build();
    }
    return Offstage(
      offstage: !widget.active,
      child: TickerMode(enabled: widget.active, child: _drawn!),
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
