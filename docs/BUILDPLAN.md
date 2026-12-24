# Build plan

What is done, what is left, and what was decided. Last updated on 24 December
2026. The live game is `ba56751`. Update it when something here changes, in the
same commit.

Only write **done** for something that was seen working, and say how it was
checked. Everything else goes under *Left to do* or *Not checked yet*.

## The goal

Win the [AppStorm hackathon](https://luma.com/im2abt83) with a working Flutter
app and a live backend on Serverpod Cloud. A polished, reliable demo matters more
than extra features.

| Date | What |
| --- | --- |
| 2 January 2027 | Last day for new features |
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
| New on `main` | The school with two floors and levels 1 and 2, see [CAMPUS.md](CAMPUS.md). Built and tested on one PC. **Not live yet** |

## Done

| Part | How it was checked |
| --- | --- |
| Five rooms, three randomised puzzles, tutorial and escape | Tests, and whole games in Chrome |
| Neither player can solve a puzzle alone | Tests over many random games, for each role by itself |
| No player is sent the other one's clues | A test on every field, and on what two real browsers received |
| Smoke, air, clock, three levels, hints, score and results | Tests, and games won and lost in Chrome |
| Rooms by code or link, messages, dropping out and coming back | Tests, and `rejoin.mjs` and `controls.mjs` in Chrome |
| One person in both seats | Whole games in Chrome |
| Phone layout and touch | Whole games in Chrome at 390 x 844, imitating a phone, and the controls at 844 x 390. Also seen on a real phone, where the size was found right |
| 54 to 60 frames per second | Measured in games on a laptop with Intel Iris Xe. It fell to 49 with the PC busy |
| Live on Serverpod Cloud | See *Checked on the live site* |

## Checked on the new school

On 24 December 2026, with real Chrome windows on the laptop it is built on (Intel
Iris Xe), against a server on the same PC:

| Check | Result |
| --- | --- |
| Tests | 38 for the rules, 109 for the server, 76 for the app, all passed. Format and analysis clean |
| Level 1, two players, wrong choices | Escaped, 960 points |
| Level 1, one person, phone size, by touch | Escaped, 1000 points, 59 to 60 frames per second |
| Level 1, staying in the smoke | Lost, out of air after 233 s |
| Level 2, two players | Escaped, 1000 points in 148 s, 57 to 60 frames per second. The stairs were needed twice |
| Level 2, one person, phone size, by touch | Escaped, 1000 points in 143 s, 59 frames per second |
| Level 2 before and after it was made simpler, 40 random games | The stairs 3.2 times on average before, always twice now. 379 metres of walking before, 304 now |
| Neither browser received the other one's clues | Passed on both levels |
| Dropping out and coming back, messages, mouse, keys and thumbs | Passed |
| Speed of level 1, one window | 53 to 60 frames per second. 54 to 60 with two windows on the same PC, and now and then 18 to 51 there |
| Longest pause in the lobby | 1.7 s, when the browser prepares the 3D engine. The live game had 1.7 s in the same test |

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

In this order. The design behind steps 1 to 4 is in [CAMPUS.md](CAMPUS.md).

| Step | Ready by | Finished when |
| --- | --- | --- |
| 1. The empty campus. **Done on 24 December** | 26 December | Somebody can walk and run through both floors, up and down both staircases and across the grounds, on a laptop and at phone size. Speed and loading time are measured and written down here |
| 2. Level 1 in the new campus. **Done on 24 December**. The owner played it and finds it easy | 28 December | A whole game with two players, and one alone, from the hall to the courtyard. At least as good as the live game |
| 3. Level 2. **Done on 24 December**, and made simpler the same evening, because the owner found the first version too complicated. The owner played the simpler one and finds it just right | 31 December | The same for level 2: power, torch, spreading smoke, three new puzzles, random order |
| 4. Level 3, in the parts below. **Waits for the owner's go** | 2 January | The same for level 3: the grounds, the hacker's two tricks, the finale |
| 5. Finish | 6 January | No new features. Two real people play every level on their own devices with sound on. Then fixes, the demo recording and the submission |

The parts of step 4. Each one is tested and pushed before the next begins, and the level
stays hidden (`isReady: false`) until the last one is done.

| Part | What gets built | Finished when |
| --- | --- | --- |
| 4.1 The field | The grounds can be walked on, up to the main gate. Goals and the stand block the way | The speed on the field is measured. **Below 50 frames per second on the building laptop, the scenery gets simpler before anything else is built** |
| 4.2 The way forward | The level's plan: two rooms, front doors, gym, main gate, with the arrow, the plan of the grounds and the second assembly point | A game can be walked from start to finish, with the finale left empty |
| 4.3 The gym | The hall from the inside, and the fake Wi-Fi with both screens | Tests show that neither player alone can do better than a guess |
| 4.4 The finale | Four suspects, cleared on one screen each, and the main gate | The same tests, and no player is sent whom the other one cleared |
| 4.5 The hacker | The fake message and the gate that locks again | Tests for both tricks, and that they never give an answer away |
| 4.6 The whole level | Browser games with two players, alone and on a phone, and levels 1 and 2 once more | Everything passes. Then the owner plays it |

How to work on them:

- In small commits. The live game stays as it is until a step is better than what
  is live.
- A step goes to `main` and live only when it is a complete game: format, analysis
  and all tests pass, whole games were played in a real browser, and no player was
  sent the other one's clues.
- Each step ends with the owner playing it. What feels wrong is fixed before the
  next step starts.
- If a step is late, leave things out in the order given in CAMPUS.md. After
  2 January nothing new goes in. If a level is not finished then, its button does
  not go into the game.

### Watch out for

| Risk | What to do about it |
| --- | --- |
| The sports field draws too slowly once people walk on it | Part 4.1 measures it before anything is built on top. See the speed goals in [TECHSTACK.md](TECHSTACK.md) |
| The fake message confuses people instead of surprising them | It comes once, costs only time, and the results explain it |
| A big map feels empty | Running, incidents close together, and smoke that decides the route |
| The smoke closes the only way out | A test plays many random games and checks that there is a way |
| The browser tests walk to fixed points on the old map | Update them within each step, not at the end |

## Not checked yet

- Which kinds of phones it works on. One phone was tried, of an unknown make. No
  iPad.
- Safari and Firefox. The JavaScript version was only tried in Chrome.
- A whole game with a phone held sideways, and the Operator level since the
  messages came in.
- How the sounds are to listen to. Tests only prove that they play.
- More than a few games at the same time.
- The new school on a real phone, on any other computer, and online.
- Whether levels 1 and 2 are fun for people who do not know the game. The owner found
  both right, and everybody else who played them was a test. In random games that wait
  35 seconds at every puzzle, level 2 could always be won.
- How to try an unfinished step on the friend's laptop. It can only open the live
  site so far.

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
| One big campus, and each level opens more of it | One map to build and test instead of three. It replaces the earlier decision to add no rooms (24 December) |
| Each level adds a rule, not only numbers | The three levels of today feel the same |
| All levels can be picked from the start | A judge may play only once |
| Level 2 has two incidents per floor and one trip up the stairs | The owner found five in random order too much up and down (24 December) |
| Level 3 only goes forward and has two tricks | The first plan had six incidents, both floors and darkness. That would have been worse than the first level 2 (24 December) |
| No third player for now | Judges may be alone or two, and everything is built for two seats. It can become an option after level 3 |
| The size of the campus is not cut for the slower laptop | The owner's decision on 24 December: about 30 frames per second is acceptable there, and a friend's faster laptop is available |
| Level 1 stays light to draw | Nobody knows what computers the judges use, and it is the level they will most likely open first |

## Not in scope

Rooms and puzzles that are not in [CAMPUS.md](CAMPUS.md), AI features, accounts, a
high score list, voice chat. Nothing from this list before everything under *Left
to do* is finished.
