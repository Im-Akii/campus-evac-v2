# Architecture

How the game works inside, and which file decides what. Checked against the code
on 24 December 2026. If this file and the code disagree, the
code is right: fix this file in the same commit.

The last section is about level 3, which is planned and not built.

## The packages

```
campus_evac_shared   the map, devices, movement, smoke, levels and score
      |        |
      |        +--> campus_evac_server   decides everything, holds the answers
      |                    |
      |                    +--> campus_evac_client   generated, never edited
      |                                |
      +--------------------------------+--> campus_evac_flutter   shows it
```

`campus_evac_shared` is in the app that players download, so it must never
contain a clue or an answer.

## Rules that must not be broken

1. **The server decides.** Clock, smoke, air, positions, choices, doors and
   score. The app only shows what it is sent, and says what the player did.
2. **A player is never sent the other one's clues, or the answer.** Each seat
   gets a view built for its role in `GameRoom.viewFor`. A test plays many games
   and checks every field.
3. **Neither player can open a door alone.** The evacuee acts on a target, then
   the warden authorizes the same one.
4. **Game logic does not know how it is drawn.** `lib/game` has no drawing, and
   `lib/world` only reads the state.
5. **No screen may hint at the answer.** All choices look the same until the
   player picks one.

## One game, from start to end

| Phase (`GamePhase`) | What happens |
| --- | --- |
| `lobby` | Two players meet, may swap roles and pick a level. Starting needs both connected |
| `playing` | The game runs |
| `paused` | A player dropped out. Everything stops for up to 10 seconds |
| `escaped`, `failed` | The results. Playing again goes back to the lobby |

Inside a game, each room goes through its steps (`MissionStep`):

| Step | Who acts |
| --- | --- |
| `takeCard` | The evacuee, in the tutorial only |
| `investigate` | Both compare what they see. The evacuee acts on a target |
| `authorize` | The warden confirms a target |
| `secured` | The way to the next place is open. It begins after 4 seconds, or when the evacuee walks in |
| `evacuate` | After the front doors: get to the assembly point |

## The connection

- `createRoom` and `joinRoom` give a ticket: the room code and a secret token
  for one seat. The app keeps it in `sessionStorage`, which is how a reloaded
  page gets its seat back.
- `play(token, inputs)` is the live link. Actions (`PlayerInput`) go in, and
  that seat's own view (`GameView`) comes out.
- The server ticks every 200 ms and sends every view on each tick. An action
  that changes something is sent out at once.
- Actions are numbered. The server ignores a number it has seen, and allows 4 a
  second with bursts of 8.
- The evacuee's app moves first and reports its position up to 10 times a
  second. The server walks its own copy there. If that fails, `correctionId`
  goes up and the app moves the player back.

| When a link goes quiet | After | Where |
| --- | --- | --- |
| The app says it is still there | every 5 views without other input | `game_connection.dart` |
| The app calls the link dead | 5 s | `game_connection.dart` |
| The server frees the connection | 25 ticks, 5 s | `room_manager.dart` |
| The game ends if nobody comes back | 10 s | `game_room.dart` |
| The app stops trying | 13 s | `game_connection.dart` |

A room closes 2 minutes after everybody left, or after an hour in which nobody
did anything. There can be 300 rooms at once.

## Where to change something

| To change | Go to |
| --- | --- |
| The map, walls, doors, furniture, the way between rooms | `campus_evac_shared/lib/src/layout.dart` |
| The stairs | `campus_evac_shared/lib/src/stairs.dart` |
| The power zones | `campus_evac_shared/lib/src/power.dart` |
| Things the evacuee can use, and the cameras | `campus_evac_shared/lib/src/devices.dart` |
| Levels: what they open, time, smoke, decoys, hints | `campus_evac_shared/lib/src/level.dart` |
| Smoke and air | `campus_evac_shared/lib/src/smoke.dart` |
| Walking and bumping into things | `campus_evac_shared/lib/src/movement.dart` |
| The score and grades | `campus_evac_shared/lib/src/score.dart` |
| A puzzle, its words, hints and tips | `campus_evac_server/lib/src/game/missions.dart` |
| The order of play, and what each player is sent | `campus_evac_server/lib/src/game/game_room.dart` |
| Rooms, codes and dropped connections | `campus_evac_server/lib/src/game/room_manager.dart` |
| What travels between app and server | `campus_evac_server/lib/src/game/models/*.spy.yaml`, then `serverpod generate` |
| Caching and compression for the browser | `campus_evac_server/lib/src/web` |
| The live link in the app | `campus_evac_flutter/lib/game/game_connection.dart` |
| Messages between the players | `lib/game/talk.dart` and `lib/ui/talk_panel.dart` in the app |
| What the evacuee sees | `lib/screens/evacuee_view.dart`, `evacuee_hud.dart` and `terminal.dart` in the app |
| What the warden sees | `lib/screens/warden_desk.dart` and `evidence.dart` in the app |
| The 3D campus | `campus_evac_flutter/lib/world`: `building.dart` inside, `outside.dart` outside, `stairwell.dart` |
| Colours and lettering | `campus_evac_flutter/lib/ui/theme.dart` |
| How much smaller everything is on a phone | `campus_evac_flutter/lib/ui/phone_size.dart` |

## Loading and speed

- The start page and `config.json` are kept near the visitor for up to 30 days,
  and every deploy clears them (`cache_start.dart`). So the page shows while the
  server is still waking up, and it wakes the server itself.
- `.wasm` files go out compressed with deflate (`compress_wasm.dart`). The
  hosting would unpack gzip on the way.
- The 3D campus loads in the lobby. The walking view starts at about 0.7 million
  pixels, and the engine moves between 0.38 and 1.8 million to hold 60 frames
  per second. The warden's camera draws 12 per second.

## How the campus works

- **Two floors.** Every room, door, wall and piece of furniture has a floor: 0 on the
  ground, 1 upstairs. A place is `x`, `z` and a floor (`Spot`). The staircases are on
  both floors.
- **Stairs.** Every spot in a staircase has one height, worked out from `x` and `z` in
  `stairs.dart`. The floor somebody is on changes only on the landing, so the server
  checks it like any other step. A report of another floor from anywhere else is
  refused.
- **Finding the way.** Rooms and doors form a graph. `routeBetween` finds the shortest
  walk, and everything uses it: which doors open next, the markers, the plan.
- **The order of play** is a list made at the start of each game
  (`GameRoom._prepare`). An incident is named after its place. The way out goes by the
  courtyard, although its release is in the main hall (`Device.incident`).
- **Smoke** spreads from room to room through the doors (`SmokeSpread`). The server
  moves it, and sends how thick it is in the rooms that have any.
- **Power** (`power.dart`): which room is in which zone, and which doors its power
  holds open.
- **The way by the stairs:** the warden's choice (`GameRoom._stairs`) goes to both
  players. `isByStairs` keeps the marker and the line on the plan to that staircase.
- **Drawing.** `CampusScene` builds only the rooms of its level. It draws the rooms that
  can be seen through at most three open doors in a row, and the outside only when
  something outdoors is among them. The windows show a painted view, so nobody indoors
  pays for the grounds.
- **The dark** is dark fog and a darker room, with a black layer over the view that is
  clear in the middle (`torch.dart`).

## Planned: level 3

**Not built yet.** The design is in [CAMPUS.md](CAMPUS.md), and the order of work in
[BUILDPLAN.md](BUILDPLAN.md). There is still one incident at a time, so `GameRoom`
keeps its one `_mission`, `_step` and `_chosen`.

The code of today assumes three things that will no longer be true:

1. **Every level after the first is dark.** `Level.hasBlackout` is true for level 3 as
   well, and has to hold for level 2 only.
2. **The front doors are the end.** `GameRoom` opens them for the last incident, and the
   assembly point is always the one in the courtyard.
3. **A higher level opens at least what the one before it opens.** Level 3 leaves out the
   first floor. A test checks this rule and has to change.

| File | Change |
| --- | --- |
| `level.dart` | Level 3 opens the ground floor and the grounds, without the blackout. Whether a level has the hacker |
| `layout.dart` | An assembly point for each level. What stands on the field and in the gym |
| `devices.dart` | The Wi-Fi scanner in the gym, the panel at the field gate, the terminal at the main gate |
| `missions.dart` | The fake Wi-Fi and the finale |
| New `hacker.dart`, server | The two tricks and when they come. It takes its randomness from the caller, like the puzzles, so that tests can replay it |
| `game_room.dart` | The plan of the level, what a wrong choice costs outdoors, and which suspect is cleared for whom. `viewFor` sends each seat only its own cleared suspects |
| `building.dart`, `furnishings.dart`, `light.dart` | The gym from the inside. The field and the main gate are drawn already, in `outside.dart` |
| `floor_plan.dart` | The grounds on the plan of level 3 |
| `terminal.dart`, `evidence.dart` | The screens of the Wi-Fi and the finale, and the fake message on the desk |
| New `e2e/hacker.mjs` | Plays level 3 in the browser |
