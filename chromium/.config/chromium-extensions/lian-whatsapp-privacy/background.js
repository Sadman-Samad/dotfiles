// Lian WhatsApp Privacy — service worker.
// Intentionally tiny: seeds validated defaults on install, and handles a
// future toggle-lock command by writing storage. No network, no tabs
// access, no message passing to pages.
'use strict';

importScripts('settings.js');

chrome.runtime.onInstalled.addListener(function () {
  chrome.storage.local.get(['settings'], function (result) {
    if (!result || !result.settings) {
      chrome.storage.local.set({
        settings: LianPrivacy.cleanSettings(null)
      });
    }
  });
});

chrome.commands.onCommand.addListener(function (command) {
  if (command !== 'toggle-lock') return;
  chrome.storage.local.get(['settings'], function (result) {
    var settings = LianPrivacy.cleanSettings(result && result.settings);
    settings.blurEntire = !settings.blurEntire;
    chrome.storage.local.set({ settings: settings });
  });
});
