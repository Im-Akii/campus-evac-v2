# The voices

Two recordings belong here: `school.mp3` for the school speakers and `hacker.mp3` for
the hacker. Each holds all lines of that voice in a row, in this order. Without them
the game is silent in these places, and nothing else changes.

## How to record them

1. Sign in to ElevenLabs and open text to speech. Choose the model Multilingual v2: it
   understands the pauses below.
2. Paste the text for the school, with a calm, official voice. Download the MP3 as
   `school.mp3`.
3. Do the same for the hacker, with a cold, quiet voice. Download it as `hacker.mp3`.
4. Put both files into this folder. Then run `node e2e/voices.mjs` in `campus_evac`. It
   finds where each line begins and writes `cuts.json`.

Use a voice from their library, never the voice of a real person you know. On the free
plan the recordings are for non-commercial use, and ElevenLabs has to be named.

## school.mp3

```
Attention. The campus is in lockdown. All doors are locked. <break time="2s" />
Power failure. The campus is in lockdown. Emergency lights are on. <break time="2s" />
Warning. Smoke in the building. Stay low and keep moving. <break time="2s" />
The front doors are open. Leave the building. <break time="2s" />
One minute left. Get out now. <break time="2s" />
Dangerous smoke. Move to clean air. <break time="2s" />
Everyone is out. The lockdown is over. <break time="2s" />
Library. <break time="2s" />
Computer Lab. <break time="2s" />
Cafeteria. <break time="2s" />
Courtyard. <break time="2s" />
Staff Room. <break time="2s" />
Broadcast Room. <break time="2s" />
Server Room. <break time="2s" />
Gym. <break time="2s" />
Sports Field.
```

## hacker.mp3

```
You opened one door. I own all the others. <break time="2s" />
Going somewhere? <break time="2s" />
You believed me. How sweet. <break time="2s" />
No. No! That account was mine!
```
