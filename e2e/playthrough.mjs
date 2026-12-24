// Plays a whole game in real Chrome windows, the way people would: it walks
// with the keyboard and clicks the buttons it finds on screen. Then it checks
// what the players saw.
//
//   node playthrough.mjs                       two players in two windows
//   node playthrough.mjs --solo                one person in both seats
//   node playthrough.mjs --mistakes            with a few wrong choices
//   node playthrough.mjs --lose                stays in the smoke until the end
//   node playthrough.mjs --url https://...     against a deployed game
//   node playthrough.mjs --shots folder        keeps pictures of each step
//   node playthrough.mjs --level specialist    recruit, standard, specialist
//   node playthrough.mjs --js                  the version for older browsers
//   node playthrough.mjs --size 1280x600       in a window of this size
//   node playthrough.mjs --solo --phone        on a phone, with one finger
import { parseArgs } from 'node:util';

import { sleep } from './browser.mjs';
import { check, createRoom, Evacuee, joinRoom, reach, test } from './players.mjs';

const { values: options } = parseArgs({
  options: {
    url: { type: 'string', default: 'http://localhost:8082/' },
    solo: { type: 'boolean', default: false },
    mistakes: { type: 'boolean', default: false },
    lose: { type: 'boolean', default: false },
    shots: { type: 'string' },
    level: { type: 'string', default: 'recruit' },
    scale: { type: 'string', default: '1' },
    js: { type: 'boolean', default: false },
    size: { type: 'string' },
    phone: { type: 'boolean', default: false },
  },
});

/// What only one of the two players may ever receive.
const evacueeOnly = ['emails', 'computers', 'badges', 'routes', 'cardId', 'chosen'];
const wardenOnly = ['cards', 'trustedDomains', 'traffic', 'sightings', 'targets'];

await test(options, play);

async function play(arrive) {
  // Two people meet in a room, or one person takes both seats.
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
  const warden = second;
  let active = 'evacuee';
  // One person in two seats has to move between them.
  const sit = async (role) => {
    if (!options.solo || active === role) return;
    await first.press('Tab');
    active = role;
    await sleep(350);
  };

  const levels = { standard: 'Operator', specialist: 'Specialist' };
  if (options.level !== 'recruit') {
    const card = await first.until(
      () => first.box('flt-semantics[role=button]', levels[options.level]),
      'the level',
    );
    await first.clickAt(card.x, card.y);
  }
  // The campus is built while the players are in the lobby.
  await sleep(4500);
  await first.shot(options.shots, '03-lobby');
  await first.click('Start the escape');

  const inside = () => first.view('evacuee');
  const desk = () => second.view('warden');
  /// The evacuee has acted. The warden now picks [target] and confirms it.
  const confirm = async (target, button, shot) => {
    await sit('warden');
    await reach(second, 'warden', (v) => v.step === 'authorize', 'the warden\'s turn');
    if (target) await warden.click(target);
    await sleep(250);
    await warden.shot(options.shots, shot);
    await warden.click(button);
  };

  // Foyer.
  let view = await reach(first, 'evacuee', (v) => v.phase === 'playing', 'the game');
  await sleep(1500);
  await evacuee.page.shot(options.shots, '04-foyer');
  check('the clock waits for the tutorial', !view.clockRunning && view.secondsLeft >= 300);
  const foyer = await first.measure();
  check('the foyer runs smoothly', foyer.fps >= 30, JSON.stringify(foyer));
  if (options.solo) {
    await sit('warden');
    await sleep(900);
    await warden.shot(options.shots, '05-foyer-desk');
    await sit('evacuee');
  } else {
    await warden.shot(options.shots, '05-foyer-desk');
  }
  await evacuee.walk([[-1.4, 10.4]]);
  await evacuee.face(-2, 9);
  await first.press('KeyE');
  view = await reach(first, 'evacuee', (v) => v.evacuee.cardId, 'the card');
  await evacuee.walk([[1.3, 7.4]]);
  await evacuee.face(1.5, 6.25);
  await evacuee.page.shot(options.shots, '06-door-reader');
  await first.press('KeyE');
  await confirm(view.evacuee.cardId, 'Authorize card', '07-card-desk');
  view = await reach(first, 'evacuee', (v) => v.openDoors.length === 1, 'the first door');
  check('the card opens the first door and starts the clock', view.clockRunning);
  await sit('evacuee');
  await sleep(900);
  await evacuee.page.shot(options.shots, '08-door-open');

  // Marking a device makes a sound at the desk, unless it is muted.
  await sit('warden');
  const tones = () => second.js('watcher.tones()');
  const markOnce = async () => {
    const before = await tones();
    await warden.click('Mark the mail terminal');
    await reach(second, 'warden', (v) => v.marks.length === 1, 'the mark');
    await warden.click('Marked the mail terminal');
    await reach(second, 'warden', (v) => !v.marks.length, 'no mark');
    await sleep(300);
    return (await tones()) - before;
  };
  await sleep(1500);
  const heard = await markOnce();
  await second.press('KeyM');
  const muted = await markOnce();
  await second.press('KeyM');
  check('there is sound, and M turns it off', heard > 0 && !muted, `${heard} tones, ${muted} muted`);
  await sit('evacuee');
  if (options.lose) return lose({ first, second, evacuee });

  // Library: the message whose domain the warden does not know.
  await evacuee.walk([[0, 7.5], [0, 2], [2.1, -2.6], [2.1, -4.1]]);
  await evacuee.face(2.2, -5.35);
  await evacuee.page.shot(options.shots, '09-library');
  await first.press('KeyE');
  view = await reach(first, 'evacuee', (v) => v.evacuee.emails, 'the messages');
  await sleep(500);
  await evacuee.page.shot(options.shots, '10-messages');
  const trusted = (await desk()).warden.trustedDomains;
  const messages = view.evacuee.emails;
  const fake = messages.filter((m) => !trusted.includes(m.senderAddress.split('@')[1]));
  check('exactly one message has an unknown domain', fake.length === 1);
  if (options.mistakes) {
    const real = messages.find((m) => m !== fake[0]);
    await first.click('Report', messages.indexOf(real));
    await confirm(fake[0].id, 'Approve quarantine', '11-disagree');
    view = await reach(first, 'evacuee', (v) => v.notice?.good === false, 'the answer');
    check('disagreeing costs nothing', view.wrongChoices === 0, view.notice.title);
    await sit('evacuee');
    // The state arrives a moment before the screen shows it.
    await first.until(() => first.place('Report', messages.length - 1), 'every message to be open again');
    await first.click('Report', messages.indexOf(real));
    await confirm(real.id, 'Approve quarantine', '12-wrong');
    view = await reach(first, 'evacuee', (v) => v.wrongChoices === 1, 'the mistake');
    check('a wrong choice keeps the same messages',
      JSON.stringify(view.evacuee.emails) === JSON.stringify(messages), view.notice.text);
    await sit('evacuee');
    await sleep(500);
    await evacuee.page.shot(options.shots, '13-wrong-inside');
  }
  await first.click('Report', messages.indexOf(fake[0]));
  await sleep(400);
  await evacuee.page.shot(options.shots, '14-reported');
  await confirm(fake[0].id, 'Approve quarantine', '15-library-desk');
  view = await reach(first, 'evacuee', (v) => v.roomsSecured === 1, 'the library');
  check('the library is secured', view.openDoors.length === 2, view.notice.text);
  await sit('evacuee');
  await sleep(700);
  await evacuee.page.shot(options.shots, '16-library-secured');

  // Computer lab: busy, with nothing on screen to explain it.
  await evacuee.walk([[2.1, -2.6], [2.5, 0], [5.6, 0], [8.8, 0]]);
  await sit('warden');
  await reach(second, 'warden', (v) => v.warden?.traffic, 'the traffic');
  const { traffic } = (await desk()).warden;
  const busy = traffic.filter((row) => row.megabytes >= 50);
  check('more than one computer is busy', busy.length >= 2);
  await sleep(1000);
  for (const [i, row] of busy.slice(0, 2).entries()) {
    // The buttons that already say Marked no longer count.
    const { marks } = await desk();
    const open = traffic.filter(({ id }) => !marks.includes(id));
    await warden.click('Mark', open.indexOf(row));
    view = await reach(second, 'warden', (v) => v.marks.length === i + 1, 'the mark');
    await sleep(120);
  }
  check('the warden marks two computers',
    view.marks.join() === busy.slice(0, 2).map(({ id }) => id).join());
  await sleep(300);
  await warden.shot(options.shots, '17-lab-desk');
  await sit('evacuee');
  await sleep(500);
  await evacuee.page.shot(options.shots, '18-lab-marked');
  const lab = await first.measure();
  check('the lab runs smoothly', lab.fps >= 30, JSON.stringify(lab));
  const spots = {
    'PC-01': [[10, -1.2], [10.2, -2.6]],
    'PC-02': [[10, 1.2], [10.2, 2.6]],
    'PC-03': [[13.6, 0], [15, -1.2], [15.2, -2.6]],
    'PC-04': [[13.6, 0], [15, 1.2], [15.2, 2.6]],
  };
  const tables = { 'PC-01': [11.7, -3], 'PC-02': [11.7, 3], 'PC-03': [16.7, -3], 'PC-04': [16.7, 3] };
  let compromised;
  for (const { id } of busy.sort((a, b) => a.id.localeCompare(b.id))) {
    await evacuee.walk(spots[id]);
    await evacuee.face(...tables[id]);
    await first.press('KeyE');
    view = await reach(first, 'evacuee', (v) => v.evacuee.computers?.some((c) => c.id === id), id);
    const { activity } = view.evacuee.computers.find((c) => c.id === id);
    await sleep(350);
    await evacuee.page.shot(options.shots, `19-${id.toLowerCase()}`);
    if (!/Nothing is running|No programs are open/.test(activity)) {
      await first.press('KeyE');
      await sleep(200);
      const [last] = spots[id].slice(-2);
      await evacuee.walk([last, [last[0], 0]]);
      continue;
    }
    compromised = id;
    await first.click(`Isolate ${id}`);
    break;
  }
  check('one busy computer has nothing to explain it', !!compromised, compromised);
  await confirm(compromised, 'Authorize isolation', '20-isolate-desk');
  view = await reach(first, 'evacuee', (v) => v.roomsSecured === 2, 'the lab');
  check('the computer is cut off', view.isolatedComputer === compromised, view.notice.text);
  await sleep(900);
  await second.shot(options.shots, '21-lab-secured-desk');
  await sit('evacuee');
  await sleep(500);
  await evacuee.page.shot(options.shots, '22-isolated');

  // Cafeteria: the badge that was quicker than the route allows.
  const from = spots[compromised].at(-2);
  await evacuee.walk([from, [13.3, 0], [13, -4.6], [13, -7.6], [13, -13], [12.2, -16.1]]);
  await evacuee.face(12, -17.8);
  await evacuee.page.shot(options.shots, '23-cafeteria');
  await first.press('KeyE');
  view = await reach(first, 'evacuee', (v) => v.evacuee.routes, 'the directory');
  const { routes } = view.evacuee;
  await sleep(400);
  await evacuee.page.shot(options.shots, '24-directory');
  await first.press('KeyE');
  await sit('warden');
  await sleep(700);
  await warden.shot(options.shots, '25-cafeteria-desk');
  const { sightings } = (await desk()).warden;
  await sit('evacuee');
  const badge = copiedBadge(sightings, routes);
  await evacuee.walk([[11.4, -15], [9.1, -14.9]]);
  await evacuee.face(7.6, -14.9);
  await first.press('KeyE');
  view = await reach(first, 'evacuee', (v) => v.evacuee.badges, 'the badges');
  await sleep(400);
  await evacuee.page.shot(options.shots, '26-badges');
  await first.click('Revoke', view.evacuee.badges.findIndex((b) => b.id === badge));
  await confirm(badge, 'Approve revocation', '27-badge-desk');
  view = await reach(first, 'evacuee', (v) => v.roomsSecured === 3, 'the cafeteria');
  check('the copied badge is revoked', view.openDoors.length === 4, view.notice.text);
  await sit('evacuee');
  await sleep(600);

  // Assembly yard.
  await evacuee.walk([[9.3, -12.4], [5.8, -12], [2, -11.6], [1.7, -11]]);
  await evacuee.face(0.5, -10.4);
  await evacuee.page.shot(options.shots, '28-gate');
  const yard = await first.measure();
  check('the yard runs smoothly', yard.fps >= 30, JSON.stringify(yard));
  await first.press('KeyE');
  await confirm(null, 'Approve release', '29-gate-desk');
  view = await reach(first, 'evacuee', (v) => v.step === 'evacuate', 'the gate');
  check('the gate opens', view.openDoors.includes('yardGate'));
  await sit('evacuee');
  await sleep(900);
  await evacuee.page.shot(options.shots, '30-gate-open');
  await evacuee.walk([[1.6, -12], [-4, -12]], { until: async () => (await inside()).phase !== 'playing' });
  view = await reach(first, 'evacuee', (v) => v.phase === 'escaped', 'the escape');
  const { result } = view;
  await sleep(700);
  await first.shot(options.shots, '31-result');
  check('both escape with a score', result.escaped && result.score > 600,
    `${result.score}, grade ${result.grade}, ${result.secondsUsed} s, ${result.wrongChoices} wrong`);
  check('the parts add up to the score',
    result.scoreParts.reduce((sum, part) => sum + part.points, 0) === result.score);
  if (!options.solo) {
    const theirs = await reach(second, 'warden', (v) => v.phase === 'escaped', 'the same end');
    check('both see the same result', JSON.stringify(theirs.result) === JSON.stringify(result));
    const inEvacuee = await first.js('watcher.received()');
    const inWarden = await second.js('watcher.received()');
    check('the evacuee never received the warden\'s records',
      !wardenOnly.some((key) => inEvacuee.includes(key)));
    check('the warden never received the evacuee\'s evidence',
      !evacueeOnly.some((key) => inWarden.includes(key)));
  }
  await first.click('Play again');
  await reach(first, 'evacuee', (v) => v.phase === 'lobby', 'the lobby');
  check('the team can play again', true);
}

/// Goes back into the smoke and stays there until the air runs out.
async function lose({ first, second, evacuee }) {
  await evacuee.walk([[0, 7.5], [0, 2]]);
  await evacuee.face(0, 12);
  await reach(first, 'evacuee', (v) => v.smokeByRoom.foyer > 0.4, 'the smoke', 120000);
  await first.shot(options.shots, '40-smoke-behind');
  await evacuee.walk([[0, 7.5], [0, 10.5]]);
  await evacuee.face(0, 6);
  for (const air of [90, 60, 35, 15]) {
    await reach(first, 'evacuee', (v) => v.air <= air, `${air}% air`, 60000);
    await first.shot(options.shots, `41-air-${air}`);
    if (air === 35) await second.shot(options.shots, '42-smoke-desk');
  }
  const { result } = await reach(first, 'evacuee', (v) => v.phase === 'failed', 'the end', 40000);
  await sleep(700);
  await first.shot(options.shots, '43-lost');
  check('the team loses when the air runs out', !result.escaped && result.score < 450,
    `${result.headline}, ${result.score}, grade ${result.grade}, ${result.secondsUsed} s`);
  if (second === first) return;
  const theirs = await reach(second, 'warden', (v) => v.phase === 'failed', 'the same end');
  check('both see the same result', JSON.stringify(theirs.result) === JSON.stringify(result));
}

/// The badge that was seen in two places sooner than the route between them
/// can be walked.
function copiedBadge(sightings, routes) {
  const found = [...new Set(sightings.map((s) => s.badge))].filter((id) => {
    const [a, b] = sightings.filter((s) => s.badge === id);
    const route = routes.find(
      (r) => [r.from, r.to].includes(a.place) && [r.from, r.to].includes(b.place) && a.place !== b.place,
    );
    return route && Math.abs(b.second - a.second) < route.seconds;
  });
  check('exactly one badge was too quick', found.length === 1, found.join(', '));
  return found[0];
}
