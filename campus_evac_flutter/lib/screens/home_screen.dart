import 'dart:async';

import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';

import '../client.dart';
import '../game/invite.dart';
import '../game/seat_store.dart';
import '../ui/floor_plan.dart';
import '../ui/material.dart';
import '../ui/phone_size.dart';
import '../ui/theme.dart';
import 'game_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  /// The room this page was opened for, with a link from a partner.
  final String? _invited = invitedTo(Uri.base);
  late final _code = TextEditingController(text: _invited);
  bool _busy = false;

  /// Set when an answer takes so long that the player should know why.
  bool _waking = false;
  String? _problem;

  @override
  void initState() {
    super.initState();
    final saved = readSeat()?.split('|');
    if (saved != null && saved.length >= 2) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _play([
          for (final token in saved.skip(1))
            SeatTicket(code: saved.first, token: token),
        ]),
      );
    }
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _enter(Future<List<SeatTicket>> Function() getSeats) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _problem = null;
    });
    final slow = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _waking = true);
    });
    try {
      final seats = await patiently(getSeats);
      slow.cancel();
      if (mounted) await _play(seats);
    } on GameException catch (error) {
      _problem = error.message;
    } catch (_) {
      _problem = 'The game server did not answer. Check your connection.';
    } finally {
      slow.cancel();
      if (mounted) {
        setState(() {
          _busy = false;
          _waking = false;
        });
      }
    }
  }

  Future<void> _play(List<SeatTicket> seats) {
    writeSeat([seats.first.code, for (final s in seats) s.token].join('|'));
    return Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => GameScreen(tickets: seats)),
    );
  }

  void _create() =>
      _enter(() async => [await client.game.createRoom(PlayerRole.evacuee)]);

  void _join() {
    if (_code.text.trim().length != 4) {
      setState(() => _problem = 'A room code has 4 letters.');
      return;
    }
    _joinRoom(_code.text);
  }

  void _joinRoom(String code) =>
      _enter(() async => [await client.game.joinRoom(code)]);

  void _solo() => _enter(() async {
    final first = await client.game.createRoom(PlayerRole.evacuee);
    return [first, await client.game.joinRoom(first.code)];
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final phone = size.width < 760 || isLow(size);
    final intro = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Campus Evac 2.0',
          style: strong(phone ? 46 : 58)
              .copyWith(
                fontWeight: FontWeight.w900,
                letterSpacing: -1.5,
                height: 1.05,
              )
              .sign,
        ),
        const SizedBox(height: 16),
        Text(
          'Somebody at school clicked a fake email. Now a hacker has locked '
          'the campus, and smoke is spreading. One of you is inside, the '
          'other runs the security desk. Each of you sees half of every clue, '
          'so keep talking.',
          style: plain(phone ? 17.5 : 20),
        ),
        const SizedBox(height: 12),
        Text(
          'Each player uses their own phone or computer. Talk out loud, on a '
          'call or in the same room, or send messages in the game.',
          style: plain(phone ? 15 : 16.5, Sign.muted),
        ),
        const SizedBox(height: 26),
        if (_invited case final room?) ...[
          Text('Your partner is waiting in room $room.', style: strong(18)),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: _busy ? null : () => _joinRoom(room),
            icon: const Icon(Icons.login),
            label: Text('Join room $room'),
          ),
          const SizedBox(height: 22),
          Text('Or start your own', style: plain(16.5, Sign.muted)),
          const SizedBox(height: 10),
        ],
        // Only the most likely next step is filled in.
        (_invited == null ? FilledButton.icon : OutlinedButton.icon)(
          onPressed: _busy ? null : _create,
          icon: const Icon(Icons.group_add),
          label: const Text('Create a room'),
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 150,
              child: TextField(
                controller: _code,
                maxLength: 4,
                textCapitalization: TextCapitalization.characters,
                onSubmitted: (_) => _join(),
                style: strong(20).copyWith(letterSpacing: 3),
                decoration: const InputDecoration(
                  labelText: 'Room code',
                  counterText: '',
                ),
              ),
            ),
            const SizedBox(width: 12),
            OutlinedButton(
              onPressed: _busy ? null : _join,
              child: const Text('Join room'),
            ),
          ],
        ),
        if (_waking)
          const _News(
            'Waking the game server. This can take half a minute.',
            Sign.amber,
            icon: SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                color: Sign.amber,
              ),
            ),
          )
        else if (_problem case final problem?)
          _News(
            problem,
            Sign.red,
            icon: const Icon(Icons.error_outline, color: Sign.red, size: 21),
          ),
        const SizedBox(height: 26),
        TextButton.icon(
          onPressed: _busy ? null : _solo,
          icon: const Icon(Icons.person),
          label: const Text('On your own? Play both seats'),
        ),
        const SizedBox(height: 18),
        Text(
          'Voices made with ElevenLabs (elevenlabs.io)',
          style: plain(14, Sign.muted),
        ),
      ],
    );

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) {
            if (box.maxWidth < 900) {
              return SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    intro,
                    const SizedBox(height: 32),
                    const _EscapeDrill(),
                  ],
                ),
              );
            }
            return Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 64,
                vertical: isLow(size) ? 8 : 32,
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: SingleChildScrollView(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 520),
                          child: intro,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                  const Expanded(flex: 6, child: Center(child: _EscapeDrill())),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// What the menu has to say after a button was pressed.
class _News extends StatelessWidget {
  const _News(this.text, this.color, {required this.icon});

  final String text;
  final Color color;
  final Widget icon;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 9,
      children: [
        icon,
        Flexible(child: Text(text, style: strong(17, color))),
      ],
    ),
  );
}

/// Plays the escape once on the floor plan: the marker runs the route with
/// smoke behind it, then rests at the assembly point.
class _EscapeDrill extends StatefulWidget {
  const _EscapeDrill();

  @override
  State<_EscapeDrill> createState() => _EscapeDrillState();
}

class _EscapeDrillState extends State<_EscapeDrill>
    with SingleTickerProviderStateMixin {
  /// Library, computer lab, cafeteria, and back to the front doors.
  static const List<Offset> _route = [
    Offset(spawnX, spawnZ),
    Offset(0, 2),
    Offset(-16, 2),
    Offset(-16, -5),
    Offset(-16, 2),
    Offset(0, 2),
    Offset(-1, -5),
    Offset(0, 2),
    Offset(15, 2),
    Offset(14, -5),
    Offset(15, 2),
    Offset(0, 2),
    Offset(0, 14),
    Offset(assemblyX, courtyardAssemblyZ),
  ];

  final _smoke = SmokeSpread(
    RoomId.westCorridor,
    open: Level.lockdown.openRooms,
    startsAfter: 70,
  );
  double _smokeAt = 0;

  /// How long the smoke has been spreading when the runner arrives.
  static const _smokeSeconds = 230.0;

  late final _run = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    MediaQuery.disableAnimationsOf(context) ? _run.value = 1 : _run.forward();
  }

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _run,
    builder: (context, _) {
      final legs = [
        for (var i = 1; i < _route.length; i++) _route[i] - _route[i - 1],
      ];
      var left = legs.fold(0.0, (sum, leg) => sum + leg.distance) * _run.value;
      var leg = 0;
      while (leg < legs.length - 1 && left >= legs[leg].distance) {
        left -= legs[leg].distance;
        leg++;
      }
      final here = _route[leg] + legs[leg] * (left / legs[leg].distance);
      // Only the last stretch, as the way crosses itself before that.
      final ahead = [
        if (leg >= _route.length - 4)
          for (final at in _route.skip(leg + 1)) (x: at.dx, z: at.dy, floor: 0),
      ];
      final free = here.dy > 12 && leg > 5;
      final open = {
        for (final door in doors)
          if (Level.lockdown.uses(door))
            // Each door opens as the runner gets close to it for the first time.
            if (door.id == DoorId.front
                ? free
                : _route
                          .take(leg + 1)
                          .any(
                            (at) => (at - Offset(door.x, door.z)).distance < 3,
                          ) ||
                      (here - Offset(door.x, door.z)).distance < 3)
              door.id,
      };
      final now = _run.value * _smokeSeconds;
      _smoke.tick(now - _smokeAt, open);
      _smokeAt = now;
      return FloorPlan(
        person: (
          x: here.dx,
          z: here.dy,
          floor: 0,
          yaw: Offset(-legs[leg].dy, legs[leg].dx).direction,
        ),
        smoke: {
          for (final id in RoomId.values) id: _smoke.thicknessIn(id),
        },
        openDoors: open,
        wayOut: ahead,
        legend: false,
        glide: Duration.zero,
      );
    },
  );
}
