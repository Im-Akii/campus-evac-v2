# Game rules

What happens in the game, with the exact numbers. Checked against the code at
`626699e` on 24 December 2026. If this file and the code disagree, the code is
right: fix this file in the same commit.

This is the game as it is live today. The bigger campus and the new levels are
planned in [CAMPUS.md](CAMPUS.md). Move their rules here once they are built.

The [README](../README.md) has the controls, the levels at a glance and the score.
This file has what is behind them.

## The idea

Two players, one locked campus. The **evacuee** is inside, in first person. The
**warden** sits at the security desk. Each sees half of every clue. The evacuee
acts on a target, and the warden authorizes the same one. No trivia: one player
could look up the answer alone.

The rooms are always in the same order: Foyer, Library, Computer Lab, Cafeteria,
Assembly Yard.

## The rooms

Every new game draws new names, numbers and answers. A wrong choice keeps the
puzzle that is on screen.

| Room | Evacuee sees | Warden sees | The answer | Tip afterwards |
| --- | --- | --- | --- | --- |
| Foyer | The number on the card they picked up | 3 trusted cards and who they are for | The card that was scanned | Check who is asking before you grant access |
| Library | Messages with sender, address, subject and preview | Trusted domains, one of which nobody used | The message whose domain is not on the list | A familiar name does not prove who sent it |
| Computer Lab | What each computer is doing, one at a time and up close | The traffic of all 4 computers | The busy computer with nothing on screen to explain it | Heavy traffic alone proves nothing |
| Cafeteria | The badge list, and the shortest time for each route | Where and when each badge was seen | The badge that was quicker than its route allows | Impossible travel can mean a copied badge |
| Assembly Yard | The gate release | The final approval | There is only one | None |

The Foyer and the yard are not incidents. They cost nothing and score nothing.

How the evidence stays split:

- **Library:** real and fake domains come from the same word list, so neither
  looks more suspicious.
- **Computer Lab:** a second computer is just as busy for a good reason, and a
  third shows the same empty screen but is quiet.
- **Cafeteria:** the impossible time can be the shortest, the longest or in
  between. One route in the directory was used by nobody.

All mail domains end in `.test`, which can never belong to anybody. No real
people, companies, malware or attacks. The puzzles teach how to spot and stop an
attack, never how to make one.

## The levels in numbers

Only these numbers change between the levels of today. The rooms, the puzzles and
the rules are the same in all three, which is what the new levels are meant to fix.

| | Recruit | Operator | Specialist |
| --- | --- | --- | --- |
| Name in the code | `recruit` | `standard` | `specialist` |
| Clock | 420 s | 420 s | 300 s |
| Smoke speed | 0.75 | 1 | 1.5 |
| Smoke added by a wrong choice | 20 s | 30 s | 35 s |
| Messages in the Library | 3 | 4 | 5 |
| Busy computers in the lab, of 4 | 2 | 3 | 3 |
| Badges in the Cafeteria | 3 | 4 | 5 |
| Hints by themselves | after 25 s without progress, and after a failed try | no | no |
| Hints to ask for | no limit | no limit | 2 in the game |

Operator and Specialist also have a badge that was used twice at one door, which
is normal.

## Clock, smoke and air

- In the tutorial there is no clock, no smoke and no loss of air. All three
  start when the first door opens.
- Smoke runs on a clock of its own, at the speed of the level. By that clock it
  reaches the Foyer at 6 s, the Library at 110 s, the lab at 210 s and the
  Cafeteria at 300 s, or 12 s after the team secured that room if that is
  sooner. It is thickest 80 s later. The yard is always clear.
- The evacuee loses air only in smoke thicker than 0.25, up to 3.2 points a
  second, and gets 2 a second back in clean air. Air starts at 100.
- The game is lost when the air or the clock runs out, or when a player who
  dropped out is not back within 10 seconds.

## What counts as a wrong choice

| What happens | Smoke | Counted | Evidence |
| --- | --- | --- | --- |
| Both pick the same target, and it is wrong | Jumps ahead | Yes | Stays the same |
| They pick different targets | Nothing | No | Stays the same |
| The warden picks another card in the Foyer | Nothing | No | The card stays on the reader |

After the first two, both have to act again. The message never says who was right.

## Hints and marks

- Hints explain the method, never the answer.
- The warden can mark up to 2 devices, only in the room being worked on. A mark
  shows the evacuee where something is, not whether it is right.

## Messages

For teams without a call, and only for them: one person in both seats has no
messages. At most 160 characters each, and the last 10 are kept. Ready-made
phrases hold only what is on the sender's own screen.
