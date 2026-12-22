import 'package:campus_evac_client/campus_evac_client.dart';
import 'package:campus_evac_shared/campus_evac_shared.dart';

import '../client.dart';
import '../game/seat_store.dart';
import '../ui/floor_plan.dart';
import '../ui/material.dart';
import '../ui/theme.dart';
import 'game_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _code = TextEditingController();
  bool _busy = false;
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
    try {
      final seats = await getSeats();
      if (mounted) await _play(seats);
    } on GameException catch (error) {
      _problem = error.message;
    } catch (_) {
      _problem = 'The game server did not answer. Check your connection.';
    } finally {
      if (mounted) setState(() => _busy = false);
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
    _enter(() async => [await client.game.joinRoom(_code.text)]);
  }

  void _solo() => _enter(() async {
    final first = await client.game.createRoom(PlayerRole.evacuee);
    return [first, await client.game.joinRoom(first.code)];
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final intro = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Campus Evac',
          style: text.displayLarge!
              .copyWith(
                fontWeight: FontWeight.w900,
                letterSpacing: -2,
                height: 1,
              )
              .sign,
        ),
        const SizedBox(height: 20),
        Text(
          'A hacker has locked the campus and smoke is spreading. One of you is '
          'inside. The other is at the security desk. Neither of you can see '
          'enough to get out alone, so talk to each other.',
          style: text.titleLarge!.copyWith(height: 1.4),
        ),
        const SizedBox(height: 32),
        FilledButton(
          onPressed: _busy ? null : _create,
          child: const Text('Create a room'),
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
                style: text.titleMedium!
                    .copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 3,
                    )
                    .sign,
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
        if (_problem != null) ...[
          const SizedBox(height: 14),
          Text(
            _problem!,
            style: text.bodyLarge!
                .copyWith(
                  color: Sign.red,
                  fontWeight: FontWeight.w700,
                )
                .sign,
          ),
        ],
        const SizedBox(height: 28),
        TextButton(
          onPressed: _busy ? null : _solo,
          child: const Text('On your own? Play both seats'),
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
              padding: const EdgeInsets.symmetric(horizontal: 64, vertical: 32),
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

/// Plays the escape once on the floor plan: the marker runs the route with
/// smoke behind it, then rests at the assembly point.
class _EscapeDrill extends StatefulWidget {
  const _EscapeDrill();

  @override
  State<_EscapeDrill> createState() => _EscapeDrillState();
}

class _EscapeDrillState extends State<_EscapeDrill>
    with SingleTickerProviderStateMixin {
  static const _route = [
    Offset(spawnX, spawnZ),
    Offset(0, 0),
    Offset(13, 0),
    Offset(13, -12),
    Offset(assemblyX, assemblyZ),
  ];

  late final _run = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 7),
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
        for (var i = 1; i < _route.length; i++)
          (_route[i] - _route[i - 1]).distance,
      ];
      var left = legs.reduce((a, b) => a + b) * _run.value;
      var here = _route.last;
      var heading = _route.last - _route[_route.length - 2];
      final passed = [_route.first];
      for (var i = 0; i < legs.length; i++) {
        final leg = _route[i + 1] - _route[i];
        if (left < legs[i]) {
          here = _route[i] + leg * (left / legs[i]);
          heading = leg;
          break;
        }
        left -= legs[i];
        passed.add(_route[i + 1]);
      }
      return FloorPlan(
        smokeByRoom: {
          for (final room in RoomId.values)
            room: smokeIn(room, _run.value * 330),
        },
        openDoors: DoorId.values.toSet(),
        evacueeX: here.dx,
        evacueeZ: here.dy,
        evacueeYaw: Offset(-heading.dy, heading.dx).direction,
        route: [...passed, here],
      );
    },
  );
}
