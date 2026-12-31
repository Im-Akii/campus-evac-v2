# Campus Evac 2.0

A two-player co-op escape game about stopping a cyberattack. Somebody at school
clicked a fake email. Now a hacker has locked the school down, and smoke is
spreading through its corridors. Every room is the next step of that one attack.

- The **evacuee** is inside, in first person. They find things, read screens and
  work the switches.
- The **warden** is at the security desk with a live floor plan, a camera and
  the records. They mark things for their partner and authorize actions.

Neither has enough to open a door alone, so they have to talk.

Built with Flutter, [flutter_scene](https://pub.dev/packages/flutter_scene) for
the 3D view, and [Serverpod](https://serverpod.dev) for the live game server.

## How a game goes

| Room | The evacuee has | The warden has | Together they |
| --- | --- | --- | --- |
| Main Hall (tutorial, no clock) | An access card | The records of trusted cards | Scan and authorize the card |
| Library | Urgent emails, and where each button really leads | The websites the school really uses | Stop the phishing email |
| Computer Lab | Four computers and what is open on each | How much each one sends, and where to | Cut off the one that steals files |
| Cafeteria | Who is in which room | Where each account is signed in | Reset the stolen password |
| Server Room, level 2 | Backup drives with their times | When the ransomware started | Bring the files back from a clean backup |
| Staff Room, level 2 | What each job needs | The rights of each account | Take away the right the hacker added |
| Broadcast Room, level 2 | Callers, their numbers and what they want | The staff list with the real numbers | Put the one real caller through |
| Main Hall, again | The front door release | The final approval | Open the front doors and get out |
| Gym, level 3 | A scanner with four networks of one name | Which code belongs where | Block the fake network |
| Field gate, level 3 | Four digits | A place to type them | Open the gate that the hacker locked |
| Main Gate, level 3 | Four suspects, some cleared | The same four, others cleared | Lock the stolen account and run |

The evacuee picks a target and acts on it, then the warden confirms the same
one. Both see the clues for their own seat only. A wrong choice brings the smoke
closer and keeps the same puzzle. Every new game has new names, numbers and
answers.

If a player drops out, the game stops for up to 10 seconds. The app rejoins by
itself, also after reloading the page. If nobody comes back in that time, the
game ends.

## How the players talk

The game does not listen: there is no microphone, and speaking to the browser
does nothing. The players talk to each other, in one of two ways.

- **Out loud**, in the same room or on any phone or video call. This is the
  quickest.
- **With messages in the game**, for a team without a call. T or the Talk button
  opens them. What is on a player's own screen is ready to send with one press,
  such as `Email 2 leads to oakridge-web.test`, and anything else can be typed.
  They work from the lobby on, so a team can try them before the clock runs.

To get a partner in, press *Copy link* (*Send link* on a phone) in the lobby. The
link opens the game with a button to join that room. Reading out the four letters
of the room code works too.

## Controls

| | Keyboard and mouse | Phone or tablet |
| --- | --- | --- |
| Walk | W A S D | Left thumb, anywhere in the lower left |
| Run | Shift | Push the pad to its edge |
| Look | Click, then move the mouse. Dragging and the left and right arrow keys work too | Swipe anywhere else |
| Use what is in front of you | E, or click while the mouse is held | The Use button, or tap the prompt |
| Pick on a screen | 1 to 5 | Tap |
| Approve, as the warden | 1 to 5, then Enter | Tap |
| Messages | T, then Enter to send | Talk |
| Hint, sound | H, M | The buttons at the top |
| Change seats when playing alone | Tab | The button at the bottom right |
| Get the mouse back, close things | Escape | |

On a phone the security desk has tabs for the incident, the plan and the camera.
The lobby has a full screen button where the browser allows it, and the screen
stays lit during a game.

| Level | Where | What is different | Incidents | Clock |
| --- | --- | --- | --- | --- |
| 1: Lockdown | Ground floor | Learn to work together. Hints appear by themselves | 3 | 7 min |
| 2: Blackout | Both floors | The power is out. The evacuee has a torch, and the warden can light one part of the school at a time. Smoke blocks one of the staircases, and the warden chooses the safe one | 2 on each floor, other ones every game | 9 min |
| 3: Fight Back | Ground floor and all the grounds, out through the main gate | The hacker interferes: one message on the warden's desk is a fake, and a gate locks again. 3 hints in the game | 2 on the ground floor, the gym, the main gate | 10 min |

**Score out of 1000:** 200 for getting out, 300 for the incidents, 300 for accuracy
(every wrong choice costs 40% of what its incident is worth), up to 120 for speed
(full marks with half the clock left) and up to 80 for the air left. Speed and
air only count for a team that gets out. Grades: S from 900, A from 800, B from
650, C from 450, then D. The rules are in `campus_evac_shared/lib/src/score.dart`.

The lockdown is made up for the game. Doors in real buildings must always open
for people who need to get out.

## More about it

- [Game rules](docs/GAMERULES.md): the puzzles and every number in the game
- [Architecture](docs/ARCHITECTURE.md): how it works inside, and where to change what
- [Tech stack](docs/TECHSTACK.md): versions, commands, and what is not used
- [Build plan](docs/BUILDPLAN.md): what is done, what is left, what was decided
- [Campus](docs/CAMPUS.md): the design of the school and its levels

## Packages

| Package | What it holds |
| --- | --- |
| `campus_evac_shared` | Map, devices, collision, smoke, levels and score, used by both sides. No clues or answers. |
| `campus_evac_server` | The authority: clock, smoke, air, puzzles, answers, movement checks, rooms. |
| `campus_evac_client` | Generated by Serverpod. Do not edit. |
| `campus_evac_flutter` | The app. `lib/world` only draws the 3D campus, `lib/game` has no drawing. |

The server sends each seat a view of its own five times a second. That view has
only the fields the seat may see, and a test checks that no clue for one seat
ever reaches the other.

## Requirements

- Flutter 3.47.6 or newer (built with 3.50.4)
- Serverpod CLI 4.2.0: `dart pub global activate serverpod_cli 4.2.0`

No database, Docker or Redis is needed.

## Run it

From `campus_evac_flutter`, build the web app and copy it to the server:

    flutter build web --wasm --base-href /
    xcopy /E /I /Y build\web ..\campus_evac_server\web\app

Then, from `campus_evac_server`:

    dart bin/main.dart

Open http://localhost:8082. To try it on one computer, use two windows for two
players, or choose
"On your own? Play both seats" and switch with Tab. M turns the sound off.

`--wasm` builds the app twice. Chrome and Edge run the WebAssembly version, and
other browsers get the JavaScript one. On a laptop with Intel Iris Xe graphics,
at the same full resolution, they drew 54 and 38 frames per second. In a game,
where the resolution adjusts itself, both draw 57 to 60.

After changing a `.spy.yaml` model or an endpoint, run `serverpod generate` in
`campus_evac_server`.

## How it looks and sounds

There are no model or texture files, and no audio files but the voices, which were
made with [ElevenLabs](https://elevenlabs.io). `lib/world` builds the campus from
the shared map and works out the light once, while the players are in the lobby.
Signs are painted from text, and `lib/game/sound_web.dart` makes the sounds.
The warden's camera shows that same campus, from the same game state. The 3D
view starts at a resolution an ordinary laptop can draw in time, and the engine
adjusts it from there. The Overpass font loads from Google Fonts.

## Escapes on Discord

After an escape the server can send the level, time and score to an
[n8n](https://n8n.io) workflow, which posts them in a Discord channel. It is off
until two values are set on the server. [n8n/README.md](n8n/README.md) has the
workflow and the steps.

## Test it

    cd campus_evac_shared && dart test
    cd campus_evac_server && dart test
    cd campus_evac_flutter && flutter test

`e2e/playthrough.mjs` plays the first level in real Chrome windows, from the menu
to the results. It walks, reads the screens, finds the answers and checks what
each player was sent. It needs Node 22 or newer, Chrome and a running server:

    node e2e/playthrough.mjs                     two players in two windows
    node e2e/playthrough.mjs --solo --mistakes   one player, some wrong choices
    node e2e/playthrough.mjs --lose              out of air
    node e2e/blackout.mjs                        the second level
    node e2e/hacker.mjs                          the third level
    node e2e/voices.mjs                          finds the lines in new recordings
    node e2e/rejoin.mjs                          dropping out and coming back
    node e2e/controls.mjs                        links, messages, keys and mouse
    node e2e/controls.mjs --phone                the same with thumbs

The other options are listed at the top of each file.

## Deploy to Serverpod Cloud

The game is live at https://campus-evac.serverpod.space. To put an update online,
from `campus_evac_server`:

    serverpod cloud auth login
    serverpod cloud deploy

Sign in once per computer. Every deploy rebuilds the web app first, using the
step in `scloud.yaml`. The game uses no database. If the cloud project has one
attached, the server leaves it alone.

To see what would be uploaded without deploying, add `--wet-run --show-files`.
`web/app` must be in that list, with its `flutter_scene_generated` files: they
are the 3D shaders, and without them players see "The 3D view did not load". Git
ignores that folder, so `.scloudignore` brings it back for deploys, and the build
removes the `.gitignore` files the 3D package puts inside it. `web/app/canvaskit`
stays out, because browsers get those files from Google.

Games live in the server's memory, so run a single instance. A deploy or restart
ends any game in progress.

On the Starter plan the server sleeps after about five minutes without visitors
and needs about 8 seconds to wake up. The start page and the app come from copies
near the visitor. So the game loads in the meantime, and the start page wakes the
server.

Do not keep the server awake around the clock, for example with an uptime
monitor. Starter pauses a project that uses more than its $5 of credits in a
month, which is at most 8 days of running time. A room where nobody does anything
for an hour closes for the same reason.
