# Game rules

What happens in the game, with the exact numbers. Checked against the code on
24 December 2026. If this file and the code disagree, the code
is right: fix this file in the same commit.

The [README](../README.md) has the controls, the levels at a glance and the score.
This file has what is behind them. Level 3 is still a plan, see
[CAMPUS.md](CAMPUS.md). The version that is live is older and smaller, see
[BUILDPLAN.md](BUILDPLAN.md).

## The idea

Two players, one locked school. The **evacuee** is inside, in first person. The
**warden** sits at the security desk. Each sees half of every clue. The evacuee
acts on a target, and the warden authorizes the same one. No trivia: one player
could look up the answer alone.

Every game starts at the front doors, which are locked. The tutorial opens the
corridors, each incident brings the team closer, and the front doors are the way
out.

## The incidents

Every new game draws new names, numbers and answers. A wrong choice keeps the
puzzle that is on screen.

| Place | Evacuee sees | Warden sees | The answer | Tip afterwards |
| --- | --- | --- | --- | --- |
| Main Hall, tutorial | The number on the card they picked up | 3 trusted cards and who they are for | The card that was scanned | Check who is asking before you grant access |
| Library | Messages with sender, address, subject and preview | Trusted domains, one of which nobody used | The message whose domain is not on the list | A familiar name does not prove who sent it |
| Computer Lab | What each computer is doing, one at a time and up close | The traffic of all 4 computers | The busy computer with nothing on screen to explain it | Heavy traffic alone proves nothing |
| Cafeteria | The badge list, and the shortest time for each route | Where and when each badge was seen | The badge that was quicker than its route allows | Impossible travel can mean a copied badge |
| Server Room | Backup drives, when each was saved and whether it is complete | When the attack began | The newest complete backup from before the attack | A backup made after an attack may carry the problem with it |
| Staff Room | Who has which job, and what that job needs | What each account may use | The account with access its job does not need | Give people only the access their job needs |
| Broadcast Room | Announcements with a sender and a number to call back | The staff list with the real numbers, and who is on duty | The one with the right number from somebody on duty | Check an urgent request through a number you already know |
| Main Hall, front doors | The front door release | The final approval | There is only one | None |

The tutorial and the front doors are not incidents. They cost nothing and score
nothing.

How the evidence stays split:

- **Library:** real and fake domains come from the same word list, so neither
  looks more suspicious.
- **Computer Lab:** a second computer is just as busy for a good reason, and a
  third shows the same empty screen but is quiet.
- **Cafeteria:** the impossible time can be the shortest, the longest or in
  between. One route in the directory was used by nobody.
- **Server Room:** any of the three complete drives can be the last one before the
  attack. The letters are in another order than the times.
- **Staff Room:** the wrong account may use as many things as its job needs, but one
  of them is a different one. Another account has too little, which is harmless.
- **Broadcast Room:** one announcement has the right number of somebody who is off
  duty.

All mail domains end in `.test`, which can never belong to anybody. No real
people, companies, malware or attacks. The puzzles teach how to spot and stop an
attack, never how to make one.

## The levels

| | Level 1: Lockdown | Level 2: Blackout |
| --- | --- | --- |
| Name in the code | `lockdown` | `blackout` |
| Open | Ground floor and courtyard | Both floors and the courtyard |
| Incidents | Library, lab, cafeteria, always in this order | 2 of the 3 on the ground floor, then 2 of the 3 upstairs. Other rooms every game |
| Stairs | None | Up once and down once |
| Power | On | One zone at a time |
| Clock | 420 s | 540 s |
| Smoke clock | 0.75 as fast as the real one | As fast as the real one |
| Smoke added by a wrong choice | 20 s | 30 s |
| Extra decoys | 0 | 1 |
| Hints by themselves | After 25 s without progress, and after a failed try | No |
| Hints to ask for | No limit | No limit |
| The next place is marked in the view | Yes | Yes. Before the stairs, the warden has to choose which ones |

From level 2 on, a badge was also used twice at one door, which is normal.

## The blackout

- The warden can give power to **one of four zones**: Ground West, Ground East, First
  West, First East. Switching takes 3 seconds, in which no zone has any.
- The computer lab is in Ground East and the broadcast room in First West. The halls
  and the stairs always have weak red light and belong to no zone.
- **Without power** it is dark, screens and boards cannot be used, and there is no
  camera picture. The plan still shows where the evacuee is.
- The desk says which zone the next place needs, and lights up its switch.
- **Fire doors** stand open in the zone with power. Elsewhere they fall shut and open
  for the evacuee, like the doors of the stairs. That slows the smoke down.
- **The stairs:** smoke fills one staircase early on. When the way leads to the other
  floor, the warden chooses the West or the East Stairs, and the evacuee's marker and
  the plan follow that choice. It can be changed at any time.
- After the tutorial the corridors of the ground floor open, and the stairs and the
  corridors upstairs once the ground floor is done. The rooms with incidents open one
  after the other. Those nearer to the smoke come first.

## Walking

3.4 metres a second, and 5.4 when running. On a phone, the pad runs when it is
pushed to its edge. Running costs nothing.

## Clock, smoke and air

- In the tutorial there is no clock, no smoke and no loss of air. All three
  start when its door opens.
- Smoke starts in one place and spreads through the doors, on a clock of its own.
  It takes 55 s through an open door and 100 s through a closed one, and 1.4 times as
  long in the blackout. It is thickest 80 s after it arrives.
- Level 1: it breaks out in the west corridor after 100 s. It also follows the team
  into a room 12 s after they secured it.
- Level 2: it breaks out in the west or the east stairs after 30 s, at random.
- The classrooms and everything outdoors stay clear.
- The evacuee loses air only in smoke thicker than 0.25, up to 3.2 points a
  second, and gets 2 a second back in clean air. Air starts at 100.
- The game is lost when the air or the clock runs out, or when a player who
  dropped out is not back within 10 seconds.

## What counts as a wrong choice

| What happens | Smoke | Counted | Evidence |
| --- | --- | --- | --- |
| Both pick the same target, and it is wrong | Jumps ahead | Yes | Stays the same |
| They pick different targets | Nothing | No | Stays the same |
| The warden picks another card in the tutorial | Nothing | No | The card stays on the reader |

After the first two, both have to act again. The message never says who was right.

## Hints and marks

- Hints explain the method, never the answer.
- The warden can mark up to 2 devices, only of the incident being worked on. A mark
  shows the evacuee where something is, not whether it is right.

## Messages

For teams without a call, and only for them: one person in both seats has no
messages. At most 160 characters each, and the last 10 are kept. Ready-made
phrases hold only what is on the sender's own screen.
