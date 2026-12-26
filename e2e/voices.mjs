// Finds the lines in the recordings of the school speakers and the hacker, and
// writes down where each one begins. Run it after putting new recordings into
// campus_evac_flutter/assets/voices.
//
//   node voices.mjs
import { existsSync, readFileSync, writeFileSync } from 'node:fs';

import { launch } from './browser.mjs';
import { folder, linesOf } from './spoken.mjs';

/// How loud a recording is every 10 milliseconds. The browser reads any format.
const loudness = (sound) => `(async () => {
  const bytes = Uint8Array.from(atob('${sound}'), (c) => c.charCodeAt(0));
  const audio = await new OfflineAudioContext(1, 1, 44100).decodeAudioData(bytes.buffer);
  const samples = audio.getChannelData(0);
  const step = Math.round(audio.sampleRate / 100);
  const levels = [];
  for (let at = 0; at < samples.length; at += step) {
    let peak = 0;
    for (let i = at; i < Math.min(at + step, samples.length); i++) peak = Math.max(peak, Math.abs(samples[i]));
    levels.push(peak);
  }
  return levels;
})()`;

/// Splits at the longest pauses, because a voice also pauses inside a line.
function cut(levels, count) {
  const quiet = Math.max(...levels) * 0.03;
  const first = levels.findIndex((level) => level > quiet);
  const last = levels.findLastIndex((level) => level > quiet);
  const pauses = [];
  for (let at = first; at <= last; at++) {
    if (levels[at] > quiet) continue;
    const from = at;
    while (levels[at] <= quiet) at++;
    pauses.push({ from, to: at });
  }
  pauses.sort((a, b) => b.to - b.from - (a.to - a.from));
  const between = pauses.slice(0, count - 1);
  const rest = pauses[count - 1];
  const shortest = between.at(-1);
  const sure = between.length === count - 1 &&
    (!rest || shortest.to - shortest.from > 1.25 * (rest.to - rest.from));
  between.sort((a, b) => a.from - b.from);
  const starts = [first, ...between.map((pause) => pause.to)];
  const ends = [...between.map((pause) => pause.from), last];
  // A little air on both sides, so that no letter is cut off.
  const times = starts.map((start, i) => {
    const from = Math.max(0, start - 6);
    return [from / 100, (Math.min(levels.length, ends[i] + 16) - from) / 100];
  });
  return { sure, times };
}

const chrome = await launch();
const page = await chrome.open('about:blank', { app: false });
const cuts = {};
let failed = false;
for (const voice of ['school', 'hacker']) {
  const file = new URL(`${voice}.mp3`, folder);
  if (!existsSync(file)) {
    console.log(`${voice}.mp3 is not there yet`);
    continue;
  }
  const lines = linesOf(voice);
  const { sure, times } = cut(await page.js(loudness(readFileSync(file).toString('base64'))), lines.length);
  console.log(`\n${voice}.mp3`);
  lines.forEach((line, i) => console.log(`  ${times[i][0].toFixed(2).padStart(6)}  ${times[i][1].toFixed(2)} s  ${line}`));
  if (!sure) {
    failed = true;
    console.log('  The pauses between the lines are not clearly longer than those inside. Record it again.');
  } else {
    cuts[voice] = times;
  }
}
await chrome.close();
if (Object.keys(cuts).length) {
  writeFileSync(new URL('cuts.json', folder), `${JSON.stringify(cuts)}\n`);
  console.log('\nWrote cuts.json');
}
process.exit(failed ? 1 : 0);
