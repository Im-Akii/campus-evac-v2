# Build plan

What is done, what is left, and what was decided. Last updated on 24 December
2026, at `ba56751`. Update it when something here changes, in the same commit.

Only write **done** for something that was seen working, and say how it was
checked. Everything else goes under *Left to do* or *Not checked yet*.

## The goal

Win the [AppStorm hackathon](https://luma.com/im2abt83) with a working Flutter
app and a live backend on Serverpod Cloud. A polished, reliable demo matters more
than extra features.

| Date | What |
| --- | --- |
| 4 January 2027 | Polish and playtests finished |
| 6 January 2027 | Record the demo and submit |
| 7 January 2027 | Submission deadline |
| 8 January 2027 | Judging |
| 10 January 2027 | Winners |
| 22 January 2027 | The Serverpod Cloud trial ends |

## Where it stands

| | |
| --- | --- |
| Live | https://campus-evac.serverpod.space, version `ba56751`, deployed on 24 December |
| Main branch | `main` |
| Branch `redesign` | Merged into `main`, nothing new goes there |

## Done

| Part | How it was checked |
| --- | --- |
| Five rooms, three randomised puzzles, tutorial and escape | Tests, and whole games in Chrome |
| Neither player can solve a puzzle alone | Tests over many random games, for each role by itself |
| No player is sent the other one's clues | A test on every field, and on what two real browsers received |
| Smoke, air, clock, three levels, hints, score and results | Tests, and games won and lost in Chrome |
| Rooms by code or link, messages, dropping out and coming back | Tests, and `rejoin.mjs` and `controls.mjs` in Chrome |
| One person in both seats | Whole games in Chrome |
| Phone layout and touch | Whole games in Chrome at 390 x 844, imitating a phone, and the controls at 844 x 390. The version before the smaller letters was also tried on a real phone |
| 54 to 60 frames per second | Measured in games on a laptop with Intel Iris Xe. It fell to 49 with the PC busy |
| Live on Serverpod Cloud | See *Checked on the live site* |

## Checked on the live site

Version `ba56751`, on 24 December 2026, with real Chrome windows on one PC:

| Check | Result |
| --- | --- |
| The site sends the file that was built and tested | Yes, compared byte by byte |
| Whole game with two players and wrong choices | Escaped, 960 points |
| Neither browser received the other one's clues | Passed |
| Whole game by one person at phone size, by touch | Escaped, 1000 points |
| Link, messages, mouse and keyboard | Passed |
| Speed | 58 to 60 frames per second in one window. 41 to 56 with two windows on the same PC, which only happens in tests |

With the version before it, opening the game while the server slept showed the
menu after 3.3 s, and the lobby 3.9 s after pressing the button. The server itself
took 6.8 s to wake up.

Checked on `65f032f`, a few hours earlier, and not again since: dropping out and
coming back, and a whole game on Specialist.

Fixed in `5a99aad`: about once in 40 times the game took the mouse back after
the player let go of it, and about once in 12 it did not return it after a quick
message. It asked the browser again before the browser had answered.

## Left to do

In this order. The first three matter most for the demo.

1. **Look at the smaller letters on a real phone.** The size is one number,
   `_shortSide` in `phone_size.dart`: higher makes everything smaller.
2. **Play it with two real people**, each on their own device, with sound on.
3. **Record the demo and submit**, by 6 January.

## Not checked yet

- Which kinds of phones it works on. One phone was tried, of an unknown make. No
  iPad.
- Safari and Firefox. The JavaScript version was only tried in Chrome.
- A whole game with a phone held sideways, and the Operator level since the
  messages came in.
- How the sounds are to listen to. Tests only prove that they play.
- More than a few games at the same time.

## Open questions for the organisers

Ask on the AppStorm Discord. Nothing here has been confirmed.

- May an entry build on an existing project? Until that is confirmed, **copy no
  code or assets from the old campus-evac project.**
- How large may a team be?
- What are the judging criteria?
- What are the rules on tools and outside help?

## Decisions

| Decision | Why |
| --- | --- |
| The server decides everything, the app only shows it | No cheating, and both players always see the same game |
| The evacuee acts first, then the warden confirms the same target | The puzzle needs both players, not just both screens |
| A wrong choice keeps the same puzzle | Players learn from it instead of starting over |
| The puzzles are never trivia | One player could look up the answer |
| `flutter_scene` for 3D, not a flat map | It runs smoothly in a browser. The logic does not depend on it, so a flat map stays possible |
| Everything drawn and played from code, no asset files | Small download, and no questions about who owns it |
| Rooms in memory, one server | Simple, and enough for the judging. A deploy ends the games being played |
| No accounts | Judges can play from a link at once |
| One person can hold both seats | Judges may be alone |
| Messages in the game | A team without a call can still play |
| The server may sleep between games | Staying awake would use up the month's credits |

## Not in scope

Extra rooms, AI features, accounts, a high score list, voice chat. Nothing from
this list before everything under *Left to do* is finished.
