# Tech stack

What the project is built with, and what it is not. Checked against the code at
`626699e` on 24 December 2026. If this file and the code disagree, the code is
right: fix this file in the same commit.

## Versions

The minimum is what the `pubspec.yaml` files ask for. The version in use comes
from `pubspec.lock`.

| Part | Version in use | Asked for | Where it is set |
| --- | --- | --- | --- |
| Flutter | 3.50.4 | 3.47.6 or newer | `campus_evac_flutter/pubspec.yaml`, `.github/workflows` |
| Dart | 3.14.4 | 3.12.2 or newer | every `pubspec.yaml` |
| Serverpod: `serverpod`, `serverpod_client`, `serverpod_flutter`, `serverpod_test` | 4.2.0 | exactly 4.2.0 | server, client and app `pubspec.yaml` |
| Serverpod CLI | 4.2.0 | the same as the packages | `.github/workflows` |
| `flutter_scene` (3D) | 0.25.1 | ^0.25.1 | app `pubspec.yaml` |
| `google_fonts` | 8.2.1 | ^8.1.0 | app `pubspec.yaml` |
| `vector_math` | 2.4.4 | ^2.1.4 | app `pubspec.yaml` |
| `web` (browser APIs) | 1.1.2 | ^1.1.0 | app `pubspec.yaml` |
| `relic` (web server inside Serverpod) | 2.0.0 | comes with Serverpod | `pubspec.lock` |
| `test` | 1.32.0 | ^1.25.5 | server and shared `pubspec.yaml` |
| Node, for the browser tests | 24.13.0 | 22 or newer | `e2e/browser.mjs` |

Look up the current docs of `flutter_scene` and Serverpod before using an API
that is not in this code yet. Both change quickly, and Serverpod's older
streaming *endpoints* are deprecated in favour of streaming *methods*.

## What each part does

| Layer | Choice | Notes |
| --- | --- | --- |
| App | Flutter for the web, built with `--wasm` | Chrome and Edge run WebAssembly, other browsers the JavaScript version |
| 3D | `flutter_scene` on WebGL2 | Everything is built in code from the shared map |
| Lettering | Overpass, through `google_fonts` | Loaded from Google Fonts while the app starts |
| Sound | Tones made in the browser | `lib/game/sound_web.dart` |
| Voices | Two recordings, made once with ElevenLabs. Nothing is generated during a game, and there is no key | `assets/voices` in the app. 1.3 MB, loaded in the lobby |
| Live connection | One Serverpod streaming method per seat | `play` in `game_endpoint.dart` |
| Game state | The server's memory | One server instance, because rooms are not shared |
| Escapes on Discord | An n8n workflow, called by the server after an escape | `n8n/README.md`. Off without `RESULTS_ADDRESS` and `RESULTS_KEY` on the server. No extra package |
| Hosting | Serverpod Cloud, project `campus-evac` | Region Europe, Starter plan, 256 MB, 0 to 1 instances |
| Checks | GitHub Actions on `main` | Format, analyze, and the shared and server tests. The app and browser tests run by hand |

The folders for Android, iOS, macOS and Linux come from the Flutter template.
Only the web version is built, tested and deployed.

## Not used

No database, Redis, Docker, accounts or sign-in. No model or texture files, and no
audio files but the two voices. No AI features during a game and no microphone. Do not add one of these without
deciding it in [BUILDPLAN.md](BUILDPLAN.md) first.

Serverpod Cloud has an empty database attached to the project anyway.
`lib/src/memory_only.dart` keeps the server from using it, because preparing it
took 2 to 3 seconds of every start.

## Drawing a whole school

It took **no new package**, no asset files and no database. What matters for its
speed, with `flutter_scene` 0.25.1:

- **Lamps do nothing on our surfaces.** They use `UnlitMaterial`, with the light
  worked out while loading. The engine has a `SpotLight`, but to use it
  every surface would need a lit material. What that costs was not measured.
- **Fog does work on them**, linear or exponential, in any colour. So the torch is
  dark fog, which hides what is far away, with a dark layer over the picture that
  is clear in the middle. A torch always points where the player looks, so its
  light is always in the middle of the screen.
- **What is outside the picture is skipped** by the engine (`frustumCulled`, on by
  default). What is behind a closed door is not, so `CampusScene` has to hide it
  itself, as it does today.
- **Everything in a room is one shape per material**, and so is everything outdoors.
  More furniture hardly costs anything, more materials do.
- The engine also has `InstancedMesh` for many copies of one shape. It is not used.

### Speed goals

| Computer | Goal |
| --- | --- |
| The friend's faster laptop | 60 frames per second in every level |
| The laptop it is built on, Intel Iris Xe | At least 30 in every level, and at least 50 in level 1 |

The engine lowers the sharpness by itself when frames run late. Measured values are
in [BUILDPLAN.md](BUILDPLAN.md).

## Commands

From the repository root unless it says otherwise.

| To | Run |
| --- | --- |
| Get packages | `flutter pub get` |
| Regenerate after changing a `.spy.yaml` model or an endpoint | `serverpod generate` in `campus_evac_server` |
| Format | `dart format .` |
| Analyze | `dart analyze --fatal-infos` |
| Test the rules | `dart test` in `campus_evac_shared` |
| Test the server | `dart test` in `campus_evac_server` |
| Test the app | `flutter test` in `campus_evac_flutter` |
| Build the web app into the server | `serverpod run flutter_build` in `campus_evac_server` |
| Run it | `dart bin/main.dart` in `campus_evac_server`, then open http://localhost:8082 |
| Play it in real browsers | `node e2e/playthrough.mjs`, see the [README](../README.md#test-it) |
| Deploy | `serverpod cloud deploy` in `campus_evac_server` |

Ports when running it: 8080 for the API and 8082 for the web app.

## Things that go wrong

- **"The 3D view did not load".** The shaders of `flutter_scene` are missing
  from the build. They are the `flutter_scene_generated` files. Git ignores
  them, so `.scloudignore` brings them back for deploys.
- **Never edit generated code:** `campus_evac_client` and
  `campus_evac_server/lib/src/generated`.
- **A push to `main` does not update the live game.** Only a deploy does. The
  deploy workflow runs for the branch `deploy`, or by hand.
- **The deploy command can stop while the deploy goes on in the cloud.** Ask
  what is live with `scloud status live` before deploying again.
- **Do not keep the server awake.** Starter pauses the project when it has used
  its $5 of credits for the month, at most 8 days of running time. The free
  trial ends on 22 January 2027, after the judging.
