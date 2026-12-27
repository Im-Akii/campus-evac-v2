// Plays the last level in real Chrome windows: out of the school, across the
// grounds and through the main gate, while the hacker interferes.
//
//   node hacker.mjs                   two players in two windows
//   node hacker.mjs --solo            one person in both seats
//   node hacker.mjs --shots folder    keeps pictures of each step
//   node hacker.mjs --url https://... against a deployed game
import { parseArgs } from 'node:util';

import { sleep } from './browser.mjs';
import { route, stands } from './campus.mjs';
import { solve } from './incidents.mjs';
import { check, createRoom, Evacuee, joinRoom, pickLevel, reach, test } from './players.mjs';
import { spokenIn } from './spoken.mjs';

const { values: options } = parseArgs({
  options: {
    url: { type: 'string', default: 'http://localhost:8082/' },
    solo: { type: 'boolean', default: false },
    shots: { type: 'string' },
    scale: { type: 'string', default: '1' },
    js: { type: 'boolean', default: false },
    size: { type: 'string' },
    phone: { type: 'boolean', default: false },
  },
});

const evacueeOnly = ['emails', 'computers', 'people', 'logins', 'networks', 'gateCode', 'chosen'];
const wardenOnly = ['realSites', 'traffic', 'signIns', 'accessPoints', 'fakeMessage', 'targets'];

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
  const shot = (page, name) => page.shot(options.shots, name);

  await pickLevel(first, 3);
  await sleep(5000);
  await shot(first, '03-lobby');
  await first.click('Start the escape');
  await reach(first, 'evacuee', (v) => v.phase === 'playing', 'the game');
  await sleep(1500);
  await shot(first, '04-hall');

  let lie;
  const turnOfWarden = async (name) => {
    await sit('warden');
    await reach(second, 'warden', (v) => v.step === 'authorize', 'the warden\'s turn');
    // The fake message comes a moment after the choice, once in the game.
    if (!lie && name !== 'hall') {
      const until = Date.now() + 3200;
      while (!lie && Date.now() < until) {
        await sleep(200);
        lie = (await desk()).warden.fakeMessage;
      }
      if (lie) {
        await sleep(400);
        await shot(second, `${name}-fake-message`);
        return true;
      }
    }
    await sleep(250);
    await shot(second, `${name}-desk`);
    return false;
  };
  const confirm = async (target, button) => {
    if (target) await second.click(target);
    await sleep(200);
    await second.click(button);
    await sleep(200);
  };
  const next = (mission) => reach(first, 'evacuee', (v) => v.step === 'investigate' && v.mission === mission, mission);

  // The card.
  await evacuee.walk([[-1.4, 10.4]]);
  await evacuee.face(-2, 9);
  await evacuee.use();
  const { cardId } = (await reach(first, 'evacuee', (v) => v.evacuee.cardId, 'the card')).evacuee;
  await evacuee.walk([[-0.6, 9.6], [-3.4, 3.8], [-4.4, 3.7]]);
  await evacuee.face(-5.75, 3.7);
  await evacuee.use();
  await turnOfWarden('hall');
  await confirm(cardId, 'Authorize card');
  await sit('evacuee');

  // Two rooms on the ground floor.
  let here = 'foyer';
  let fooled;
  for (let done = 0; done < 2; done++) {
    const { mission } = await reach(first, 'evacuee', (v) => v.step === 'investigate' && v.roomsSecured === done, 'the next incident');
    const { spots, look } = stands[mission];
    const way = route(here, mission);
    if (here === 'foyer') way.unshift([-0.4, 3.2]);
    await evacuee.walk([...way, ...spots], { run: true });
    await evacuee.face(...look);
    here = mission;
    const { answer, confirm: button, back } = await solve(mission, {
      first, evacuee, desk, shot: () => shot(first, `1${done}-${mission}-screen`),
    });
    if (await turnOfWarden(`1${done}-${mission}`)) fooled = lie !== answer;
    await confirm(answer, button);
    const view = await reach(first, 'evacuee', (v) => v.roomsSecured === done + 1, `${mission} to be secured`);
    check(`${mission} is secured`, true, `${Math.round(view.air)}% air, ${Math.round(view.secondsLeft)} s left`);
    await sit('evacuee');
    await sleep(500);
    await shot(first, `1${done}-${mission}-secured`);
    if (!options.phone) await first.press('Escape');
    await evacuee.walk(back, { run: true });
  }

  // Out through the front doors.
  await next('yard');
  await evacuee.walk([...route(here, 'foyer'), [1.8, 6], [1.8, 12.2]], { run: true });
  await evacuee.face(2, 13.8);
  await evacuee.use();
  if (await turnOfWarden('20-doors')) fooled = true;
  await confirm(null, 'Approve release');
  await sit('evacuee');
  await next('gym');
  await evacuee.walk([[0, 12.6], [0, 17]], { run: true });
  await evacuee.face(0, 30);
  await shot(first, '21-courtyard');

  // The gym.
  await evacuee.walk([[0, 20], ...route('yard', 'gym')], { run: true });
  await sleep(600);
  await shot(first, '30-gym-name');
  await evacuee.face(-26, 20);
  await shot(first, '30-gym');
  const speeds = { gym: (await first.measure(1000)).fps };
  await evacuee.walk(stands.gym.spots, { run: true });
  await evacuee.face(...stands.gym.look);
  await sleep(300);
  await shot(first, '31-scanner');
  const wifi = await solve('gym', { first, evacuee, desk, shot: () => shot(first, '32-networks') });
  if (await turnOfWarden('33-gym')) fooled = lie !== wifi.answer;
  await confirm(wifi.answer, wifi.confirm);
  await reach(first, 'evacuee', (v) => v.roomsSecured === 3, 'the gym to be secured');
  check('gym is secured', true);
  await sit('evacuee');
  if (!options.phone) await first.press('Escape');

  // The gate slams shut in front of the evacuee.
  const { openDoors } = await next('field');
  check('the gate to the field stands open at first', openDoors.includes('fieldGate'));
  await evacuee.walk([...route('gym', 'yard'), [0, 21]], { run: true });
  await evacuee.walk([[0, 28.4]], { run: true, until: async () => !(await inside()).openDoors.includes('fieldGate') });
  check('then it locks again', !(await inside()).openDoors.includes('fieldGate'));
  await sleep(300);
  await shot(first, '40-gate-locked');
  await shot(second, '40-gate-locked-desk');
  await evacuee.walk([[2.2, 28.4]]);
  await evacuee.face(2.2, 29.5);
  await evacuee.use();
  const code = (await reach(first, 'evacuee', (v) => v.evacuee.chosen, 'the code')).evacuee.chosen;
  await sleep(300);
  await shot(first, '41-code');
  if (await turnOfWarden('42-gate')) fooled = lie !== code;
  const field = await second.until(() => second.box('input'), 'the code field');
  await second.clickAt(field.x, field.y);
  await sleep(300);
  await second.type(code);
  await sleep(300);
  await shot(second, '43-typed');
  await second.click('Open the gate');
  await reach(first, 'evacuee', (v) => v.openDoors.includes('fieldGate'), 'the gate');
  check('the code opens the gate', true, code);
  await sit('evacuee');

  // Across the field.
  await next('gate');
  await evacuee.walk([[0, 28.4], [0, 33]], { run: true });
  await evacuee.face(0, 74);
  await sleep(300);
  await shot(first, '50-field');
  speeds.field = (await first.measure(1500)).fps;
  await evacuee.walk([[0, 50]], { run: true });
  await evacuee.face(0, 14);
  await sleep(300);
  await shot(first, '51-school-behind');
  speeds.back = (await first.measure(1500)).fps;
  await evacuee.walk([[0, 66], [2.4, 72.2]], { run: true });
  await evacuee.face(2.4, 73.3);
  await sleep(300);
  await shot(first, '52-main-gate');

  // Who was it?
  await evacuee.use();
  const mine = (await reach(first, 'evacuee', (v) => v.evacuee.suspects, 'the suspects')).evacuee;
  const theirs = (await reach(second, 'warden', (v) => v.warden.suspects, 'the suspects')).warden;
  await sleep(400);
  await shot(first, '60-suspects');
  const left = mine.suspects.filter((name) => ![...mine.cleared, ...theirs.cleared].includes(name));
  check('only together they know who it was',
    left.length === 1 && mine.cleared.length < 3 && theirs.cleared.length < 3 && mine.cleared.length + theirs.cleared.length === 3,
    `${mine.cleared.length} and ${theirs.cleared.length} cleared`);
  await first.click('Lock', mine.suspects.indexOf(left[0]));
  await turnOfWarden('61-suspects');
  await confirm(left[0], 'Approve lock');
  await sit('evacuee');
  await reach(first, 'evacuee', (v) => v.step === 'evacuate', 'the main gate');
  await sleep(500);
  check('the last screen closes by itself', !(await first.box('flt-semantics[role=button]', 'Close')));
  await shot(first, '70-gate-open');
  await shot(second, '71-gate-open-desk');
  await evacuee.walk([[0, 72.4], [0, 76]], { run: true });
  await shot(first, '72-outside');
  await evacuee.walk([[0, 80]], { run: true, until: async () => (await inside()).phase !== 'playing' });
  const { result } = await reach(first, 'evacuee', (v) => v.phase === 'escaped', 'the escape');
  await sleep(700);
  await shot(first, '90-result');
  check('both escape', result.escaped && result.roomsSecured === 4,
    `${result.score}, grade ${result.grade}, ${result.secondsUsed} s, ${result.air}% air`);
  check('the hacker sent one message, and it was not true', lie && fooled !== false, lie);
  const heard = await spokenIn(first);
  if (heard) {
    const hacker = ['You opened one door. I own all the others.', 'Going somewhere?', 'No. No! That account was mine!'];
    const school = ['Attention. The campus is in lockdown. All doors are locked.', 'The front doors are open. Leave the building.', 'Gym.', 'Sports Field.'];
    check('the evacuee hears the school and the hacker, each line once',
      [...school, ...hacker].every((line) => heard.includes(line)) && new Set(heard).size === heard.length, heard.join(' | '));
    if (!options.solo) {
      const atDesk = await spokenIn(second);
      check('the warden hears only the hacker', atDesk.join() === hacker.join(), atDesk.join(' | '));
    }
  }
  check('it runs smoothly outdoors', Math.min(...Object.values(speeds)) >= 30, JSON.stringify(speeds));
  if (!options.solo) {
    const inEvacuee = await first.js('watcher.received()');
    const inWarden = await second.js('watcher.received()');
    check('the evacuee never received the warden\'s records', !wardenOnly.some((key) => inEvacuee.includes(key)));
    check('the warden never received the evacuee\'s evidence', !evacueeOnly.some((key) => inWarden.includes(key)));
  }
});
