# The new campus and its three levels

**The campus and its three levels are built.** This is the design they were built
from, agreed on 24 December 2026. The rules and numbers as they are in the code are in
[GAMERULES.md](GAMERULES.md), and the order of work is in
[BUILDPLAN.md](BUILDPLAN.md).

When a part is built, move its facts to GAMERULES.md or ARCHITECTURE.md in the
same commit and mark it here as built. Numbers marked *to tune* are a first guess
for the playtests.

## Why

- The campus is small: five rooms in 26 x 32 metres, and 54 metres from start to
  finish, which is 16 seconds of walking.
- The three levels play the same. They change the clock, the smoke and the number
  of decoys, never the rooms, the puzzles or the rules.

## The idea

One school with two floors and its grounds. Each level opens more of the same
campus and adds a rule of its own, so there is one map to build and test, not
three.

The feeling to aim for is a real school in a disaster film: long corridors with
doors along them, two staircases, a broadcast room, a gym, a sports field, and
something behind you that keeps coming. Here that is the smoke. Do not copy the
name, the badge or the exact look of any school from a film or series.

| | Level 1: Lockdown | Level 2: Blackout | Level 3: Fight Back |
| --- | --- | --- | --- |
| Name in the code | `lockdown` | `blackout` | `fightBack` |
| Opens | Ground floor and courtyard | Both floors and courtyard | Ground floor and all the grounds |
| New rule | Learn to work together | The power is out: a torch, and power for one zone at a time | Do not trust your own screens: a fake message, and a gate that locks again |
| Incidents | 3, always in the same order | 2 on the ground floor, then 2 upstairs | 2 on the ground floor, 1 in the gym, and the finale |
| Clock, *to tune* | 420 s | 540 s | 600 s |
| Extra decoys | 0 | 1 | 2 |
| Smoke for a wrong choice, *to tune* | 20 s | 30 s | 35 s |
| Hints | By themselves after 25 s, and on request | On request | 3 in the game |
| Way out | Front doors, courtyard | Front doors, courtyard | Front doors, field, main gate |

The levels replace Recruit, Operator and Specialist, which only had other numbers.
A level that is not finished has `isReady: false` and cannot be picked. All three can
be picked from the start, because a judge may play only once.

## The map

One unit is one metre. `x` grows to the east and `z` to the south, as in the code
today. Every rectangle is `minX, minZ, maxX, maxZ`.

- Ground floor at height 0, first floor at 3.8. Walls stay 3.4 high.
- Indoors 1800 square metres, with the grounds about 6040. Today it is 688.

### Ground floor

| Room | Rectangle | Used for |
| --- | --- | --- |
| Main hall | -6, 0, 6, 14 | Start at 0, 12. Access card, front door release |
| West corridor | -30, 0, -6, 4 | |
| East corridor | 6, 0, 30, 4 | |
| Library | -24, -10, -8, 0 | Fake message |
| Computer lab | -8, -10, 6, 0 | Compromised computer |
| Cafeteria | 6, -10, 24, 0 | Copied badge |
| West stairs | -30, -10, -24, 0 | Both floors |
| East stairs | 24, -10, 30, 0 | Both floors |

### First floor

| Room | Rectangle | Used for |
| --- | --- | --- |
| Upper hall | -6, 0, 6, 4 | |
| Upper west corridor | -30, 0, -6, 4 | |
| Upper east corridor | 6, 0, 30, 4 | |
| Staff room | -24, -10, -12, 0 | Too much access |
| Classroom 2-1 | -12, -10, -3, 0 | No puzzle. Clean air |
| Broadcast room | -3, -10, 6, 0 | The genuine announcement |
| Classroom 2-2 | 6, -10, 14, 0 | No puzzle. Clean air |
| Server room | 14, -10, 24, 0 | The clean backup |

### Grounds

| Place | Rectangle | Used for |
| --- | --- | --- |
| Courtyard | -16, 14, 16, 30 | Assembly point of levels 1 and 2, at 0, 24 |
| Gym | -36, 10, -16, 30 | Fake Wi-Fi |
| Sports field | -36, 30, 36, 74 | The run to the main gate |
| Main gate | -8, 74, 8, 84 | Finale. Assembly point of level 3, at 0, 80 |

### Doors

All are 2 metres wide. The place is the middle of the doorway.

| Floor | Between | At | Kind |
| --- | --- | --- | --- |
| Ground | Main hall, west corridor | -6, 2 | Fire door |
| Ground | Main hall, east corridor | 6, 2 | Fire door |
| Ground | West corridor, library | -16, 0 | Room |
| Ground | Main hall, computer lab | 0, 0 | Room |
| Ground | East corridor, cafeteria | 15, 0 | Room |
| Ground | West corridor, west stairs | -28.5, 0 | Stairs |
| Ground | East corridor, east stairs | 28.5, 0 | Stairs |
| Ground | Main hall, courtyard | 0, 14 | Front doors |
| First | West stairs, upper west corridor | -25.5, 0 | Stairs |
| First | East stairs, upper east corridor | 25.5, 0 | Stairs |
| First | Upper hall, upper west corridor | -6, 2 | Fire door |
| First | Upper hall, upper east corridor | 6, 2 | Fire door |
| First | Upper west corridor, staff room | -18, 0 | Room |
| First | Upper west corridor, classroom 2-1 | -9, 0 | Room |
| First | Upper hall, broadcast room | 0, 0 | Room |
| First | Upper east corridor, classroom 2-2 | 10, 0 | Room |
| First | Upper east corridor, server room | 19, 0 | Room |
| Grounds | Courtyard, gym | -16, 22 | Room |
| Grounds | Courtyard, sports field | 0, 30 | Gate |
| Grounds | Sports field, main gate | 0, 74 | Gate |

Doors of places a level does not use stay locked, with a sign that says so.

### Stairs

Each staircase has two flights with a landing at the north end. The outer flight
climbs north from the ground floor door, the inner one goes on south to the first
floor door. A rail between them runs along `x` = -27 or 27, from the doors to the
landing.

So every spot in a stairwell has one height, worked out from `x` and `z`. The
floor somebody is on changes only on the landing. No other place needs to know
about slopes.

### Walking

- Walking stays at 3.4 metres a second. **Running is new**, at 5.4 *(to tune)*:
  Shift on a keyboard, the edge of the pad on a phone.
- No more than about 15 seconds of running between two incidents. The longest
  way, from the start to the staff room, is about 78 metres, or 14 seconds.
- Level 1 is about 144 metres from start to finish, against 54 today.

## Smoke

Today smoke follows a fixed timetable for rooms in a line. In the new campus it
spreads through the doors:

- It starts in one place and reaches a neighbouring room some time after it
  reached this one: quickly through an open door, slowly through a closed one.
- How it thickens inside a room stays as it is: the curve in `smoke.dart`.
- Level 1: it starts at the west end, so it follows the team from the library to
  the cafeteria.
- Level 2: it starts at the west or the east stairs, at random. One staircase gets
  blocked, and only the warden sees which one in time.
- Level 3: it starts at the west end, as in level 1, but at full speed.
- The grounds and the two classrooms stay clear.
- **There must always be a way out.** A test plays many random games and checks
  that every open incident and the exit can be reached with air to spare.

## Level 1: Lockdown

Main hall, library, computer lab, cafeteria, then back to the front doors. The
card, the three puzzles and the last approval are the ones the game has today, in
their new places. The front door release takes over from the gate in the yard.

The player starts in front of the locked front doors, so they know from the first
second where they have to get out.

## Level 2: Blackout

**Power.** The warden can power one of four zones: ground west, ground east, first
west, first east. Switching takes 3 seconds *(to tune)*.

| | Zone with power | Zone without |
| --- | --- | --- |
| Light | On | Dark, only the torch |
| Terminals | Work | Off |
| Cameras | Work | Off |
| Fire doors | Held open, smoke passes quickly | Closed, but can be pushed open |

The halls and stairs always have weak emergency light. A room belongs to the zone
of its corridor. The lab and the broadcast room, which open onto the halls, belong
to ground east and first west.

So the warden has to follow the evacuee with the light. The desk says which zone the
next place needs.

**Incidents.** Two of the three on the ground floor, then two of the three upstairs, so
the stairs are climbed once.

**The stairs.** Smoke fills one staircase. The warden sees which one and sends the
evacuee to the other, and the marker follows.

The first version had five incidents in random order over both floors, no marker, and
a warden who could not see the evacuee in the dark. The owner played it on
24 December and found it too complicated: too much up and down.

## Level 3: Fight Back

Built on 25 December 2026. This simpler version replaces an earlier plan with both floors, darkness, six incidents
and two of them open at once, which had the same problem as the first level 2.

**The one new thing: do not trust your own screens.** The power is back, so there is no
torch, no switching of lights and no stairs. The team only ever moves forward.

| Step | Where | What happens |
| --- | --- | --- |
| 1 | Main hall | The access card, as in every level |
| 2 | Ground floor | Two of library, computer lab and cafeteria. The one nearer to the smoke comes first |
| 3 | Front doors | Open them together, as in the other levels, and go on into the courtyard |
| 4 | Gym | The fake Wi-Fi |
| 5 | Sports field | Its gate locks again. Then a run across the field |
| 6 | Main gate | The finale. The gate opens, and the assembly point is behind it |

At most about 225 metres of walking by the map, against about 300 in level 2.

### What the hacker does

Two tricks, each once in a game, and never both at the same time.

| Trick | When | How to notice | What to do |
| --- | --- | --- | --- |
| A message on the warden's desk says that the partner changed their choice | Once, after the evacuee has acted in one of the three puzzles, at random | The partner never said so. The evacuee's screen always shows what they really chose | Ask before approving. Whoever follows it only loses time: both act again |
| A door locks again | At the gate to the sports field, always. Outdoors the air is clear, so nobody is locked into smoke | It is red on the plan, and the evacuee stands in front of it | The evacuee reads four digits on the gate, the warden types them in |

The message never names what the evacuee chose. What it names is drawn from all the
other targets, whether they are right or wrong, so it gives nothing away.

### The finale: whose account was stolen?

Both players see the same four suspects. Each of the three puzzles clears one of them,
but on one player's screen only: two on one screen and one on the other, at random. At
the gate the evacuee locks somebody's account, and the warden approves the same one.

One player alone is left with two or three names, both together with one. A test checks
that over many games.

### What a wrong choice costs

Indoors the smoke comes closer, as in the other levels. In the gym and at the main gate
there is no smoke, so there it costs 30 seconds *(to tune)*.

## The new puzzles

**Changed on 27 December 2026.** The puzzles became steps of one attack, and the lab, the
cafeteria and the broadcast room got new ones. What players see now is in
[GAMERULES.md](GAMERULES.md). Below is the first design.

The rules of [GAMERULES.md](GAMERULES.md) hold for all of them: each player alone
is left with several equally likely targets, every game draws new names and
numbers, no trivia, nothing real, no attack explained. Each gets the same tests as
the puzzles of today.

| Puzzle | Evacuee sees | Warden sees | The answer | Tip afterwards |
| --- | --- | --- | --- | --- |
| **Server room**: clean backup | The backup drives with their time and a status light | When the attack began | The newest good backup from before the attack | A backup made after the attack may carry the problem with it |
| **Staff room**: too much access | The duty board: who has which job, and what that job needs | What each account is allowed to do | The account with access its job does not need | Give people only the access their job needs |
| **Broadcast room**: genuine announcement | Announcements waiting to go out, each with a name and a number to call back | The staff list with the real numbers, and who is on duty | The one with the right number from somebody on duty | Check an urgent request through a number you already know |
| **Gym**: fake Wi-Fi | A scanner with four networks of the same name, each with its code | Which code belongs to which place in the school | The one whose code does not belong in the gym | A familiar network name does not prove whose it is |

Decoys that keep the evidence split:

- **Server room:** a newer drive from after the attack, and a newer one from
  before it whose light shows it failed.
- **Staff room:** an account with less access than its job needs, and a job that
  really needs a lot of access.
- **Broadcast room:** a right number from somebody who is off duty.
- **Wi-Fi:** the wrong code is on the warden's list too, but for another place. So a
  code that is known is not enough, and one code of the gym is heard nowhere.

## Playing alone, and on a phone

One person in both seats must be able to finish every level, and so must a phone.
In level 2 the floor plan has two floors: side by side on a large screen, with a
switch on a phone.

## What to leave out first

If time runs short, in this order. The game stays whole at every point.

1. The gate that locks again.
2. The fake Wi-Fi. The gym then stays closed.
3. All of level 3. Two finished levels are better than three broken ones.
