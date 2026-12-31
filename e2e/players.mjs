// What the browser tests share: the report, and the players themselves.
import { launch, sleep } from './browser.mjs';

const started = Date.now();
let failed = 0;

export function check(what, passed, detail = '') {
  if (!passed) failed++;
  const seconds = ((Date.now() - started) / 1000).toFixed(0).padStart(3);
  console.log(`${seconds}s ${passed ? 'ok  ' : 'FAIL'} ${what} ${detail}`);
}

/// Runs [play] in a new Chrome, reports what went wrong inside its pages, and
/// ends the program. [play] is given a way to open the game, up to the menu,
/// where [query] is what a link adds to the address.
export async function test({ url, shots, js, scale = 1, size, phone }, play) {
  const [width, height] = (size ?? (phone ? '390x844' : '1366x700')).split('x').map(Number);
  const chrome = await launch({ width, height, scale: Number(scale), phone });
  const pages = [];
  try {
    await play(async (shot, query = '') => {
      const page = await chrome.open(url + query, { wasm: !js });
      pages.push(page);
      await page.until(() => page.place('Create a room'), 'the menu', 30000);
      // It can take a moment more to draw what it just described.
      await sleep(1500);
      await page.shot(shots, shot);
      return page;
    });
  } catch (error) {
    check(`stopped early: ${error.message}`, false);
    for (const [i, page] of pages.entries()) {
      await page.shot(shots, `stopped-${i}`).catch(() => {});
    }
  }
  for (const page of pages) {
    const problems = [...new Set(page.problems)];
    check('no errors in the page', !problems.length, problems.join('\n').slice(0, 1500));
  }
  await chrome.close();
  console.log(failed ? `${failed} checks failed` : 'everything passed');
  process.exit(failed ? 1 : 0);
}

/// Opens a room and gives its code.
export async function createRoom(page) {
  await page.click('Create a room');
  const { code } = await page.until(() => page.view('evacuee'), 'a room', 25000);
  return code;
}

export async function joinRoom(page, code) {
  const field = await page.until(() => page.box('input'), 'the code field');
  await page.until(async () => {
    await page.clickAt(field.x, field.y);
    await sleep(300);
    return page.js(`document.activeElement?.tagName === 'INPUT'`);
  }, 'the code field to take keys');
  await page.type(code);
  await page.until(
    () => page.js(`document.activeElement?.value === '${code}'`),
    'the code in the field',
  );
  await page.click('Join room');
  await page.until(() => page.view('warden'), 'the second seat', 25000);
}

/// Picks a level in the lobby, and makes sure that the server knows. A press at
/// the very moment the partner joins can miss when it goes through the screen
/// reader's layer, as it does here.
export async function pickLevel(page, number) {
  const name = ['lockdown', 'blackout', 'fightBack'][number - 1];
  await page.until(async () => {
    const card = await page.box('flt-semantics[role=button]', `Level ${number}`);
    if (card) await page.clickAt(card.x, card.y);
    await sleep(700);
    return (await page.view('evacuee'))?.levelName === name;
  }, `level ${number}`);
}

/// Waits until the player with this [role] is sent a view that passes [test].
export const reach = (page, role, test, what, limit) =>
  page.until(async () => {
    const view = await page.view(role);
    return view && test(view) && view;
  }, what, limit);

/// Walks and looks around with the keyboard and the mouse, or with a finger.
export class Evacuee {
  constructor(page) {
    this.page = page;
  }

  /// The app reports a position only when it changes.
  async at() {
    const own = await this.page.position();
    if (own) return own;
    const view = await this.page.view('evacuee');
    return { x: view.evacueeX, z: view.evacueeZ, yaw: view.evacueeYaw };
  }

  /// Turns to look at a spot by dragging the mouse.
  async face(x, z) {
    for (let tries = 0; tries < 3; tries++) {
      const at = await this.at();
      let turn = (Math.atan2(x - at.x, at.z - z) - at.yaw) % (2 * Math.PI);
      if (turn > Math.PI) turn -= 2 * Math.PI;
      if (turn < -Math.PI) turn += 2 * Math.PI;
      if (Math.abs(turn) < 0.05) return;
      const { page } = this;
      const whole = turn / page.turning;
      const y = page.height * 0.36;
      const reach = Math.min(560, page.width * 0.8);
      // In equal parts, because the game takes a tiny drag for a click.
      const parts = Math.ceil(Math.abs(whole) / reach);
      for (let part = 0; part < parts; part++) {
        const step = whole / parts;
        const from = page.width / 2 - step / 2;
        await page.mouse('mouseMoved', from, y);
        await page.mouse('mousePressed', from, y);
        for (let i = 1; i <= 6; i++) {
          await page.mouse('mouseMoved', from + (step * i) / 6, y, true);
          await sleep(14);
        }
        await page.mouse('mouseReleased', from + step, y);
      }
      await sleep(180);
    }
  }

  /// Uses what is in front. A very small turn of the mouse is a click for the
  /// game, which may have opened the screen already.
  async use() {
    if (await this.page.box('flt-semantics[role=button]', 'Close')) return;
    await this.page.press('KeyE');
  }

  /// Walks straight from spot to spot, or runs.
  async walk(spots, { until = async () => false, run = false } = {}) {
    for (const [x, z] of spots) {
      for (let tries = 0; tries < 4; tries++) {
        let at = await this.at();
        const distance = (p) => Math.hypot(x - p.x, z - p.z);
        if (distance(at) < 0.45) break;
        await this.face(x, z);
        // Not for the last steps, where it would run past the spot.
        const fast = run && distance(at) > 2.5;
        if (fast) await this.page.key('rawKeyDown', 'ShiftLeft');
        try {
          await this.page.key('rawKeyDown', 'KeyW');
        } catch (error) {
          // The game can end while they turn, and then nobody walks any more.
          if (await until()) return;
          throw error;
        }
        const end = Date.now() + 9000;
        let nearest = distance(at);
        while (Date.now() < end) {
          await sleep(25);
          at = await this.at();
          const now = distance(at);
          if (now < 0.35 || now > nearest + 0.15 || (await until())) break;
          nearest = Math.min(nearest, now);
        }
        await this.page.key('keyUp', 'KeyW');
        if (fast) await this.page.key('keyUp', 'ShiftLeft');
        await sleep(140);
        if (await until()) return;
      }
      const at = await this.at();
      if (Math.hypot(x - at.x, z - at.z) > 1) {
        throw new Error(`Could not walk to ${x}, ${z}. Stuck at ${at.x.toFixed(1)}, ${at.z.toFixed(1)}`);
      }
    }
  }
}
