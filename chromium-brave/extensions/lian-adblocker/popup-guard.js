// Lian AdBlocker — subframe popup & click-hijack guard.
// Runs in the page's MAIN world at document_start, strictly inside iframes
// (embedded video players and their same-origin embed wrappers — some sites
// proxy the player through a same-origin /embed/ page, which must not opt
// out of the guard). Never touches top-level pages, never reads page
// text/cookies/storage, never touches the network.
'use strict';

(function () {
  if (window.self === window.top) return;

  // Activate in every subframe. Cross-origin frames get the blanket guard;
  // same-origin embed wrappers (player proxied through the top site's own
  // origin) get the narrower cross-origin-only variant below.
  var isCrossOriginFrame = false;
  try {
    void window.top.location.href;
  } catch (_) {
    isCrossOriginFrame = true;
  }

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

  function coversMostOfViewport(el) {
    var r = el.getBoundingClientRect();
    return (
      r.width >= window.innerWidth * 0.5 && r.height >= window.innerHeight * 0.5
    );
  }

  function isHijackAnchor(anchor) {
    var target = (anchor.getAttribute('target') || '').toLowerCase();
    var href = anchor.getAttribute('href') || '';
    if (!isCrossOriginUrl(href)) return false;
    return (
      target === '_blank' ||
      target === '_top' ||
      target === '_parent' ||
      coversMostOfViewport(anchor)
    );
  }

  // 1. Block window.open() popunders inside video iframes. Blanket-block in
  //    cross-origin frames; in same-origin wrappers block only cross-origin
  //    destinations so legitimate same-origin popups keep working.
  var nativeOpen = window.open;
  function guardedOpen(url) {
    if (isActive()) {
      if (isCrossOriginFrame || isCrossOriginUrl(url)) return null;
    }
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
  //    Cross-origin frames keep the blanket rule; same-origin wrappers only
  //    block hijack-shaped anchors (new-tab/top target or frame-covering).
  var nativeAnchorClick = HTMLAnchorElement.prototype.click;
  try {
    HTMLAnchorElement.prototype.click = function () {
      if (isActive()) {
        if (isCrossOriginFrame) {
          var target = (this.getAttribute('target') || '').toLowerCase();
          if (
            target === '_blank' ||
            target === '_top' ||
            target === '_parent' ||
            isCrossOriginUrl(this.getAttribute('href') || '')
          ) {
            return;
          }
        } else if (isHijackAnchor(this)) {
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
      if (anchor && isHijackAnchor(anchor)) {
        e.preventDefault();
        e.stopImmediatePropagation();
        anchor.style.setProperty('pointer-events', 'none', 'important');
        return;
      }

      // Transparent / empty full-player click-shield overlay covering >50% of iframe.
      var cs = getComputedStyle(el);
      var pos = cs.position;
      var zi = parseInt(cs.zIndex, 10) || 0;
      if (pos === 'fixed' || pos === 'absolute') {
        var r = el.getBoundingClientRect();
        var coversMost = coversMostOfViewport(el);
        var coversNearAll =
          r.width >= window.innerWidth * 0.9 &&
          r.height >= window.innerHeight * 0.9;
        var hasText = (el.textContent || '').trim().length > 0;
        var isTransparent =
          parseFloat(cs.opacity) < 0.1 ||
          cs.backgroundColor === 'rgba(0, 0, 0, 0)' ||
          cs.backgroundColor === 'transparent';
        if (
          coversMost &&
          (zi >= 100 || coversNearAll) &&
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

  // 4. Block form submits that navigate the top page (or a new tab) to a
  //    cross-origin ad URL — the form equivalent of a click hijack.
  document.addEventListener(
    'submit',
    function (e) {
      if (!isActive()) return;
      var form = e.target;
      if (!form || form.tagName !== 'FORM') return;
      var target = (form.getAttribute('target') || '').toLowerCase();
      var action = form.getAttribute('action') || '';
      if (
        (target === '_blank' || target === '_top' || target === '_parent') &&
        isCrossOriginUrl(action)
      ) {
        e.preventDefault();
        e.stopImmediatePropagation();
      }
    },
    true
  );
})();
