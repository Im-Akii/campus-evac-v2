// A small driver for real Chrome windows. It needs Node 22 or newer and an
// installed Chrome, and nothing else.
import { spawn } from 'node:child_process';
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

export const sleep = (ms) => new Promise((done) => setTimeout(done, ms));

const chromePath =
  process.env.CHROME ??
  {
    win32: 'C:/Program Files/Google/Chrome/Application/chrome.exe',
    darwin: '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
  }[process.platform] ??
  'google-chrome';

/// Runs in every page before the app starts. It keeps the latest game state
/// each seat was sent and the last position the app reported, both read off
/// the app's own connection. It can also break that connection, and it counts
/// the tones the app plays and notes which part of a recording is played.
const watcher = `(() => {
  const seats = {}, keys = new Set(), open = new Set(), dead = new Set();
  let own = null, tones = 0;
  const spoken = [];
  const startSource = AudioBufferSourceNode.prototype.start;
  AudioBufferSourceNode.prototype.start = function (when, from, length) {
    if (length) spoken.push({ from, deep: this.playbackRate.value < 1 });
    return startSource.apply(this, arguments);
  };
  const makeTone = AudioContext.prototype.createOscillator;
  AudioContext.prototype.createOscillator = function () {
    tones++;
    return makeTone.call(this);
  };
  const dig = (value, found) => {
    if (typeof value === 'string' && value.startsWith('{')) {
      try { value = JSON.parse(value); } catch { return; }
    }
    if (!value || typeof value !== 'object') return;
    found(value);
    for (const inner of Object.values(value)) dig(inner, found);
  };
  const Socket = WebSocket;
  window.WebSocket = class extends Socket {
    constructor(...args) {
      super(...args);
      open.add(this);
      this.addEventListener('close', () => open.delete(this));
      this.addEventListener('message', (event) => {
        if (dead.has(this)) return event.stopImmediatePropagation();
        if (typeof event.data !== 'string') return;
        dig(event.data, (part) => {
          for (const key of Object.keys(part)) keys.add(key);
          // Only a whole view has this. A place can be missing from it.
          if ('levelName' in part) seats[part.role] = part;
        });
      });
    }
    send(data) {
      if (dead.has(this)) return;
      if (typeof data === 'string' && data.includes('yaw')) {
        dig(data, (part) => { if ('yaw' in part && 'x' in part) own = part; });
      }
      return super.send(data);
    }
  };
  window.watcher = {
    seats,
    received: () => [...keys],
    own: () => own,
    tones: () => tones,
    spoken: () => spoken,
    close: () => open.forEach((socket) => socket.close()),
    // Nothing gets through any more, and nobody is told, as when the internet
    // goes away behind the router.
    silence: () => open.forEach((socket) => dead.add(socket)),
  };
})();`;

const codes = {
  ShiftLeft: 16,
  Tab: 9, Enter: 13, Escape: 27, ArrowLeft: 37, ArrowRight: 39,
  ...Object.fromEntries([...'ADEHMSTW'].map((c) => [`Key${c}`, c.charCodeAt(0)])),
  ...Object.fromEntries([...'12345'].map((c) => [`Digit${c}`, c.charCodeAt(0)])),
};

export async function launch({ width = 1366, height = 700, scale = 1, phone = false } = {}) {
  const profile = mkdtempSync(join(tmpdir(), 'campus-evac-'));
  const port = 9300 + Math.floor(Math.random() * 500);
  const chrome = spawn(
    chromePath,
    [
      '--headless=new',
      `--remote-debugging-port=${port}`,
      `--user-data-dir=${profile}`,
      '--no-first-run',
      '--no-default-browser-check',
      '--mute-audio',
      `--window-size=${width},${height}`,
      // Draw with the real graphics chip, also in the window at the back.
      '--enable-gpu',
      '--ignore-gpu-blocklist',
      ...(process.platform === 'win32' ? ['--use-angle=d3d11'] : []),
      '--disable-renderer-backgrounding',
      '--disable-background-timer-throttling',
      '--disable-backgrounding-occluded-windows',
      'about:blank',
    ],
    { stdio: 'ignore' },
  );

  const at = `http://127.0.0.1:${port}/json`;
  let version;
  for (let i = 0; i < 80 && !version; i++) {
    await sleep(250);
    version = await fetch(`${at}/version`).then((r) => r.json(), () => null);
  }
  if (!version) throw new Error(`Chrome did not start: ${chromePath}`);
  const browser = await connect(version.webSocketDebuggerUrl);

  return {
    /// Opens a page in a window of its own. Without [semantics] the app does
    /// not describe its screen, which is how most people run it, and nothing
    /// can be found by its label. Without [wasm] it takes this for a browser
    /// that needs the JavaScript version of the app.
    /// Without [app] it is any page, and nobody waits for the game.
    async open(url, { semantics = true, wasm = true, app = true } = {}) {
      const { targetId } = await browser.send('Target.createTarget', {
        url: 'about:blank',
        newWindow: true,
      });
      const tabs = await fetch(at).then((r) => r.json());
      const { webSocketDebuggerUrl } = tabs.find((tab) => tab.id === targetId);
      const page = new (phone ? Phone : Page)(await connect(webSocketDebuggerUrl), width, height);
      await page.start(url, { scale, semantics, wasm, app });
      return page;
    },
    async close() {
      await browser.send('Browser.close').catch(() => {});
      await sleep(500);
      chrome.kill();
      try {
        rmSync(profile, { recursive: true, force: true, maxRetries: 5 });
      } catch {
        // Chrome can hold on to its files a little longer. They are temporary.
      }
    },
  };
}

async function connect(url) {
  const socket = new WebSocket(url);
  await new Promise((done, fail) => {
    socket.onopen = done;
    socket.onerror = () => fail(new Error('Chrome refused the connection'));
  });
  const waiting = new Map();
  const listeners = [];
  let last = 0;
  socket.onmessage = ({ data }) => {
    const { id, error, result, method, params } = JSON.parse(data);
    if (!id) return listeners.forEach((listen) => listen(method, params));
    const { done, fail } = waiting.get(id);
    waiting.delete(id);
    error ? fail(new Error(error.message)) : done(result);
  };
  return {
    listeners,
    send: (method, params = {}) =>
      new Promise((done, fail) => {
        waiting.set(++last, { done, fail });
        socket.send(JSON.stringify({ id: last, method, params }));
      }),
  };
}

class Page {
  mobile = false;

  /// How far the view turns for each pixel of a drag, in radians.
  turning = 0.0042;

  constructor(link, width, height) {
    this.link = link;
    this.width = width;
    this.height = height;
    /// Everything that went wrong inside the page.
    this.problems = [];
  }

  async start(url, { scale, semantics, wasm, app }) {
    const { send, listeners } = this.link;
    listeners.push((method, params) => {
      if (method === 'Runtime.exceptionThrown') {
        const { exception, text, stackTrace } = params.exceptionDetails;
        const where = (stackTrace?.callFrames ?? [])
          .slice(0, 8).map((frame) => frame.functionName).filter(Boolean);
        this.problems.push(
          [exception?.description ?? text, ...where].join(' < '),
        );
      }
      if (method === 'Runtime.consoleAPICalled' && params.type === 'error') {
        const words = params.args.map((arg) => arg.value ?? arg.description);
        this.problems.push(words.join(' '));
      }
      if (method === 'Network.responseReceived') {
        const { status, url: from } = params.response;
        if (status >= 400) this.problems.push(`${status} for ${from}`);
      }
    });
    for (const domain of ['Page', 'Runtime', 'Network']) {
      await send(`${domain}.enable`);
    }
    await send('Emulation.setDeviceMetricsOverride', {
      width: this.width,
      height: this.height,
      deviceScaleFactor: scale,
      mobile: this.mobile,
    });
    // Keys reach the page even when another window is in front.
    await send('Emulation.setFocusEmulationEnabled', { enabled: true });
    await send('Page.addScriptToEvaluateOnNewDocument', {
      // Flutter's WebAssembly version needs this browser feature.
      source: wasm ? watcher : `${watcher} delete window.ImageDecoder;`,
    });
    await send('Page.navigate', { url });
    if (!app) return;
    await this.started();
    if (semantics) await this.describe();
  }

  started() {
    return this.until(
      () => this.js(`!!document.querySelector('flt-semantics-placeholder')`),
      'the app to start',
      60000,
    );
  }

  /// The app describes its screen for screen readers. That is also how the
  /// buttons are found here, instead of by fixed positions.
  ///
  /// On a phone it only listens to a press right in the middle, which is how a
  /// screen reader does it.
  describe() {
    return this.js(`(() => {
      const button = document.querySelector('flt-semantics-placeholder');
      const { x, y, width, height } = button.getBoundingClientRect();
      button.dispatchEvent(new MouseEvent('click', {
        bubbles: true, clientX: x + width / 2, clientY: y + height / 2,
      }));
    })()`);
  }

  /// Loads the page again, like a player who presses F5.
  async reload() {
    await this.link.send('Page.reload');
    await this.until(() => this.js(`!document.querySelector('flt-semantics-placeholder')`), 'the reload');
    await this.started();
    await this.describe();
  }

  /// Leaves for good.
  close() {
    this.link.send('Page.close').catch(() => {});
  }

  async js(expression) {
    const { result, exceptionDetails } = await this.link.send(
      'Runtime.evaluate',
      { expression, awaitPromise: true, returnByValue: true },
    );
    if (exceptionDetails) {
      const { exception, text } = exceptionDetails;
      throw new Error(exception?.description ?? text);
    }
    return result.value;
  }

  /// Waits for [check] to give something true, and returns it.
  async until(check, what, limit = 8000) {
    const end = Date.now() + limit;
    for (;;) {
      const value = await check();
      if (value) return value;
      if (Date.now() > end) throw new Error(`Waited too long for ${what}`);
      await sleep(40);
    }
  }

  /// The latest game state sent to a seat in this window.
  view(role) {
    return this.js(`watcher.seats['${role}']`);
  }

  /// Where the app itself says the evacuee is.
  position() {
    return this.js('watcher.own()');
  }

  /// The middle of the first visible element matching [selector] whose text
  /// starts with [start].
  box(selector, start = '') {
    return this.js(`(() => {
      const box = [...document.querySelectorAll(${JSON.stringify(selector)})]
        .filter((node) => (node.getAttribute('aria-label') ?? node.innerText ?? '')
          .trim().startsWith(${JSON.stringify(start)}))
        .map((node) => node.getBoundingClientRect())
        .find((box) => box.width > 0);
      return box && { x: box.x + box.width / 2, y: box.y + box.height / 2 };
    })()`);
  }

  /// The middle of the [index]th button labelled exactly [label].
  place(label, index = 0) {
    return this.js(`(() => {
      const boxes = [...document.querySelectorAll('flt-semantics[role=button]')]
        .filter((node) => ${JSON.stringify(label)} ===
          (node.getAttribute('aria-label') ?? node.innerText ?? '').trim())
        .map((node) => node.getBoundingClientRect())
        .filter((box) => box.width > 0 && box.height > 0);
      const box = boxes[${index}];
      return box && { x: box.x + box.width / 2, y: box.y + box.height / 2 };
    })()`);
  }

  async mouse(type, x, y, held = false) {
    await this.link.send('Input.dispatchMouseEvent', {
      type,
      x,
      y,
      button: type === 'mouseMoved' && !held ? 'none' : 'left',
      buttons: type === 'mousePressed' || held ? 1 : 0,
      clickCount: 1,
    });
  }

  async clickAt(x, y) {
    await this.mouse('mouseMoved', x, y);
    await this.mouse('mousePressed', x, y);
    await sleep(30);
    await this.mouse('mouseReleased', x, y);
  }

  async click(label, index = 0) {
    const { x, y } = await this.until(
      () => this.place(label, index),
      `"${label}" to appear`,
    );
    await this.clickAt(x, y);
  }

  key(type, code) {
    const isShift = code === 'ShiftLeft';
    if (isShift) this.shift = type !== 'keyUp';
    const letter = code.at(-1);
    // What a keyboard would send: Shift by its short name, and capitals with it.
    const key = isShift
      ? 'Shift'
      : code.startsWith('Key')
        ? (this.shift ? letter : letter.toLowerCase())
        : code.replace('Digit', '');
    return this.link.send('Input.dispatchKeyEvent', {
      type,
      code,
      key,
      modifiers: this.shift ? 8 : 0,
      windowsVirtualKeyCode: codes[code],
      ...(isShift && { location: 1 }),
    });
  }

  async press(code) {
    await this.key('rawKeyDown', code);
    await sleep(40);
    await this.key('keyUp', code);
  }

  async type(text) {
    await this.link.send('Input.insertText', { text });
  }

  async shot(folder, name) {
    if (!folder) return;
    mkdirSync(folder, { recursive: true });
    const { data } = await this.link.send('Page.captureScreenshot', {
      format: 'jpeg',
      quality: 80,
    });
    writeFileSync(join(folder, `${name}.jpg`), Buffer.from(data, 'base64'));
  }

  /// Frames per second over [ms], and how long the slowest 5% took.
  measure(ms = 1500) {
    return this.js(`new Promise((done) => {
      const frames = [], start = performance.now();
      let last = start;
      const next = () => {
        const now = performance.now();
        frames.push(now - last);
        last = now;
        if (now - start < ${ms}) return requestAnimationFrame(next);
        frames.shift();
        frames.sort((a, b) => a - b);
        done({
          fps: Math.round(frames.length / ((now - start) / 1000)),
          slowest: Math.round(frames[Math.floor(frames.length * 0.95)]),
        });
      };
      requestAnimationFrame(next);
    })`);
  }
}

/// A page on a phone. It has no keys and no mouse, so everything they do is
/// done with one finger, on what is there to touch.
class Phone extends Page {
  mobile = true;
  turning = 0.0063;

  async start(url, options) {
    const { send } = this.link;
    await send('Emulation.setTouchEmulationEnabled', { enabled: true, maxTouchPoints: 5 });
    await send('Emulation.setUserAgentOverride', {
      userAgent:
        'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Mobile Safari/537.36',
      platform: 'Linux armv81',
    });
    await super.start(url, options);
  }

  async mouse(type, x, y, held = false) {
    if (type === 'mouseMoved' && !held) return;
    const touches = { mousePressed: 'touchStart', mouseMoved: 'touchMove', mouseReleased: 'touchEnd' };
    await this.link.send('Input.dispatchTouchEvent', {
      type: touches[type],
      touchPoints: type === 'mouseReleased' ? [] : [{ x, y }],
    });
  }

  /// Walking is pushing the pad to its top edge.
  async key(type, code) {
    // The pad runs by itself when it is pushed to the edge.
    if (code === 'ShiftLeft') return;
    if (type === 'keyUp') return this.mouse('mouseReleased');
    const { x, y } = await this.until(() => this.box('flt-semantics', 'Walk'), 'the pad');
    await this.mouse('mousePressed', x, y - 10);
    await this.mouse('mouseMoved', x, y - 60, true);
  }

  async press(code) {
    const names = {
      Tab: ['Security desk', 'Evacuee'],
      KeyE: ['Close', 'Pick up', 'Scan', 'Open', 'Inspect', 'Read', 'Check', 'Request'],
      KeyM: ['Sound', 'Muted'],
    }[code];
    const at = await this.until(async () => {
      for (const name of names) {
        const box = await this.box('flt-semantics[role=button]', name);
        if (box) return box;
      }
    }, `a button for ${code}`);
    await this.clickAt(at.x, at.y);
  }
}
