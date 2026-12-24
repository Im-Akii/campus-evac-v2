# Architecture

How the game works inside, and which file decides what. Checked against the code
at `626699e` on 24 December 2026. If this file and the code disagree, the code is
right: fix this file in the same commit.

Everything up to and including *Loading and speed* describes the game as it is.
The last section is about the bigger campus, which is planned and not built.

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

## Planned: what the new campus changes

**Not built yet.** The design is in [CAMPUS.md](CAMPUS.md). The rules under *Rules
that must not be broken* stay as they are. As parts get built, move them into the
sections above.

The code of today assumes three things that will no longer be true:

1. **The rooms form one line.** `doorTowards`, the smoke timetable, the order of
   play (`mission.room.index + 1`) and which rooms are drawn all count along
   `RoomId.values`.
2. **The campus is flat.** A place is only `x` and `z`, so two rooms cannot lie
   above each other.
3. **One incident is open at a time.** `GameRoom` holds one `_mission`, one
   `_step` and one `_chosen`.

### Step 1: the map

| File | Change |
| --- | --- |
| `layout.dart` | A `floor` for every room, door, wall and piece of furniture. Doors get a kind: room, fire, stairs, front, gate. Rooms and doors form a graph, and the next door comes from a search through it |
| New `stairs.dart`, shared | The height and the floor of a spot in a stairwell, from `x` and `z` |
| `movement.dart` | Moving takes and returns `x`, `z` and `floor`, and only checks what is solid on that floor. Running speed |
| `player_input.spy.yaml`, `game_view.spy.yaml` | The floor of the evacuee, reported and sent back |
| `GameRoom._move` | The server walks its own copy on the right floor. The walking allowance grows to running speed, and no further |
| `walker.dart`, `evacuee_view.dart` | Running, and eyes at the height of the floor or the stairs |
| `campus_scene.dart` | Draws the rooms that can be reached through open doors, found by a search and not by counting. Builds only the rooms of the level |
| `building.dart`, `furnishings.dart`, `light.dart` | Both floors, corridors, stairs, windows, the front of the building and the grounds. A coarser grid for the light outdoors |
| `floor_plan.dart` | Two floors and the grounds |

The floor changes only on the landing of a staircase, so the server can check it
like any other step. A report of another floor from anywhere else is refused.

### Step 2: the rules

| File | Change |
| --- | --- |
| `difficulty.dart` | Becomes the three levels: what they open, how many incidents, and which rules are on |
| `game_room.dart` | The order of play is a list made at the start of each game. Open incidents are a list too, with their own step, choice and marks, even while level 1 only ever has one. This comes now so that level 3 does not need a rewrite |
| `player_input.spy.yaml` | Acting and authorizing name the incident they are about |
| `game_view.spy.yaml` | A list of open incidents instead of one mission and one step |
| `smoke.dart` | Spreads from room to room through the doors. The curve inside a room stays |
| `score.dart` | 300 points for rooms and 300 for accuracy, shared over the incidents of the level. The total stays 1000 |

### Step 3: the blackout

| File | Change |
| --- | --- |
| `game_room.dart` | Which zone has power. What works, what is closed and what the warden sees follow from it |
| `GameRoom.viewFor` | The warden is sent the evacuee's place only while they are in the zone with power. Leaving it out on the screen is not enough, it must not be sent |
| `missions.dart` | Server room, staff room and broadcast room, each with its own clue models |
| `campus_scene.dart`, `evacuee_view.dart` | The dark and the torch, see [TECHSTACK.md](TECHSTACK.md) |
| `terminal.dart`, `evidence.dart` | The screens of the new puzzles, one for each player |

### Step 4: the hacker

| File | Change |
| --- | --- |
| New `hacker.dart`, server | What the hacker does and when. It takes its randomness from the caller, like the puzzles, so that tests can replay it |
| `missions.dart` | The fake Wi-Fi and the finale |
| `GameRoom.viewFor` | The notebook of each player. The facts of one seat must never reach the other |

### Tests that come with it

- From every room there is a way to every other room of the level.
- The app and the server agree about every step on the stairs.
- In every random game the open incidents and the exit can be reached in time.
- Neither player alone can solve any of the new puzzles or the finale.
- No field sent to one seat holds a clue of the other, or in the blackout the
  place of the evacuee.
- The browser tests (`e2e/players.mjs`) find their way on the new map and play
  every level.
