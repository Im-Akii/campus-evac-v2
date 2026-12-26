// What the game says out loud, for the browser tests and for voices.mjs.
import { existsSync, readFileSync } from 'node:fs';

export const folder = new URL('../campus_evac_flutter/assets/voices/', import.meta.url);

/// The lines that belong into a recording, as the README has them.
export const linesOf = (voice) => readFileSync(new URL('README.md', folder), 'utf8')
  .replaceAll('\r\n', '\n')
  .split(`## ${voice}.mp3\n`)[1].split('```')[1].trim().split('\n')
  .map((line) => line.replace(/<break.*>/, '').trim());

/// The words that a page has said, or null while there are no recordings.
export async function spokenIn(page) {
  const file = new URL('cuts.json', folder);
  if (!existsSync(file)) return null;
  const cuts = JSON.parse(readFileSync(file, 'utf8'));
  const spoken = await page.js('watcher.spoken()');
  return spoken.map(({ from, deep }) => {
    const voice = deep ? 'hacker' : 'school';
    const line = cuts[voice]?.findIndex(([start]) => Math.abs(start - from) < 0.01) ?? -1;
    return linesOf(voice)[line] ?? `something at ${from}`;
  });
}
