// Shared settings validation for Lian AdBlocker.
// Loaded by the service worker, popup, and content script so every context
// enforces the exact same whitelist. Unknown keys are dropped; malformed
// values fall back to safe defaults. Never touches the network or page DOM.
'use strict';

var LianAdBlock = (function () {
  var DEFAULTS = {
    enabled: true,
    blockAds: true,
    blockTrackers: true,
    blockAnnoyances: true,
    stripTrackingParams: true,
    hideCosmetic: true,
    blockPopups: true,
    showBadge: true,
    allowlist: []
  };

  var BOOL_KEYS = [
    'enabled',
    'blockAds',
    'blockTrackers',
    'blockAnnoyances',
    'stripTrackingParams',
    'hideCosmetic',
    'blockPopups',
    'showBadge'
  ];

  var MAX_ALLOWLIST = 250;
  var HOST_RE = /^(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z0-9][a-z0-9-]{0,61}[a-z0-9]$|^localhost$/;

  function cleanHost(raw) {
    if (typeof raw !== 'string') return null;
    var host = raw.trim().toLowerCase().replace(/^www\./, '');
    if (!host || host.length > 253) return null;
    return HOST_RE.test(host) ? host : null;
  }

  function hostFromUrl(url) {
    if (typeof url !== 'string') return null;
    try {
      var u = new URL(url);
      if (u.protocol !== 'http:' && u.protocol !== 'https:') return null;
      return cleanHost(u.hostname);
    } catch (_) {
      return null;
    }
  }

  function isHostAllowlisted(host, allowlist) {
    var clean = cleanHost(host);
    if (!clean || !Array.isArray(allowlist)) return false;
    for (var i = 0; i < allowlist.length; i++) {
      var entry = allowlist[i];
      if (clean === entry || clean.endsWith('.' + entry)) return true;
    }
    return false;
  }

  function cleanAllowlist(list) {
    if (!Array.isArray(list)) return [];
    var seen = Object.create(null);
    var out = [];
    for (var i = 0; i < list.length && out.length < MAX_ALLOWLIST; i++) {
      var h = cleanHost(list[i]);
      if (h && !seen[h]) {
        seen[h] = true;
        out.push(h);
      }
    }
    out.sort();
    return out;
  }

  function cleanSettings(input) {
    var out = {};
    var src = input && typeof input === 'object' ? input : {};
    for (var i = 0; i < BOOL_KEYS.length; i++) {
      var key = BOOL_KEYS[i];
      out[key] = typeof src[key] === 'boolean' ? src[key] : DEFAULTS[key];
    }
    out.allowlist = cleanAllowlist(src.allowlist);
    out.v = 1;
    return out;
  }

  return {
    DEFAULTS: DEFAULTS,
    BOOL_KEYS: BOOL_KEYS,
    cleanHost: cleanHost,
    hostFromUrl: hostFromUrl,
    isHostAllowlisted: isHostAllowlisted,
    cleanAllowlist: cleanAllowlist,
    cleanSettings: cleanSettings
  };
})();

if (typeof module !== 'undefined' && module.exports) {
  module.exports = LianAdBlock;
}
