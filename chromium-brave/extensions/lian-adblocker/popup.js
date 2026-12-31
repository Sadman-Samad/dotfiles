// Lian AdBlocker — popup controller.
// Reads/writes validated chrome.storage.local settings only; no innerHTML,
// no network requests, no page messaging.
'use strict';

(function () {
  var BOOL_IDS = LianAdBlock.BOOL_KEYS;
  var shieldRow = document.getElementById('shieldRow');
  var shieldLabel = document.getElementById('shieldLabel');
  var siteBox = document.getElementById('siteBox');
  var siteHostEl = document.getElementById('siteHost');
  var siteToggle = document.getElementById('siteToggle');
  var siteStatus = document.getElementById('siteStatus');
  var allowlistBox = document.getElementById('allowlistBox');
  var allowlistEl = document.getElementById('allowlist');

  var current = LianAdBlock.cleanSettings(null);
  var activeHost = null;

  function renderAllowlist(list) {
    while (allowlistEl.firstChild) {
      allowlistEl.removeChild(allowlistEl.firstChild);
    }
    allowlistBox.hidden = list.length === 0;
    for (var i = 0; i < list.length; i++) {
      (function (host) {
        var li = document.createElement('li');
        var span = document.createElement('span');
        span.textContent = host;
        var btn = document.createElement('button');
        btn.type = 'button';
        btn.className = 'secondary';
        btn.textContent = 'Resume';
        btn.addEventListener('click', function () {
          var next = current.allowlist.filter(function (h) {
            return h !== host;
          });
          saveSettings(Object.assign({}, current, { allowlist: next }));
        });
        li.appendChild(span);
        li.appendChild(btn);
        allowlistEl.appendChild(li);
      })(list[i]);
    }
  }

  function renderSite() {
    if (!activeHost) {
      siteBox.hidden = true;
      return;
    }
    siteBox.hidden = false;
    siteHostEl.textContent = activeHost;
    var pausedHere = LianAdBlock.isHostAllowlisted(activeHost, current.allowlist);
    siteToggle.textContent = pausedHere ? 'Resume on site' : 'Pause on site';
    siteToggle.className = pausedHere ? '' : 'secondary';
    if (!current.enabled) {
      siteStatus.textContent = 'Global shield is paused.';
    } else if (pausedHere) {
      siteStatus.textContent = 'Paused on this site (reload tab to apply).';
    } else {
      siteStatus.textContent = 'Blocking active on this site.';
    }
  }

  function render(settings) {
    current = LianAdBlock.cleanSettings(settings);
    for (var i = 0; i < BOOL_IDS.length; i++) {
      var id = BOOL_IDS[i];
      document.getElementById(id).checked = current[id];
    }
    shieldRow.className = current.enabled ? 'shield' : 'shield paused';
    shieldLabel.textContent = current.enabled ? 'Shield enabled' : 'Shield paused';
    renderSite();
    renderAllowlist(current.allowlist);
  }

  function saveSettings(raw) {
    var clean = LianAdBlock.cleanSettings(raw);
    render(clean);
    chrome.storage.local.set({ settings: clean });
  }

  for (var i = 0; i < BOOL_IDS.length; i++) {
    (function (id) {
      document.getElementById(id).addEventListener('change', function () {
        var patch = Object.assign({}, current);
        patch[id] = document.getElementById(id).checked;
        saveSettings(patch);
      });
    })(BOOL_IDS[i]);
  }

  siteToggle.addEventListener('click', function () {
    if (!activeHost) return;
    var pausedHere = LianAdBlock.isHostAllowlisted(activeHost, current.allowlist);
    var next;
    if (pausedHere) {
      next = current.allowlist.filter(function (h) {
        return activeHost !== h && !activeHost.endsWith('.' + h);
      });
    } else {
      next = current.allowlist.concat([activeHost]);
    }
    saveSettings(Object.assign({}, current, { allowlist: next }));
  });

  chrome.storage.local.get(['settings'], function (result) {
    render(result && result.settings);
  });

  chrome.storage.onChanged.addListener(function (changes, area) {
    if (area !== 'local' || !changes.settings) return;
    render(changes.settings.newValue);
  });

  if (chrome.tabs && chrome.tabs.query) {
    chrome.tabs.query({ active: true, currentWindow: true }, function (tabs) {
      var tab = tabs && tabs[0];
      activeHost = tab ? LianAdBlock.hostFromUrl(tab.url) : null;
      renderSite();
    });
  }
})();
