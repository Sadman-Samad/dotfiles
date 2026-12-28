// Lian WhatsApp Privacy — popup. Reads/writes validated settings only.
// No innerHTML, no network, no tab inspection: the content script picks
// up storage changes on its own.
'use strict';

(function () {
  var BOOL_IDS = LianPrivacy.BOOL_KEYS;
  var intensity = document.getElementById('blurIntensity');
  var intensityValue = document.getElementById('blurIntensityValue');

  function readForm() {
    var settings = {};
    BOOL_IDS.forEach(function (id) {
      settings[id] = document.getElementById(id).checked;
    });
    var reveal = document.querySelector('input[name="revealMode"]:checked');
    settings.revealMode = reveal ? reveal.value : 'hold';
    settings.blurIntensity = LianPrivacy.cleanIntensity(intensity.value);
    settings.v = 2;
    return LianPrivacy.cleanSettings(settings);
  }

  function writeForm(settings) {
    BOOL_IDS.forEach(function (id) {
      document.getElementById(id).checked = settings[id];
    });
    document.querySelectorAll('input[name="revealMode"]').forEach(function (radio) {
      radio.checked = radio.value === settings.revealMode;
    });
    intensity.value = String(settings.blurIntensity);
    intensityValue.textContent = settings.blurIntensity + 'px';
  }

  function save() {
    var settings = readForm();
    intensityValue.textContent = settings.blurIntensity + 'px';
    chrome.storage.local.set({ settings: settings });
  }

  chrome.storage.local.get(['settings'], function (result) {
    writeForm(LianPrivacy.cleanSettings(result && result.settings));
  });
  // Keep the popup in sync when settings change elsewhere.
  chrome.storage.onChanged.addListener(function (changes, area) {
    if (area === 'local' && changes.settings) {
      writeForm(LianPrivacy.cleanSettings(changes.settings.newValue));
    }
  });

  BOOL_IDS.forEach(function (id) {
    document.getElementById(id).addEventListener('change', save);
  });
  document
    .querySelectorAll('input[name="revealMode"]')
    .forEach(function (radio) {
      radio.addEventListener('change', save);
    });
  intensity.addEventListener('input', save);
})();
