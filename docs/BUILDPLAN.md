# Build plan

What is done, what is left, and what was decided. Last updated on 1 January
2027. The live game is `fe4026b`, with the voices and the results for n8n. Update it when something here changes, in the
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
| 7 January 2027 | Submission deadline. The event page ends at **04:30 Indian time**, so the last evening is the 6th |
| 8 January 2027 | Judging |
| 10 January 2027 | Winners |
| 22 January 2027 | The Serverpod Cloud trial ends |

### What the organisers look for

From the event page, read on 26 December. It gives no points or weights.

1. It works: deployed and reachable.
2. It uses Serverpod properly, not only as a thin wrapper around an API.
3. A clean, usable Flutter interface.
4. A clear idea, something a real person would open twice.
5. Bonus for creative use of the partner tools: ElevenLabs, Fish Audio, n8n, Adaption.

The voices of the school speakers and the hacker are made with ElevenLabs. They are
live since 31 December. Every escape is posted on Discord through n8n, see step 4d. Submissions happen on the AppStorm Discord, so
being in it is required. Solo and team entries are both allowed.

## Where it stands

| | |
| --- | --- |
| Live | https://campus-evac.serverpod.space, version `fe4026b`: three levels, the puzzles as one attack, the voices, and every escape sent to n8n. Deployed on 1 January, before 11:10 |
| Main branch | `main` |
| Branch `redesign` | Merged into `main`, nothing new goes there |

## Done

| Part | How it was checked |
| --- | --- |
| Five rooms, three randomised puzzles, tutorial and escape | Tests, and whole games in Chrome |
| Neither player can solve a puzzle alone | Tests over many random games, for each role by itself |
| No player is sent the other one's clues | A test on every field, and on what two real browsers received |
| Smoke, air, clock, three levels, hints, score and results | Tests, and games won and lost in Chrome |
| Rooms by code or link, messages, dropping out and coming back | Tests, and `rejoin.mjs` and `controls.mjs` in Chrome. On 24 December the owner also played the live game online with a friend: it worked, and they talked through the messages in the game |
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

## Checked on level 3

On 25 December 2026, on the same laptop, against a server on the same PC:

| Check | Result |
| --- | --- |
| Tests | 38 for the rules, 121 for the server, 83 for the app, all passed. Format and analysis clean |
| Level 3, two players | Escaped, 1000 points in 131 s |
| Level 3, one person, phone size, by touch | Escaped, 1000 points in 127 s |
| Speed in the gym and on the sports field | 59 to 60 frames per second, with two windows on the same PC. The goal was 50, so the scenery stays |
| Neither browser received the other one's clues | Passed. Whom the other player's logs clear is checked by a test over 20 games |
| The fake message | Came once in each of the browser games. Tests over 60 games: never the evacuee's own choice, and sometimes the right answer by chance |
| Level 2, two players | Escaped, 1000 points in 132 s, 57 to 60 frames per second |
| Level 1, two players, one wrong choice | Escaped, 960 points, 59 to 60 frames per second |
| Dropping out and coming back, messages, mouse and keys | Passed |

Twice in a row the app did not start within a minute in a test browser, once each for
levels 1 and 2. The server answered normally, and the same build passed every run
after that. The cause was not found. The PC had about 800 MB of memory free a few
minutes later.

## Checked on the new puzzles

On 27 December 2026, on the same laptop, against a server on the same PC:

| Check | Result |
| --- | --- |
| Tests | 38 for the rules, 122 for the server, 95 for the app, all passed. Format and analysis clean |
| Nobody can solve a puzzle alone | Tests over 600 random games for each puzzle and each player |
| Level 1, two players, one wrong choice | Escaped, 960 points |
| Level 2, two players | Escaped, 1000 points |
| Level 3, one person, phone size, by touch | Escaped, 1000 points |
| Final build: level 3 with two players, level 2 alone at phone size by touch | Both escaped, 1000 points each, 59 to 60 frames per second |
| Neither browser received the other one's clues | Passed on all three levels |

## Checked on the live site

Version `fd1910b`, on 31 December 2026 after 13:19, with real Chrome windows on one PC:

| Check | Result |
| --- | --- |
| The site sends the files that were built and tested | Yes, both versions of the app and both recordings compared by checksum |
| Level 3 with two players | Escaped, 1000 points in 161 s, 57 to 59 frames per second |
| Level 2 with two players | Escaped, 1000 points in 138 s, 50 to 59 frames per second |
| The voices on levels 2 and 3 | Every line once. The warden hears only the hacker |
| Level 1 by one person at phone size, by touch | Six games. Four passed every check. In one the team escaped with 1000 points, but one check failed, and which one was not recorded. One stopped at the assembly point, most likely because the test still wanted to walk when the game was over. The test was changed, and the two games after that passed |
| Neither browser received the other one's clues | Passed on levels 2 and 3 |
| Dropping out and coming back | Passed |
| Errors in the server's log | None |

On an earlier version, on 25 December, the evacuee's request at the front doors never took effect in one phone game, and the
test gave up after 8 seconds. The cause was not found. It did not happen in the next two
games, nor in 27 presses in a row that were counted in the library. The button stays on
the screen until the request has arrived, so a player would press it again.

Measured on an earlier version, and not again since: opening the game while the server
slept showed the menu after 3.3 s, and the lobby 3.9 s after pressing the button. The
server itself took 6.8 s to wake up.

## Left to do

In this order. The design behind steps 1 to 4 is in [CAMPUS.md](CAMPUS.md).

| Step | Ready by | Finished when |
| --- | --- | --- |
| 1. The empty campus. **Done on 24 December** | 26 December | Somebody can walk and run through both floors, up and down both staircases and across the grounds, on a laptop and at phone size. Speed and loading time are measured and written down here |
| 2. Level 1 in the new campus. **Done on 24 December**. The owner played it and finds it easy | 28 December | A whole game with two players, and one alone, from the hall to the courtyard. At least as good as the live game |
| 3. Level 2. **Done on 24 December**, and made simpler the same evening, because the owner found the first version too complicated. The owner played the simpler one and finds it just right | 31 December | The same for level 2: power, torch, spreading smoke, three new puzzles, random order |
| 4. Level 3. **Done on 25 December**, and live. The owner finds it good | 2 January | The same for level 3: the grounds, the hacker's two tricks, the finale |
| 4b. Voices for the school speakers and the hacker. **Done on 31 December** with ElevenLabs: Alice for the school, Callum for the hacker. Level 3 (twice) and level 2 with two players, and level 1 alone at phone size, all escaped with 1000 points. Every line came once and at the right time, 52 to 60 frames per second, and one reading of 30 in the gym that did not come back. Live since the same day | 2 January | The real recordings are in, both are good to listen to, and the game names ElevenLabs |
| 4c. The puzzles as one attack. **Done on 27 December**, and live, because the owner found the old ones vague and not about security. The owner played the new ones and finds them better, and to be solved by thinking | 2 January | The owner finds them clear, and it is live |
| 4d. Every escape on Discord, through n8n. **Built on 31 December, live since 1 January.** On the live site, a level 3 game with two players ended with 1000 points in 118 s, and the message with these numbers was in the real Discord channel, without any help. n8n refuses messages without the right key. Discord had refused the first message, because the webhook belonged to a forum channel. It posts to the text channel `general` now. The n8n trial ends about 15 January. The code and the workflow file are there, see [n8n/README.md](../n8n/README.md). Checked on a PC with a stand-in for n8n: a level 1 game with one wrong choice arrived once, with the numbers of the results screen. With the stand-in off, the game ended normally with 1000 points and the log had one warning. A lost game sent nothing. 132 server tests passed | 2 January | The owner has the n8n account and the Discord channel, a game on the live site shows up in the channel, and the live server's log is clean |
| 4e. The demo video. **Made on 1 January**, not in this repository: 1:54 at 1920 x 1080, with an ElevenLabs narrator, subtitles, and the real n8n run and Discord message. Filmed in real games of all three levels, played by the browser scripts. Checked that it plays, frame by frame in samples, and not by ear. The event page says nothing about a video or its length | 6 January | The owner has watched it with sound and finds it right |
| 5. Finish | 6 January | No new features. Two real people play every level on their own devices with sound on. Then fixes, the demo recording and the submission |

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
| The fake message confuses people instead of surprising them | It comes once, costs only time, and the results explain it |
| A big map feels empty | Running, incidents close together, and smoke that decides the route |
| The smoke closes the only way out | A test plays many random games and checks that there is a way |
| The browser tests walk to fixed points on the old map | Update them within each step, not at the end |

## Not checked yet

- Which kinds of phones it works on. One phone was tried, of an unknown make. No
  iPad.
- Safari and Firefox. The JavaScript version was only tried in Chrome.
- A whole game with a phone held sideways.
- How the sounds and the voices are to listen to. Tests only prove that they play.
- Whether the free plan of ElevenLabs is fine for a hackathon. It is for non-commercial
  use and asks for the credit that is on the start page.
- More than a few games at the same time.
- The new school on a real phone, and on any other computer.
- Whether real people understand the new puzzles without help.
- Level 3 with two real people. It went live a day after the owner's game with a friend,
  and the browser tests never fall for the hacker.
- Whether levels 1 and 2 are fun for people who do not know the game. The owner found
  both right. What the friend thought of the game is not written down. In random games that wait
  35 seconds at every puzzle, level 2 could always be won.
- How to try an unfinished step on the friend's laptop. It can only open the live
  site so far.

## Open questions for the organisers

Ask on the AppStorm Discord. Nothing here has been confirmed.

- May an entry build on an existing project? Until that is confirmed, **copy no
  code or assets from the old campus-evac project.**
- How large may a team be?
- Is there a rubric with points, beyond the list on the event page?
- At what time on 7 January do submissions close?
- What are the rules on tools and outside help?

## Decisions

| Decision | Why |
| --- | --- |
| The server decides everything, the app only shows it | No cheating, and both players always see the same game |
| The evacuee acts first, then the warden confirms the same target | The puzzle needs both players, not just both screens |
| A wrong choice keeps the same puzzle | Players learn from it instead of starting over |
| The puzzles are never trivia | One player could look up the answer |
| `flutter_scene` for 3D, not a flat map | It runs smoothly in a browser. The logic does not depend on it, so a flat map stays possible |
| Everything drawn and played from code, no asset files but two voices | Small download, and no questions about who owns it |
| One attack, with an alert in every room | The owner found the puzzles vague and not related to cybersecurity (27 December) |
| No quiz questions such as "What is phishing?" | One player could answer them alone |
| Recorded voices, not made during a game | Nothing to pay for, wait for or fail while the judges play. The organisers give a bonus for creative use of partner tools (27 December) |
| The server tells n8n about an escape, and only n8n knows Discord | The game never waits for it and knows no Discord address. Nothing about the players is sent (31 December) |
| The name of a room is said once | The owner's idea. Every time would get in the way of the players talking |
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
