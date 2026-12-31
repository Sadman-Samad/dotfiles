// Regression tests for popup-guard.js + rules/ads.json.
// Run: node tests/popup-guard.test.js   (no deps, no network)
'use strict';
const assert = require('node:assert');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

const EXT = path.join(__dirname, '..');
const guardSrc = fs.readFileSync(path.join(EXT, 'popup-guard.js'), 'utf8');

let passed = 0;
let failed = 0;
function check(name, fn) {
  try {
    fn();
    passed++;
    console.log('ok   - ' + name);
  } catch (e) {
    failed++;
    console.log('FAIL - ' + name + '\n       ' + String(e.message).split('\n')[0]);
  }
}

function makeEl(opts) {
  const o = opts || {};
  return {
    nodeType: 1,
    tagName: o.tagName || 'DIV',
    textContent: o.textContent || '',
    className: o.className || '',
    _anchor: o.anchor || null,
    _attrs: o.attrs || {},
    _cs: o.cs || null,
    _rect: o.rect || { width: 10, height: 10 },
    getAttribute(n) {
      return n in this._attrs ? this._attrs[n] : null;
    },
    closest() {
      return this._anchor;
    },
    getBoundingClientRect() {
      return this._rect;
    },
    querySelector() {
      return null;
    },
    style: {
      setProperty() {},
    },
  };
}

function makeWorld(opts) {
  const o = opts || {};
  const hostname = o.hostname || 'anisrc.com';
  const origin = 'https://' + hostname;
  const nativeOpenCalls = [];
  const handlers = {};
  const docEl = { dataset: { ...(o.dataset || {}) } };

  const win = {};
  win.innerWidth = 1000;
  win.innerHeight = 600;
  win.location = { hostname, origin, href: origin + '/player' };
  win.open = function (...args) {
    nativeOpenCalls.push(args);
    return { native: true };
  };
  win.self = win;
  if (o.topFrame) {
    win.top = win;
  } else if (o.sameOrigin) {
    win.top = { location: { href: 'https://hianime.ms/watch-x' } };
  } else {
    win.top = {};
    Object.defineProperty(win.top, 'location', {
      get() {
        throw new Error('cross-origin');
      },
    });
  }

  function HTMLAnchorElement() {}
  HTMLAnchorElement.prototype.click = function () {
    this._nativeClicked = true;
  };

  const sandbox = {
    window: win,
    document: {
      documentElement: docEl,
      addEventListener(type, fn) {
        (handlers[type] = handlers[type] || []).push(fn);
      },
    },
    location: win.location,
    HTMLAnchorElement,
    getComputedStyle(el) {
      return (
        el._cs || {
          position: 'static',
          zIndex: 'auto',
          opacity: '1',
          backgroundColor: 'rgb(0, 0, 0)',
        }
      );
    },
    URL,
    console,
  };
  sandbox.window.top = win.top;
  vm.createContext(sandbox);
  vm.runInContext(guardSrc, sandbox, { filename: 'popup-guard.js' });

  function fire(type, event) {
    (handlers[type] || []).forEach((fn) => fn(event));
    return event;
  }
  function clickEvent(target) {
    return {
      target,
      defaultPrevented: false,
      stopped: false,
      preventDefault() {
        this.defaultPrevented = true;
      },
      stopImmediatePropagation() {
        this.stopped = true;
      },
    };
  }
  return { win, docEl, nativeOpenCalls, handlers, fire, clickEvent, HTMLAnchorElement };
}

// --- window.open guard ---
check('same-origin embed frame: window.open to cross-origin ad is blocked', () => {
  const w = makeWorld({ sameOrigin: true, hostname: 'hianime.ms' });
  const r = w.win.open('https://ad.example/pop', '_blank');
  assert.strictEqual(r, null);
  assert.strictEqual(w.nativeOpenCalls.length, 0);
});

check('same-origin embed frame: window.open to same-origin URL still allowed', () => {
  const w = makeWorld({ sameOrigin: true, hostname: 'hianime.ms' });
  w.win.open('/local/popup', '_blank');
  assert.strictEqual(w.nativeOpenCalls.length, 1);
});

check('cross-origin player frame: window.open always blocked', () => {
  const w = makeWorld({ hostname: 'anisrc.com' });
  const r = w.win.open('https://anything.example/x', '_blank');
  assert.strictEqual(r, null);
  assert.strictEqual(w.nativeOpenCalls.length, 0);
});

check('top frame: guard stays out of the way (by design)', () => {
  const w = makeWorld({ topFrame: true, hostname: 'hianime.ms' });
  w.win.open('https://example.com/share', '_blank');
  assert.strictEqual(w.nativeOpenCalls.length, 1);
});

check('youtube embed frame: untouched', () => {
  const w = makeWorld({ hostname: 'www.youtube.com' });
  w.win.open('https://example.com/x', '_blank');
  assert.strictEqual(w.nativeOpenCalls.length, 1);
});

check('blockPopups off: cross-origin frame window.open allowed', () => {
  const w = makeWorld({ hostname: 'anisrc.com' });
  w.docEl.dataset.laPopups = '0';
  w.win.open('https://example.com/x', '_blank');
  assert.strictEqual(w.nativeOpenCalls.length, 1);
});

// --- click hijack guard ---
check('same-origin embed frame: click on full-cover cross-origin anchor blocked', () => {
  const w = makeWorld({ sameOrigin: true, hostname: 'hianime.ms' });
  const anchor = makeEl({
    tagName: 'A',
    attrs: { href: 'https://ad.example/land' },
    rect: { width: 1000, height: 600 },
  });
  anchor._anchor = anchor;
  const ev = w.fire('click', w.clickEvent(anchor));
  assert.strictEqual(ev.defaultPrevented, true);
});

check('cross-origin frame: click on cross-origin _blank anchor blocked', () => {
  const w = makeWorld({ hostname: 'anisrc.com' });
  const anchor = makeEl({
    tagName: 'A',
    attrs: { href: 'https://ad.example/land', target: '_blank' },
  });
  anchor._anchor = anchor;
  const ev = w.fire('click', w.clickEvent(anchor));
  assert.strictEqual(ev.defaultPrevented, true);
});

check('cross-origin frame: click on same-origin anchor allowed', () => {
  const w = makeWorld({ hostname: 'anisrc.com' });
  const anchor = makeEl({
    tagName: 'A',
    attrs: { href: '/next-episode', target: '_blank' },
  });
  anchor._anchor = anchor;
  const ev = w.fire('click', w.clickEvent(anchor));
  assert.strictEqual(ev.defaultPrevented, false);
});

check('cross-origin frame: form submit to cross-origin _top blocked', () => {
  const w = makeWorld({ hostname: 'anisrc.com' });
  const form = makeEl({
    tagName: 'FORM',
    attrs: { action: 'https://ad.example/go', target: '_top' },
  });
  const ev = w.fire('submit', w.clickEvent(form));
  assert.strictEqual(ev.defaultPrevented, true);
});

check('cross-origin frame: transparent full-cover overlay click blocked', () => {
  const w = makeWorld({ hostname: 'anisrc.com' });
  const el = makeEl({
    rect: { width: 1000, height: 600 },
    cs: { position: 'absolute', zIndex: 'auto', opacity: '0', backgroundColor: 'rgba(0, 0, 0, 0)' },
  });
  const ev = w.fire('click', w.clickEvent(el));
  assert.strictEqual(ev.defaultPrevented, true);
});

// --- DNR rules ---
check('rules/ads.json blocks llvpn.com popunder script incl. main_frame', () => {
  const rules = JSON.parse(fs.readFileSync(path.join(EXT, 'rules/ads.json'), 'utf8'));
  const hit = rules.filter((r) =>
    (r.condition.requestDomains || []).some((d) => d.endsWith('llvpn.com'))
  );
  assert.ok(hit.length >= 1, 'no llvpn.com rule');
  assert.ok(hit[0].condition.resourceTypes.includes('script'));
  assert.ok(hit[0].condition.resourceTypes.includes('main_frame'));
});

check('rules/ads.json: every rule covers main_frame (popunder landings cannot load)', () => {
  const rules = JSON.parse(fs.readFileSync(path.join(EXT, 'rules/ads.json'), 'utf8'));
  const missing = rules.filter((r) => !(r.condition.resourceTypes || []).includes('main_frame'));
  assert.strictEqual(missing.length, 0, missing.length + ' rules miss main_frame');
  const ids = new Set(rules.map((r) => r.id));
  assert.strictEqual(ids.size, rules.length, 'duplicate rule ids');
});

console.log('\n' + passed + ' passed, ' + failed + ' failed');
process.exit(failed ? 1 : 0);
