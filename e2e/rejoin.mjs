// Drops players out of a game in real Chrome windows. They must be able to come
// back to it, and the game must end when they do not.
//
//   node rejoin.mjs                       against the local server
//   node rejoin.mjs --url https://...     against a deployed game
//   node rejoin.mjs --shots folder        keeps pictures of each step
import { parseArgs } from 'node:util';

import { sleep } from './browser.mjs';
import { check, createRoom, Evacuee, joinRoom, reach, test } from './players.mjs';

const { values: options } = parseArgs({
  options: {
    url: { type: 'string', default: 'http://localhost:8082/' },
    shots: { type: 'string' },
  },
});

const playing = (view) => view.phase === 'playing';
const paused = (view) => view.phase === 'paused';

await test(options, async (arrive) => {
  const first = await arrive('01-menu');
  const second = await arrive('02-menu-second');
  const code = await createRoom(first);
  await joinRoom(second, code);

  // The friend leaves the lobby and uses the same code again.
  await second.click('Leave');
  await reach(first, 'evacuee', (v) => !v.partnerConnected, 'the friend to leave');
  await joinRoom(second, code);
  await reach(first, 'evacuee', (v) => v.partnerConnected, 'the friend to be back');
  check('a friend can leave the lobby and join again', true);
  await sleep(4000);
  await first.click('Start the escape');
  await reach(second, 'warden', playing, 'the game');
  const evacuee = new Evacuee(first);
  await evacuee.walk([[-1.4, 10.4]]);
  await sleep(400);

  // The evacuee reloads the page, once their last step has arrived.
  await sleep(700);
  const before = await second.view('warden');
  const reloaded = first.reload();
  let view = await reach(second, 'warden', paused, 'the pause');
  check('the game waits while the page reloads', view.rejoinSecondsLeft > 5);
  await second.shot(options.shots, '03-partner-away');
  await reloaded;
  view = await reach(first, 'evacuee', playing, 'the game to go on', 12000);
  const moved = Math.hypot(view.evacueeX - before.evacueeX, view.evacueeZ - before.evacueeZ);
  check('the evacuee is back on the same spot', moved < 0.05, moved.toFixed(2));
  await sleep(3500);
  await first.shot(options.shots, '04-evacuee-back');
  await evacuee.face(-2, 9);
  await first.press('KeyE');
  view = await reach(first, 'evacuee', (v) => v.evacuee.cardId, 'the card');
  check('the evacuee can still act', !!view.evacuee.cardId);

  // The warden's connection is cut.
  await second.js('watcher.close()');
  view = await reach(first, 'evacuee', paused, 'the second pause');
  await first.shot(options.shots, '05-warden-away');
  await reach(first, 'evacuee', playing, 'the warden to come back', 12000);
  check('the warden comes back without doing anything', true);

  // Its connection goes quiet, and the browser does not say so.
  const quiet = Date.now();
  await second.js('watcher.silence()');
  view = await reach(first, 'evacuee', paused, 'a pause', 9000).catch(() => null);
  const noticed = ((Date.now() - quiet) / 1000).toFixed(1);
  check('a silent connection is noticed', !!view, `${noticed} s`);
  await reach(first, 'evacuee', playing, 'the silent warden', 12000);
  await second.click('Mark the door reader');
  view = await reach(first, 'evacuee', (v) => v.marks.length === 1, 'the mark');
  check('the warden can still act', view.marks.length === 1, view.marks.join());

  // The warden leaves for good.
  second.close();
  await reach(first, 'evacuee', paused, 'the last pause');
  view = await reach(first, 'evacuee', (v) => v.phase === 'failed', 'the end', 14000);
  await sleep(700);
  await first.shot(options.shots, '06-lost');
  check('the game ends when nobody comes back', !view.result.escaped, view.result.headline);

  // One person in both seats reloads the page.
  const alone = await arrive('07-menu-solo');
  await alone.click('On your own? Play both seats');
  await alone.until(() => alone.view('warden'), 'both seats');
  await sleep(4000);
  await alone.click('Start the escape');
  await reach(alone, 'evacuee', playing, 'the solo game');
  await sleep(500);
  await alone.reload();
  await reach(alone, 'evacuee', playing, 'the evacuee\'s seat', 12000);
  await reach(alone, 'warden', playing, 'the warden\'s seat', 12000);
  await sleep(3000);
  await alone.shot(options.shots, '08-solo-back');
  check('one person gets both seats back', true);
});
