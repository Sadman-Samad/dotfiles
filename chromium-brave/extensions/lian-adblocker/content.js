// Lian AdBlocker — cosmetic content script (runs at document_start).
//
// Security contract:
//  - Never reads page text, form inputs, cookies, or page storage.
//  - Never makes network requests or accepts page messages.
//  - Only reads validated chrome.storage.local settings and toggles data-la-*
//    attributes on <html>; cosmetic.css does all hiding via pure CSS.
'use strict';

(function () {
  var root = document.documentElement;
  if (!root || root.dataset.laInstalled === '1') return;
  root.dataset.laInstalled = '1';

  var host = LianAdBlock.cleanHost(location.hostname);
  var refHost = LianAdBlock.hostFromUrl(document.referrer);

  function applySettings(raw) {
    var settings = LianAdBlock.cleanSettings(raw);
    var paused =
      !settings.enabled ||
      (host !== null && LianAdBlock.isHostAllowlisted(host, settings.allowlist)) ||
      (refHost !== null && LianAdBlock.isHostAllowlisted(refHost, settings.allowlist));

    root.dataset.laPaused = paused ? '1' : '0';
    root.dataset.laCosmetic = !paused && settings.hideCosmetic ? '1' : '0';
    root.dataset.laAnnoyances = !paused && settings.blockAnnoyances ? '1' : '0';
    root.dataset.laPopups = !paused && settings.blockPopups ? '1' : '0';
  }

  chrome.storage.local.get(['settings'], function (result) {
    applySettings(result && result.settings);
  });

  chrome.storage.onChanged.addListener(function (changes, area) {
    if (area !== 'local' || !changes.settings) return;
    applySettings(changes.settings.newValue);
  });
})();
