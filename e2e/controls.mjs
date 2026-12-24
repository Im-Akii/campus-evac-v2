// Checks how two players find each other, write to each other and steer, in
// real Chrome windows.
//
//   node controls.mjs                     with a keyboard and a mouse
//   node controls.mjs --phone             on phones, with fingers
//   node controls.mjs --phone --size 844x390
//   node controls.mjs --shots folder      keeps pictures of each step
import { parseArgs } from 'node:util';

import { sleep } from './browser.mjs';
import { check, createRoom, Evacuee, reach, test } from './players.mjs';

const { values: options } = parseArgs({
  options: {
    url: { type: 'string', default: 'http://localhost:8082/' },
    shots: { type: 'string' },
    js: { type: 'boolean', default: false },
    size: { type: 'string' },
    phone: { type: 'boolean', default: false },
  },
});

const said = (view) => view.messages.map((m) => `${m.mine ? 'me' : 'them'}: ${m.text}`).join(' | ');

await test(options, async (arrive) => {
  const first = await arrive('01-menu');
  const code = await createRoom(first);
  await sleep(600);
  await first.shot(options.shots, '02-lobby-waiting');
  const second = await arrive('03-invited', `?room=${code}`);
  await second.click(`Join room ${code}`);
  await reach(second, 'warden', (v) => v.partnerConnected, 'the partner');
  check('a link leads straight to the room', true);
  await sleep(4000);
  await first.shot(options.shots, '04-lobby-ready');

  // Writing in the lobby.
  const talk = options.phone ? 'Talk' : 'Talk (T)';
  if (options.phone) await second.click(talk);
  else await second.press('KeyT');
  await second.click('Hi! Can you read this?');
  await reach(first, 'evacuee', (v) => v.messages.length === 1, 'the message');
  await sleep(500);
  await second.shot(options.shots, '05-messages-lobby');
  await first.shot(options.shots, '06-partner-says');
  await second.click('Close messages');
  await first.click('Start the escape');
  await reach(first, 'evacuee', (v) => v.phase === 'playing', 'the game');
  await sleep(2500);
  await first.shot(options.shots, '07-foyer');
  await second.shot(options.shots, '08-desk');

  await (options.phone ? thumbs : keyboard)(first, second);
  await phraseFromTheDesk(first, second, talk);
});

async function keyboard(first, second) {
  const evacuee = new Evacuee(first);
  const start = await evacuee.at();

  // Typing words with W, A, S, D, E, H, M and T in them does nothing else.
  await first.press('KeyT');
  await first.until(() => first.js(`['INPUT', 'TEXTAREA'].includes(document.activeElement?.tagName)`), 'the text field');
  for (const key of ['KeyW', 'KeyA', 'KeyM', 'KeyH', 'KeyT']) {
    await first.key('rawKeyDown', key);
    await sleep(120);
    await first.key('keyUp', key);
  }
  await first.type('What do I do with the card?');
  await sleep(300);
  await first.shot(options.shots, '10-typing');
  await first.press('Enter');
  const heard = await reach(second, 'warden', (v) => v.messages.length === 2, 'the typed message');
  const typed = heard.messages.at(-1).text;
  check('typed words arrive as they were typed', typed.endsWith('What do I do with the card?'), typed);
  check('the T that opens the messages is not typed', !typed.startsWith('t'), typed);
  let at = await evacuee.at();
  check('typing does not walk', Math.hypot(at.x - start.x, at.z - start.z) < 0.01);
  check('typing does not ask for a hint', !(await first.view('evacuee')).hint);

  // A click takes the mouse, and then moving it is enough to look.
  const held = () => first.js('!!document.pointerLockElement');
  await first.clickAt(first.width / 2, first.height * 0.4);
  await first.until(held, 'the mouse to be held');
  check('a click takes the mouse', true);
  await first.js(`document.body.dispatchEvent(new MouseEvent('mousemove',
    { movementX: 200, movementY: 0, bubbles: true }))`);
  await sleep(300);
  at = await evacuee.at();
  check('moving it looks around', at.yaw > start.yaw + 0.2, `${start.yaw} to ${at.yaw}`);
  await first.press('KeyT');
  await first.until(async () => !(await held()), 'the mouse to be free');
  check('the messages give the mouse back', true);
  await first.press('Escape');
  await first.until(held, 'the mouse to be held again');
  check('closing them takes it again', true);
  await first.js('document.exitPointerLock()');
  await sleep(300);
  check('leaving it with Escape sticks', !(await held()));

  // Drags still work, and so does E.
  await takeCard(first, evacuee, () => first.press('KeyE'));
  await evacuee.walk([[-0.6, 9.6], [-3.4, 3.8], [-4.4, 3.7]]);
  await evacuee.face(-5.75, 3.7);
  await first.press('KeyE');
  const { warden } = await reach(second, 'warden', (v) => v.step === 'authorize', 'the scan');
  const { evacuee: panel } = await first.view('evacuee');
  await sleep(400);
  await second.shot(options.shots, '11-decision');
  await second.press(`Digit${warden.targets.indexOf(panel.cardId) + 1}`);
  await sleep(200);
  await second.press('Enter');
  await reach(second, 'warden', (v) => v.openDoors.includes('library'), 'the door');
  check('the warden can decide with the keyboard alone', true);
}

async function thumbs(first, second) {
  const evacuee = new Evacuee(first);
  const start = await evacuee.at();
  // The left thumb walks from wherever it lands, while the right one looks.
  const left = { x: first.width * 0.34, y: first.height * 0.6, id: 1 };
  const right = { x: first.width * 0.6, y: first.height * 0.4, id: 2 };
  const touch = (type, touchPoints) =>
    first.link.send('Input.dispatchTouchEvent', { type, touchPoints });
  await touch('touchStart', [left]);
  left.y -= 60;
  await touch('touchMove', [left]);
  await sleep(150);
  await touch('touchStart', [left, right]);
  for (let i = 0; i < 6; i++) {
    right.x += 12;
    await touch('touchMove', [left, right]);
    await sleep(60);
  }
  await first.shot(options.shots, '10-two-thumbs');
  await touch('touchEnd', []);
  await sleep(250);
  const at = await evacuee.at();
  check('one thumb walks', Math.hypot(at.x - start.x, at.z - start.z) > 0.5, JSON.stringify(at));
  check('while the other looks around', at.yaw > start.yaw + 0.2, `${start.yaw} to ${at.yaw}`);
  await sleep(400);
  const later = await evacuee.at();
  check('and it stops when they lift', Math.hypot(at.x - later.x, at.z - later.z) < 0.05);

  await takeCard(first, evacuee, async () => {
    await first.shot(options.shots, '11-use-button');
    await first.click('Use');
  });
  if (first.width > first.height) return;
  for (const part of ['Plan', 'Camera', 'Incident']) {
    await second.click(part);
    await sleep(900);
    await second.shot(options.shots, `12-desk-${part.toLowerCase()}`);
  }
}

async function takeCard(first, evacuee, use) {
  await evacuee.walk([[-1.4, 10.4]]);
  await evacuee.face(-2, 9);
  await sleep(300);
  await use();
  const { evacuee: panel } = await reach(first, 'evacuee', (v) => v.evacuee.cardId, 'the card');
  check('the card is picked up', true, panel.cardId);
}

/// The records are ready to send.
async function phraseFromTheDesk(first, second, talk) {
  const { warden } = await second.view('warden');
  const phrase = warden.cards
    ? `${warden.cards[0].id} is for ${warden.cards[0].issuedTo}`
    : 'What do you see?';
  const before = (await first.view('evacuee')).messages.length;
  // It also says how many new messages there are.
  const button = await second.until(
    () => second.box('flt-semantics[role=button]', talk),
    'the way to the messages',
  );
  await second.clickAt(button.x, button.y);
  await second.click(phrase);
  const view = await reach(first, 'evacuee', (v) => v.messages.length > before, 'the phrase');
  check('one press sends a record', view.messages.at(-1).text === phrase, said(view));
  await sleep(500);
  await second.shot(options.shots, '13-desk-messages');
  await first.shot(options.shots, '14-inside-news');
}
