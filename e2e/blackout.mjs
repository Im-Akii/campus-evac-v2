// Plays the second level in real Chrome windows: in the dark, up and down the
// stairs, with the warden switching the power from part to part.
//
//   node blackout.mjs                   two players in two windows
//   node blackout.mjs --solo            one person in both seats
//   node blackout.mjs --shots folder    keeps pictures of each step
//   node blackout.mjs --url https://... against a deployed game
import { parseArgs } from 'node:util';

import { sleep } from './browser.mjs';
import { route, solvers, stands } from './campus.mjs';
import { check, createRoom, Evacuee, joinRoom, reach, test } from './players.mjs';

const { values: options } = parseArgs({
  options: {
    url: { type: 'string', default: 'http://localhost:8082/' },
    solo: { type: 'boolean', default: false },
    level: { type: 'string', default: '2' },
    shots: { type: 'string' },
    scale: { type: 'string', default: '1' },
    js: { type: 'boolean', default: false },
    size: { type: 'string' },
    phone: { type: 'boolean', default: false },
  },
});

const evacueeOnly = ['emails', 'computers', 'badges', 'routes', 'drives', 'duties', 'announcements', 'chosen'];
const wardenOnly = ['trustedDomains', 'traffic', 'sightings', 'attackBegan', 'accounts', 'contacts', 'targets'];

await test(options, async (arrive) => {
  const first = await arrive('01-menu');
  let second = first;
  if (options.solo) {
    await first.click('On your own? Play both seats');
  } else {
    const code = await createRoom(first);
    second = await arrive('02-menu-second');
    await joinRoom(second, code);
  }
  const evacuee = new Evacuee(first);
  let active = 'evacuee';
  const sit = async (role) => {
    if (!options.solo || active === role) return;
    await first.press('Tab');
    active = role;
    await sleep(350);
  };
  const inside = () => first.view('evacuee');
  const desk = () => second.view('warden');

  const card = await first.until(() => first.box('flt-semantics[role=button]', `Level ${options.level}`), 'the level');
  await first.clickAt(card.x, card.y);
  await sleep(5000);
  await first.shot(options.shots, '03-lobby');
  await first.click('Start the escape');
  await reach(first, 'evacuee', (v) => v.phase === 'playing', 'the game');
  await sleep(1500);
  await first.shot(options.shots, '04-hall');

  const confirm = async (target, button) => {
    await sit('warden');
    await reach(second, 'warden', (v) => v.step === 'authorize', 'the warden\'s turn');
    if (target) await second.click(target);
    await sleep(200);
    await second.click(button);
    await sleep(200);
  };
  /// Switches on one part of the school and waits for the light.
  const power = async (zone) => {
    const id = zone[0].toLowerCase() + zone.slice(1).replace(' ', '');
    if ((await desk()).poweredZone === id) return;
    await sit('warden');
    await second.click(`Power ${zone}`);
    await reach(second, 'warden', (v) => v.poweredZone === id && !v.powerIn, zone);
    await sit('evacuee');
  };

  // The card.
  await evacuee.walk([[-1.4, 10.4]]);
  await evacuee.face(-2, 9);
  await first.press('KeyE');
  const { cardId } = (await reach(first, 'evacuee', (v) => v.evacuee.cardId, 'the card')).evacuee;
  await evacuee.walk([[-0.6, 9.6], [-3.4, 3.8], [-4.4, 3.7]]);
  await evacuee.face(-5.75, 3.7);
  await first.press('KeyE');
  await confirm(cardId, 'Authorize card');
  await sit('evacuee');

  let here = 'foyer';
  let hidden = true;
  const speeds = [];
  for (let done = 0; ; done++) {
    let view = await reach(first, 'evacuee', (v) => v.step === 'investigate' && v.roomsSecured === done, 'the next incident');
    const { mission } = view;
    if (mission === 'yard') break;
    const { spots, look, zone } = stands[mission];
    // The warden sees where the smoke is, and keeps the evacuee out of it.
    const thick = Object.entries((await desk()).smokeByRoom).filter(([, t]) => t > 0.3).map(([room]) => room);
    console.log(`     to ${mission}, round ${thick.join(', ') || 'nothing'}`);
    const way = route(here, mission, thick);
    if (here === 'foyer') way.unshift([-0.4, 3.2]);
    const half = Math.max(1, Math.floor(way.length / 2));
    await evacuee.walk(way.slice(0, half), { run: true });
    await first.shot(options.shots, `1${done}-on-the-way`);
    speeds.push((await first.measure(700)).fps);
    await evacuee.walk([...way.slice(half), ...spots], { run: true });
    await evacuee.face(...look);
    if ((await desk()).poweredZone !== zone[0].toLowerCase() + zone.slice(1).replace(' ', '')) {
      const { evacueeX } = await desk();
      if (evacueeX != null) {
        hidden = false;
        console.log(`     the warden still sees them at ${evacueeX}, near ${mission}`);
      }
      await first.shot(options.shots, `2${done}-${mission}-dark`);
      if (options.solo) await sit('warden');
      await sleep(300);
      await second.shot(options.shots, `3${done}-${mission}-dark-desk`);
      await power(zone);
    }
    await sit('evacuee');
    await sleep(700);
    await first.shot(options.shots, `4${done}-${mission}-light`);
    here = mission;
    let solution;
    if (mission === 'lab') solution = await lab();
    else if (mission === 'cafeteria') solution = await cafeteria();
    else {
      await first.press('KeyE');
      view = await reach(first, 'evacuee', (v) => Object.keys(v.evacuee).some((k) => evacueeOnly.includes(k)), 'the screen');
      await sleep(400);
      await first.shot(options.shots, `5${done}-${mission}-screen`);
      solution = solvers[mission](view.evacuee, (await desk()).warden);
      await first.click(solution.button, solution.place);
    }
    if (options.solo) await sit('warden');
    await sleep(250);
    await second.shot(options.shots, `6${done}-${mission}-desk`);
    await confirm(solution.answer, solution.confirm);
    view = await reach(first, 'evacuee', (v) => v.roomsSecured === done + 1, `${mission} to be secured`);
    const wrong = [first, second].flatMap((page) => page.problems);
    check(`${mission} is secured`, !wrong.length, wrong.join() || `${Math.round(view.air)}% air, ${Math.round(view.secondsLeft)} s left`);
    await sit('evacuee');
    await first.press('Escape');
    // Back to the door.
    await evacuee.walk([...spots].reverse().slice(1), { run: true });
  }
  check('the warden loses sight of the evacuee in the dark', hidden);
  check('it runs smoothly in the dark', Math.min(...speeds) >= 30, speeds.join(', '));

  // Out through the front doors.
  const smoky = Object.entries((await desk()).smokeByRoom).filter(([, t]) => t > 0.3).map(([room]) => room);
  await evacuee.walk([...route(here, 'foyer', smoky), [1.8, 6], [1.8, 12.2]], { run: true });
  await evacuee.face(2, 13.8);
  await first.press('KeyE');
  await confirm(null, 'Approve release');
  await sit('evacuee');
  await reach(first, 'evacuee', (v) => v.step === 'evacuate', 'the front doors');
  await evacuee.walk([[0, 12.6], [0, 17], [0, 24]], { run: true, until: async () => (await inside()).phase !== 'playing' });
  const { result } = await reach(first, 'evacuee', (v) => v.phase === 'escaped', 'the escape');
  await sleep(700);
  await first.shot(options.shots, '90-result');
  check('both escape', result.escaped && result.roomsSecured === 5,
    `${result.score}, grade ${result.grade}, ${result.secondsUsed} s, ${result.air}% air`);
  if (!options.solo) {
    const inEvacuee = await first.js('watcher.received()');
    const inWarden = await second.js('watcher.received()');
    check('the evacuee never received the warden\'s records', !wardenOnly.some((key) => inEvacuee.includes(key)));
    check('the warden never received the evacuee\'s evidence', !evacueeOnly.some((key) => inWarden.includes(key)));
  }

  async function lab() {
    const { traffic } = (await desk()).warden;
    const busy = traffic.filter((row) => row.megabytes >= 50).map(({ id }) => id).sort();
    const at = {
      'PC-01': [[[-3.4, -1.6], [-4.7, -2.1]], [-5, -3.5]],
      'PC-02': [[[1.2, -1.6], [2.7, -2.1]], [3, -3.5]],
      'PC-03': [[[-1, -5.8], [-4.7, -6.6]], [-5, -8.2]],
      'PC-04': [[[-1, -5.8], [2.7, -6.6]], [3, -8.2]],
    };
    for (const id of busy) {
      const [spots, table] = at[id];
      await evacuee.walk(spots);
      await evacuee.face(...table);
      await first.press('KeyE');
      const view = await reach(first, 'evacuee', (v) => v.evacuee.computers?.some((c) => c.id === id), id);
      await sleep(300);
      const { activity } = view.evacuee.computers.find((c) => c.id === id);
      const guilty = /Nothing is running|No programs are open/.test(activity);
      if (guilty) await first.click(`Isolate ${id}`);
      else await first.press('KeyE');
      await sleep(200);
      if (guilty) {
        stands.lab.spots = [[0, -1.6], [-1, -2], spots[0]];
        return { answer: id, confirm: 'Authorize isolation' };
      }
      await evacuee.walk([spots[0], [-1, -2]]);
    }
    throw new Error('No computer was guilty');
  }

  async function cafeteria() {
    await first.press('KeyE');
    const { routes } = (await reach(first, 'evacuee', (v) => v.evacuee.routes, 'the directory')).evacuee;
    await first.press('KeyE');
    const seen = Map.groupBy((await desk()).warden.sightings, (s) => s.badge);
    const [answer] = [...seen].find(([, [a, b]]) => {
      if (a.place === b.place) return false;
      const { seconds } = routes.find((r) => [r.from, r.to].includes(a.place) && [r.from, r.to].includes(b.place));
      return b.second - a.second < seconds;
    });
    await evacuee.walk([[9.4, -8.6], [8.1, -7]]);
    await evacuee.face(6.6, -6.9);
    await first.press('KeyE');
    const { badges } = (await reach(first, 'evacuee', (v) => v.evacuee.badges, 'the badges')).evacuee;
    await sleep(300);
    await first.click('Revoke', badges.findIndex((b) => b.id === answer));
    stands.cafeteria.spots = [[15, -1.6], [14.4, -5], [9.2, -5.2]];
    return { answer, confirm: 'Approve revocation' };
  }
});
