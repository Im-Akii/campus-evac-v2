# Game rules

What happens in the game, with the exact numbers. Checked against the code on
27 December 2026. If this file and the code disagree, the code
is right: fix this file in the same commit.

The [README](../README.md) has the controls, the levels at a glance and the score.
This file has what is behind them.

## The idea

Two players, one locked school. The **evacuee** is inside, in first person. The
**warden** sits at the security desk. Each sees half of every clue. The evacuee
acts on a target, and the warden authorizes the same one. No trivia: one player
could look up the answer alone.

Every game starts at the front doors, which are locked. The tutorial opens the
corridors, each incident brings the team closer, and the front doors are the way
out. On level 3 they are only half of it: the way out is the main gate, behind the
sports field.

## The attack

The whole game is one attack. Somebody clicked a link in an email, the hacker got in,
and every place is one more step: files stolen, a password used, files locked, rights
handed out, calls faked, a fake Wi-Fi. Each place has an alert in one line, the same for
both players (`campus_evac_shared/lib/src/alerts.dart`). After solving it, both read what
they stopped and what to do about it in real life. The results list all of them.

## The incidents

Every new game draws new names, numbers and answers. A wrong choice keeps the
puzzle that is on screen.

| Place | Evacuee sees | Warden sees | The answer | Tip afterwards |
| --- | --- | --- | --- | --- |
| Main Hall, tutorial | The number on the card they picked up | 3 trusted cards and who they are for | The card that was scanned | Check who is asking before you grant access |
| Library, phishing | Urgent emails, and the website that each button really leads to | The websites the school really uses, one of which is in no email | The email whose website is not on the list | Check where a link really goes before you click |
| Computer Lab, data theft | What is open on each computer, one at a time and up close | How much each of the 4 computers sends, and to which address | The computer that sends a lot with nothing open to explain it | Ask why a computer sends so much |
| Cafeteria, stolen password | A board with who is in which room, and the accounts that can be reset | In which room each account is signed in | The account that is not where its owner is | Turn on a second step to sign in |
| Server Room, ransomware | Backup drives, when each was saved and whether it is complete | When the ransomware started | The newest complete backup from before that | Keep more than one backup, and never pay |
| Staff Room, extra rights | Who has which job, and what that job needs | The rights of each account | The account with a right its job does not need | Give every account only the rights it needs |
| Broadcast Room, scam calls | Callers with a name, a number and an urgent wish | The staff list with the real numbers, and who is on duty | The one with the right number who is on duty | Hang up and call back on a number you know |
| Gym, fake Wi-Fi | Four networks with the same name, each with its code | Which code belongs to which place in the school | The one whose code belongs somewhere else | Never type a password into a Wi-Fi you do not know |
| Main Gate | Four suspects, some of them cleared | The same four, others of them cleared | The one that neither player's logs clear | None |
| Main Hall, front doors | The front door release | The final approval | There is only one | None |
| Gate to the sports field | Four digits on the gate | Nothing. They type in what they are told | Those four digits | None |

The tutorial, the front doors and the gate to the field are not incidents. They cost
nothing and score nothing.

How the evidence stays split:

- **Library:** real and fake websites come from the same word list, and every email is
  urgent, so neither looks more suspicious.
- **Computer Lab:** a second computer sends just as much for a good reason, also to an
  address outside. A third shows the same empty screen but is quiet.
- **Cafeteria:** everybody is in another room, and so is every sign-in. The hacker sits
  where the one person is who is not signed in. The rooms on the board are not on the
  map, so nobody wonders why a room looks empty.
- **Server Room:** any of the three complete drives can be the last one before the
  attack. The letters are in another order than the times.
- **Staff Room:** the wrong account may use as many things as its job needs, but one
  of them is a different one. Another account has too little, which is harmless.
- **Broadcast Room:** one caller has the right number of somebody who is off duty,
  because a number can be faked. What the callers want would be fine from the real
  person, so it proves nothing.

- **Gym:** the wrong code is on the warden's list too, for another place. The list has
  four codes of the gym, and one of them is heard nowhere.
- **Main Gate:** see *The hacker*.

All websites end in `.test`, and all addresses come from the ranges kept free for
examples, so they belong to nobody. No real
people, companies, malware or attacks. The puzzles teach how to spot and stop an
attack, never how to make one.

## The levels

| | Level 1: Lockdown | Level 2: Blackout | Level 3: Fight Back |
| --- | --- | --- | --- |
| Name in the code | `lockdown` | `blackout` | `fightBack` |
| Open | Ground floor and courtyard | Both floors and the courtyard | Ground floor and all the grounds |
| Incidents | Library, lab, cafeteria, always in this order | 2 of the 3 on the ground floor, then 2 of the 3 upstairs. Other rooms every game | 2 of the 3 on the ground floor, the gym, the main gate |
| Stairs | None | Up once and down once | None |
| Power | On | One zone at a time | On |
| Clock | 420 s | 540 s | 600 s |
| Smoke clock | 0.75 as fast as the real one | As fast as the real one | As fast as the real one |
| Smoke added by a wrong choice | 20 s | 30 s | 35 s. Outdoors and in the gym it costs 30 s of the clock instead |
| Extra decoys | 0 | 1 | 2 |
| Hints by themselves | After 25 s without progress, and after a failed try | No | No |
| Hints to ask for | No limit | No limit | 3 in the game |
| The next place is marked in the view | Yes | Yes. Before the stairs, the warden has to choose which ones | Yes |
| Assembly point | In the courtyard | In the courtyard | Behind the main gate |

A decoy is one more email, account, drive or caller to choose from. In the lab it is a
third busy computer.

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

## The hacker

Only on level 3. The one new thing is not to trust your own screens. The team only ever
moves forward: main hall, two rooms, front doors, gym, field, main gate.

- **A fake message**, once in every game. In one of the three puzzles, at random, a
  message appears on the warden's desk 2 seconds after the evacuee has chosen. It says
  that the partner changed their choice, and names another target. Which one is drawn
  from all the others, right or wrong, so it gives nothing away.
- Whoever approves what the message says has approved something else than the evacuee
  chose. That costs no smoke and no points: the notice says that the message was a fake,
  and both act again.
- **The gate to the sports field** stands open when the gym is done, and locks again when
  the evacuee is within 8 metres of it. The evacuee reads four digits on its panel, and
  the warden types them in. A wrong code costs nothing. The server never sends the code
  to the warden.
- **The finale:** the hacker used a stolen account. Both players see the same four
  suspects. Each of the three puzzles clears one of them, on one player's screen only:
  two on one screen and one on the other, at random. The evacuee locks an account at the
  main gate, and the warden approves the same one.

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
- Level 3: it breaks out in the west corridor after 80 s.
- The classrooms, the gym and everything outdoors stay clear.
- The evacuee loses air only in smoke thicker than 0.25, up to 3.2 points a
  second, and gets 2 a second back in clean air. Air starts at 100.
- The game is lost when the air or the clock runs out, or when a player who
  dropped out is not back within 10 seconds.

## What counts as a wrong choice

| What happens | Smoke | Counted | Evidence |
| --- | --- | --- | --- |
| Both pick the same target, and it is wrong | Jumps ahead | Yes | Stays the same |
| The same, in the gym or at the main gate | Nothing, but 30 s of the clock are gone | Yes | Stays the same |
| They pick different targets | Nothing | No | Stays the same |
| The warden follows the fake message | Nothing | No | Stays the same |
| The warden types a wrong code at the gate | Nothing | No | The gate stays shut |
| The warden picks another card in the tutorial | Nothing | No | The card stays on the reader |

After all but the last two, both have to act again. The message never says who was right.

## Hints and marks

- Hints explain the method, never the answer.
- The warden can mark up to 2 devices, only of the incident being worked on. A mark
  shows the evacuee where something is, not whether it is right.

## Voices

Two voices speak in the game, once there are recordings of them. The lines, and how to
record them, are in
[the folder of the recordings](../campus_evac_flutter/assets/voices/README.md). Without
recordings nobody speaks and nothing else changes.

- **The school speakers** are heard by the evacuee only. They speak when the game starts,
  when the smoke comes, when the front doors open, when the air falls below 40, one
  minute before the end, and after the escape.
- They also say the name of a room when the evacuee walks in for the first time. The
  halls, corridors and stairs have no name to hear.
- **The hacker** is heard by both, on level 3 only: after the tutorial, when the gate
  locks again, after the warden fell for the fake message, and at the end. Nothing is
  said while the fake message is on the desk, because that would give it away.
- The words are on the screen while they are spoken, also with the sound off. Only one
  line is spoken at a time, and the name of a room gives way to anything else.

## Messages

For teams without a call, and only for them: one person in both seats has no
messages. At most 160 characters each, and the last 10 are kept. Ready-made
phrases hold only what is on the sender's own screen.
