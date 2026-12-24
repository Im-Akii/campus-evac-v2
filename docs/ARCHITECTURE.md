# Architecture

How the game works inside, and which file decides what. Checked against the code
at `626699e` on 24 December 2026. If this file and the code disagree, the code is
right: fix this file in the same commit.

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
| `takeCard` | The evacuee, in the foyer only |
| `investigate` | Both compare what they see. The evacuee acts on a target |
| `authorize` | The warden confirms a target |
| `secured` | The door is open. The next room begins after 4 seconds, or when the evacuee walks in |
| `evacuate` | The yard only: get to the assembly point |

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
| The map, walls, doors, furniture | `campus_evac_shared/lib/src/layout.dart` |
| Things the evacuee can use, and the cameras | `campus_evac_shared/lib/src/devices.dart` |
| Levels: time, smoke, decoys, hints | `campus_evac_shared/lib/src/difficulty.dart` |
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
| The 3D campus | `campus_evac_flutter/lib/world` |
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
