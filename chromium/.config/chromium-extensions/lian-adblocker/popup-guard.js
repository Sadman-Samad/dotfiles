// Lian AdBlocker — cross-origin subframe popup & click-hijack guard.
// Runs in the page's MAIN world at document_start, strictly inside
// cross-origin iframes (embedded video players). Never touches top-level
// pages, never reads page text/cookies/storage, never touches the network.
'use strict';

(function () {
  if (window.self === window.top) return;

  // Only activate inside cross-origin iframes (same-origin embeds stay untouched).
  var isCrossOrigin = false;
  try {
    void window.top.location.href;
  } catch (_) {
    isCrossOrigin = true;
  }
  if (!isCrossOrigin) return;

  // Skip trusted mainstream video embeds where external links are intentional.
  var host = (location.hostname || '').toLowerCase();
  if (
    host === 'youtube.com' ||
    host.endsWith('.youtube.com') ||
    host === 'youtube-nocookie.com' ||
    host.endsWith('.youtube-nocookie.com') ||
    host === 'vimeo.com' ||
    host.endsWith('.vimeo.com') ||
    host === 'player.vimeo.com'
  ) {
    return;
  }

  var root = document.documentElement;
  if (!root || root.dataset.laPopupGuard === '1') return;
  root.dataset.laPopupGuard = '1';

  function isActive() {
    if (root.dataset.laPaused === '1') return false;
    if (root.dataset.laPopups === '0') return false;
    return true;
  }

  function isCrossOriginUrl(href) {
    if (!href || typeof href !== 'string') return false;
    try {
      var u = new URL(href, location.href);
      if (u.protocol !== 'http:' && u.protocol !== 'https:') return false;
      return u.origin !== location.origin;
    } catch (_) {
      return false;
    }
  }

  // 1. Block window.open() popunders inside cross-origin video iframes.
  var nativeOpen = window.open;
  function guardedOpen() {
    if (isActive()) return null;
    return nativeOpen.apply(window, arguments);
  }
  try {
    Object.defineProperty(window, 'open', {
      configurable: true,
      writable: true,
      value: guardedOpen
    });
  } catch (_) {
    try {
      window.open = guardedOpen;
    } catch (_) {}
  }

  // 2. Block synthetic anchor.click() opening cross-origin / new-tab ad URLs.
  var nativeAnchorClick = HTMLAnchorElement.prototype.click;
  try {
    HTMLAnchorElement.prototype.click = function () {
      if (isActive()) {
        var target = (this.getAttribute('target') || '').toLowerCase();
        var href = this.getAttribute('href') || '';
        if (
          target === '_blank' ||
          target === '_top' ||
          isCrossOriginUrl(href)
        ) {
          return;
        }
      }
      return nativeAnchorClick.apply(this, arguments);
    };
  } catch (_) {}

  // 3. Intercept clicks on cross-origin _blank/_top redirect links or invisible
  //    click-trap overlays layered on top of the video player.
  document.addEventListener(
    'click',
    function (e) {
      if (!isActive()) return;
      var el = e.target;
      if (!el || el.nodeType !== 1) return;

      var anchor = el.closest ? el.closest('a[href]') : null;
      if (anchor) {
        var target = (anchor.getAttribute('target') || '').toLowerCase();
        var href = anchor.getAttribute('href') || '';
        if (
          (target === '_blank' || target === '_top') &&
          isCrossOriginUrl(href)
        ) {
          e.preventDefault();
          e.stopImmediatePropagation();
          anchor.style.setProperty('pointer-events', 'none', 'important');
          return;
        }
      }

      // Transparent / empty full-player click-shield overlay covering >50% of iframe.
      var cs = getComputedStyle(el);
      var pos = cs.position;
      var zi = parseInt(cs.zIndex, 10) || 0;
      if ((pos === 'fixed' || pos === 'absolute') && zi >= 100) {
        var r = el.getBoundingClientRect();
        var coversMost =
          r.width >= window.innerWidth * 0.5 &&
          r.height >= window.innerHeight * 0.5;
        var hasText = (el.textContent || '').trim().length > 0;
        var isTransparent =
          parseFloat(cs.opacity) === 0 ||
          cs.backgroundColor === 'rgba(0, 0, 0, 0)' ||
          cs.backgroundColor === 'transparent';
        if (
          coversMost &&
          !hasText &&
          isTransparent &&
          el.tagName !== 'VIDEO' &&
          !el.querySelector('video') &&
          !(el.className && String(el.className).indexOf('play-button') !== -1)
        ) {
          e.preventDefault();
          e.stopImmediatePropagation();
          el.style.setProperty('display', 'none', 'important');
        }
      }
    },
    true
  );
})();
