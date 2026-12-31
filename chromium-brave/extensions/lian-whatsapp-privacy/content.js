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

  // ---------- Last-message preview & name (chat list) ----------
  // Locate the contact/group name on Line 1 and blur the ENTIRE Line 2
  // preview container per chat row (so emojis, 1-char messages, group
  // sender prefixes, drafts, media/voice/call labels, and chats dated
  // "Yesterday"/weekdays are never missed or partially revealed).
  var previewEls = new Set();
  var nameEls = new Set();
  var previewScheduled = false;
  var listSeen = false;

  var SIDEBAR_SELECTOR =
    '#pane-side, [aria-label="Chat list"], [aria-label="Archived"], [aria-label="Search results."]';
  var LIST_SELECTORS =
    '[aria-label="Chat list"], [aria-label="Search results."], [aria-label="Archived"], #pane-side [role="grid"], #pane-side [role="list"]';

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

  function isTimeOrDateOrCount(text) {
    if (!text) return false;
    var t = text.trim();
    if (!t) return true;
    if (/^\d{1,2}:\d{2}(\s*[ap]\.?m\.?)?$/i.test(t)) return true;
    if (/^\d+\+?$/.test(t)) return true;
    if (/^\d{1,4}[\/.\-]\d{1,2}[\/.\-]\d{1,4}$/.test(t)) return true;
    if (
      /^(yesterday|today|monday|tuesday|wednesday|thursday|friday|saturday|sunday|mon|tue|wed|thu|fri|sat|sun)$/i.test(
        t
      )
    ) {
      return true;
    }
    return false;
  }

  function isAvatarImg(img) {
    return (
      img.tagName === 'IMG' &&
      img.getAttribute('draggable') === 'false' &&
      img.getAttribute('crossorigin') !== 'anonymous' &&
      !img.classList.contains('emoji') &&
      !img.getAttribute('data-plain-text')
    );
  }

  function hasAvatar(el) {
    var imgs = el.querySelectorAll('img');
    for (var i = 0; i < imgs.length; i++) {
      if (isAvatarImg(imgs[i])) return true;
    }
    return false;
  }

  function hasAnyContent(el) {
    if (!el) return false;
    if ((el.textContent || '').trim().length > 0) return true;
    return !!el.querySelector('img, svg');
  }

  function findNameEl(row) {
    var col2 = row.querySelector('[role="gridcell"][aria-colindex="2"]');
    if (col2) return col2;

    var titled = row.querySelectorAll('span[title]');
    for (var i = 0; i < titled.length; i++) {
      var t = (titled[i].getAttribute('title') || titled[i].textContent || '').trim();
      if (t && !isTimeOrDateOrCount(t)) return titled[i];
    }

    var nodes = row.querySelectorAll('span, div');
    for (var j = 0; j < nodes.length; j++) {
      var el = nodes[j];
      if (el.childElementCount > 0) continue;
      var txt = (el.textContent || '').trim();
      if (txt && !isTimeOrDateOrCount(txt)) return el;
    }
    return null;
  }

  // Walk up from nameEl inside row to find the container whose sibling(s)
  // sit vertically below nameEl (handles both stacked Line 1/Line 2 flex
  // layouts, flat CSS Grid rows, and 3-line Community rows).
  function findPreviewContainers(row, nameEl) {
    var results = [];

    if (nameEl) {
      var node = nameEl;
      while (node && node !== row && node.parentElement) {
        var parent = node.parentElement;
        if (hasAvatar(parent)) break;
        var r1 = node.getBoundingClientRect();
        var sib = node.nextElementSibling;
        while (sib) {
          if (!sib.contains(nameEl) && !nameEl.contains(sib) && !hasAvatar(sib)) {
            var isBelow = false;
            var r2 = sib.getBoundingClientRect();
            if (r1.height > 0 && r2.height > 0) {
              // Preview sits vertically below the name row, whereas the
              // timestamp sits on the same horizontal band as the name.
              isBelow = r2.top >= r1.top + Math.min(10, r1.height * 0.45);
            } else {
              // Fallback when layout geometry is unavailable (e.g. offscreen):
              var sibTxt = (sib.textContent || '').trim();
              isBelow =
                !isTimeOrDateOrCount(sibTxt) ||
                !!sib.querySelector('[role="gridcell"][aria-colindex="1"], img, svg');
            }
            if (isBelow) results.push(sib);
          }
          sib = sib.nextElementSibling;
        }
        if (results.length) return results;
        node = parent;
      }
    }

    // Gridcell fallback: WhatsApp's preview row often wraps [aria-colindex="1"].
    var col1 = row.querySelector('[role="gridcell"][aria-colindex="1"]');
    if (col1) {
      var p = col1.parentElement;
      if (
        p &&
        p !== row &&
        row.contains(p) &&
        (!nameEl || (!p.contains(nameEl) && !nameEl.contains(p))) &&
        !hasAvatar(p)
      ) {
        return [p];
      }
      if (!nameEl || (!col1.contains(nameEl) && !nameEl.contains(col1))) {
        return [col1];
      }
    }

    // Last-resort fallback: blur every preview element/leaf/emoji after nameEl
    // (including 1-char text and inline emojis, never just one single leaf).
    var candidates = row.querySelectorAll('span[title], span, div, img');
    var seenName = !nameEl;
    for (var i = 0; i < candidates.length; i++) {
      var el = candidates[i];
      if (el === nameEl || (nameEl && nameEl.contains(el))) {
        seenName = true;
        continue;
      }
      if (!seenName) continue;
      if (nameEl && el.contains(nameEl)) continue;
      if (el.tagName === 'IMG') {
        if (!isAvatarImg(el)) results.push(el);
        continue;
      }
      if (el.childElementCount > 0) continue;
      var txt = (el.textContent || '').trim();
      if (txt && !isTimeOrDateOrCount(txt)) results.push(el);
    }
    return results;
  }

  function collectRows() {
    var lists = document.querySelectorAll(LIST_SELECTORS);
    var rowSet = new Set();
    for (var l = 0; l < lists.length; l++) {
      var list = lists[l];
      var rows = list.querySelectorAll('[role="listitem"]');
      if (!rows.length) rows = list.querySelectorAll('[role="row"]');
      if (!rows.length) rows = list.querySelectorAll(':scope > div > div');
      for (var r = 0; r < rows.length; r++) {
        rowSet.add(rows[r]);
      }
    }
    return Array.from(rowSet);
  }

  function applyPreview() {
    var rows = collectRows();
    if (!rows.length) {
      if (document.querySelector(SIDEBAR_SELECTOR)) {
        listSeen = true;
      }
      return;
    }
    listSeen = true;
    clearPreview();

    for (var i = 0; i < rows.length; i++) {
      var row = rows[i];
      var nameEl = findNameEl(row);
      var previews = findPreviewContainers(row, nameEl);

      if (current.blurLastMessagePreview) {
        for (var p = 0; p < previews.length; p++) {
          var pel = previews[p];
          if (
            pel &&
            hasAnyContent(pel) &&
            !previewEls.has(pel) &&
            (!nameEl || (!pel.contains(nameEl) && !nameEl.contains(pel)))
          ) {
            pel.classList.add('lp-preview');
            previewEls.add(pel);
          }
        }
      }

      if (current.blurNames && nameEl && !nameEls.has(nameEl)) {
        nameEl.classList.add('lp-name');
        nameEls.add(nameEl);
      }
    }

    root.dataset.lpListReady = '1';
  }

  function schedulePreview() {
    if (previewScheduled) return;
    previewScheduled = true;
    Promise.resolve().then(function () {
      previewScheduled = false;
      applyPreview();
    });
  }

  document.addEventListener('DOMContentLoaded', schedulePreview);
  window.addEventListener('focus', schedulePreview);

  function isInSidebar(node) {
    if (!node) return false;
    var el = node.nodeType === 1 ? node : node.parentElement;
    if (!el || !el.closest) return false;
    return !!el.closest(SIDEBAR_SELECTOR);
  }

  var previewObserver = new MutationObserver(function (mutations) {
    if (!listSeen) {
      if (document.querySelector(SIDEBAR_SELECTOR)) {
        schedulePreview();
      }
      return;
    }
    for (var i = 0; i < mutations.length; i++) {
      if (isInSidebar(mutations[i].target)) {
        schedulePreview();
        return;
      }
    }
  });
  previewObserver.observe(document.documentElement, {
    childList: true,
    subtree: true,
    characterData: true
  });

  // Virtualised chat lists recycle rows during scroll; re-tag smoothly.
  document.addEventListener(
    'scroll',
    function (e) {
      if (isInSidebar(e.target)) schedulePreview();
    },
    true
  );
})();
