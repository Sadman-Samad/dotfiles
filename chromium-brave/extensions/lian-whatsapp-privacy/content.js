// Lian WhatsApp Privacy — content script (runs at document_start).
//
// Security contract:
//  - Never reads message text, contact names, phone numbers, or any
//    WhatsApp localStorage/sessionStorage. It only toggles CSS attributes.
//  - Never sends messages to the page and accepts none; the only channel
//    is chrome.storage.local, re-validated through settings.js.
//  - Never touches the network. No fetch, no beacons, no remote code.
//  - Fail-closed: privacy.css blurs everything until validated settings
//    explicitly turn a category off.
'use strict';

(function () {
  var root = document.documentElement;
  if (!root || root.dataset.lpInstalled === '1') return;
  root.dataset.lpInstalled = '1';

  var ATTR = {
    blurMessages: 'lpMessages',
    blurLastMessagePreview: 'lpPreview',
    blurNames: 'lpNames',
    blurProfilePictures: 'lpAvatars',
    blurImages: 'lpImages',
    blurMediaGallery: 'lpGallery',
    blurEntire: 'lpEntire'
  };

  // Until storage answers, every category attribute stays unset, which
  // privacy.css treats as "blurred". Set the reveal default to hold too.
  root.dataset.lpReveal = 'hold';
  root.dataset.lpAutolock = '0';

  function applySettings(raw) {
    var settings = LianPrivacy.cleanSettings(raw);
    var keys = Object.keys(ATTR);
    for (var i = 0; i < keys.length; i++) {
      // dataset camelCase -> data-lp-messages="1|0"
      root.dataset[ATTR[keys[i]]] = settings[keys[i]] ? '1' : '0';
    }
    root.dataset.lpReveal = settings.revealMode;
    // Validated integer only; setProperty cannot inject CSS syntax.
    root.style.setProperty('--lp-blur', settings.blurIntensity + 'px');
    return settings;
  }

  var current = LianPrivacy.cleanSettings(null);

  chrome.storage.local.get(['settings'], function (result) {
    current = applySettings(result && result.settings);
    schedulePreview();
  });

  // The popup only ever writes storage; this applies its changes live
  // with no runtime messaging surface to abuse.
  chrome.storage.onChanged.addListener(function (changes, area) {
    if (area !== 'local' || !changes.settings) return;
    current = applySettings(changes.settings.newValue);
    schedulePreview();
  });

  function setAutoLock(on) {
    root.dataset.lpAutolock = on ? '1' : '0';
  }

  // Someone walks up while you alt-tabbed away or the window is on a
  // second screen: blur everything, restore your normal settings on return.
  window.addEventListener('blur', function () {
    if (current.autoLockOnBlur) setAutoLock(true);
  });
  window.addEventListener('focus', function () {
    setAutoLock(false);
  });
  document.addEventListener('visibilitychange', function () {
    if (current.autoLockOnBlur) setAutoLock(document.hidden);
  });

  // ---------- Last-message preview (chat list) ----------
  // WhatsApp keeps relocating the preview element, so CSS guesses miss.
  // Find it structurally per row: the longest text leaf that is neither
  // the contact/group name (mirrored in its title attribute) nor the
  // time / unread count. The chat list is virtualised, so re-apply when
  // mutations happen inside the list itself.
  var previewEls = new Set();
  var nameEls = new Set();
  var previewScheduled = false;

  function clearPreview() {
    previewEls.forEach(function (el) {
      el.classList.remove('lp-preview');
    });
    previewEls.clear();
    nameEls.forEach(function (el) {
      el.classList.remove('lp-name');
    });
    nameEls.clear();
  }

  function textLeaves(row) {
    var nodes = row.querySelectorAll('span, div');
    var leaves = [];
    for (var i = 0; i < nodes.length; i++) {
      var el = nodes[i];
      if (el.childElementCount > 0) continue;
      var text = (el.textContent || '').trim();
      if (text.length < 2) continue;
      leaves.push({ el: el, text: text });
    }
    return leaves;
  }

  function isTimeOrCount(text) {
    return /^\d{1,2}:\d{2}/.test(text) || /^\d+$/.test(text);
  }

  // The name is the first line of a chat row: WhatsApp mirrors it in the
  // title attribute; otherwise it is the first real text leaf.
  function findNameLeaf(leaves) {
    var first = null;
    for (var i = 0; i < leaves.length; i++) {
      var leaf = leaves[i];
      if (isTimeOrCount(leaf.text)) continue;
      if (leaf.el.title && leaf.el.title.trim() === leaf.text) return leaf;
      if (!first) first = leaf;
    }
    return first;
  }

  // The preview is the second line: the longest text leaf after the name.
  // Positional matching keeps a short preview ("ok") from being mistaken
  // for the name, and keeps the name from being taken as the preview, so
  // the two settings always act separately.
  function findPreviewLeaf(leaves, nameLeaf) {
    var best = null;
    var nameIndex = nameLeaf ? leaves.indexOf(nameLeaf) : -1;
    for (var i = 0; i < leaves.length; i++) {
      var leaf = leaves[i];
      if (leaf === nameLeaf || i < nameIndex) continue;
      if (isTimeOrCount(leaf.text)) continue;
      if (!best || leaf.text.length > best.text.length) best = leaf;
    }
    return best;
  }

  function applyPreview() {
    var list = document.querySelector('[aria-label="Chat list"]');
    if (!list) return;
    clearPreview();
    var rows = list.querySelectorAll(
      '[role="row"], [role="listitem"], [role="gridcell"]'
    );
    if (!rows.length) rows = list.querySelectorAll(':scope > div > div');
    for (var i = 0; i < rows.length; i++) {
      var leaves = textLeaves(rows[i]);
      if (!leaves.length) continue;
      var nameLeaf = findNameLeaf(leaves);
      var previewLeaf = findPreviewLeaf(leaves, nameLeaf);
      if (
        current.blurLastMessagePreview &&
        previewLeaf &&
        !previewEls.has(previewLeaf.el)
      ) {
        previewLeaf.el.classList.add('lp-preview');
        previewEls.add(previewLeaf.el);
      }
      if (current.blurNames && nameLeaf && !nameEls.has(nameLeaf.el)) {
        nameLeaf.el.classList.add('lp-name');
        nameEls.add(nameLeaf.el);
      }
    }
  }

  function schedulePreview() {
    if (previewScheduled) return;
    previewScheduled = true;
    requestAnimationFrame(function () {
      previewScheduled = false;
      applyPreview();
    });
  }

  var previewObserver = new MutationObserver(function (mutations) {
    for (var i = 0; i < mutations.length; i++) {
      var t = mutations[i].target;
      if (
        t &&
        t.nodeType === 1 &&
        t.closest &&
        t.closest('[aria-label="Chat list"]')
      ) {
        schedulePreview();
        return;
      }
    }
  });
  previewObserver.observe(document.documentElement, {
    childList: true,
    subtree: true
  });
})();
