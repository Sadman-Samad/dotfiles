// Shared settings validation. Loaded by the content script, the popup and
// the service worker so every context enforces the same whitelist.
// Anything not listed here is dropped; anything malformed falls back to a
// safe default. This file must never touch the network or page DOM.
'use strict';

var LianPrivacy = (function () {
  var DEFAULTS = {
    blurMessages: true,
    blurLastMessagePreview: true,
    blurNames: true,
    blurProfilePictures: true,
    blurImages: true,
    blurMediaGallery: true,
    blurEntire: false,
    autoLockOnBlur: false,
    revealMode: 'hold', // 'hover' | 'hold' | 'never'
    blurIntensity: 12 // px, clamped to 0..30
  };

  var BOOL_KEYS = [
    'blurMessages',
    'blurLastMessagePreview',
    'blurNames',
    'blurProfilePictures',
    'blurImages',
    'blurMediaGallery',
    'blurEntire',
    'autoLockOnBlur'
  ];

  var REVEAL_MODES = ['hover', 'hold', 'never'];

  function cleanIntensity(value) {
    var n = Number(value);
    if (!Number.isFinite(n)) return DEFAULTS.blurIntensity;
    return Math.min(30, Math.max(0, Math.round(n)));
  }

  function cleanSettings(input) {
    var out = {};
    var src = input && typeof input === 'object' ? input : {};
    for (var i = 0; i < BOOL_KEYS.length; i++) {
      var key = BOOL_KEYS[i];
      out[key] = typeof src[key] === 'boolean' ? src[key] : DEFAULTS[key];
    }
    out.revealMode =
      REVEAL_MODES.indexOf(src.revealMode) !== -1 ? src.revealMode : DEFAULTS.revealMode;
    out.blurIntensity = cleanIntensity(src.blurIntensity);
    // One-time migration (v1 -> v2): auto-lock and panic blur hid the whole
    // window while changing settings, so both reset to off unless the
    // stored settings already carry v:2 (an explicit later choice).
    if (src.v !== 2) {
      out.autoLockOnBlur = false;
      out.blurEntire = false;
    }
    out.v = 2;
    return out;
  }

  return {
    DEFAULTS: DEFAULTS,
    BOOL_KEYS: BOOL_KEYS,
    REVEAL_MODES: REVEAL_MODES,
    cleanIntensity: cleanIntensity,
    cleanSettings: cleanSettings
  };
})();

if (typeof module !== 'undefined' && module.exports) {
  module.exports = LianPrivacy;
}
