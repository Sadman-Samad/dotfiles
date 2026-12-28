// Lian AdBlocker — MV3 service worker.
// Syncs validated chrome.storage.local settings into browser-native
// declarativeNetRequest static rulesets and dynamic per-site allowlist rules.
// Zero network access, zero page-message surface, zero telemetry.
'use strict';

importScripts('settings.js');

var RULESET_MAP = [
  { id: 'ads', key: 'blockAds' },
  { id: 'trackers', key: 'blockTrackers' },
  { id: 'annoyances', key: 'blockAnnoyances' },
  { id: 'url_clean', key: 'stripTrackingParams' }
];

var ALLOWLIST_RULE_BASE = 100000;

function syncRules(raw) {
  var settings = LianAdBlock.cleanSettings(raw);
  var enableIds = [];
  var disableIds = [];

  for (var i = 0; i < RULESET_MAP.length; i++) {
    var item = RULESET_MAP[i];
    if (settings.enabled && settings[item.key]) {
      enableIds.push(item.id);
    } else {
      disableIds.push(item.id);
    }
  }

  chrome.declarativeNetRequest.updateEnabledRulesets({
    enableRulesetIds: enableIds,
    disableRulesetIds: disableIds
  });

  if (chrome.declarativeNetRequest.setExtensionActionOptions) {
    chrome.declarativeNetRequest.setExtensionActionOptions({
      displayActionCountAsBadgeText: settings.enabled && settings.showBadge
    });
  }

  chrome.action.setBadgeBackgroundColor({
    color: settings.enabled ? '#075e54' : '#6b7280'
  });

  chrome.declarativeNetRequest.getDynamicRules(function (existing) {
    var removeIds = [];
    for (var j = 0; j < existing.length; j++) {
      removeIds.push(existing[j].id);
    }

    var addRules = [];
    if (settings.enabled && settings.allowlist.length > 0) {
      // One high-priority allowAllRequests rule per allowlisted site (plus
      // an initiatorDomains allow rule for third-party subresources loaded
      // on that site).
      for (var k = 0; k < settings.allowlist.length; k++) {
        var domain = settings.allowlist[k];
        var baseId = ALLOWLIST_RULE_BASE + k * 2;
        addRules.push({
          id: baseId,
          priority: 100,
          action: { type: 'allowAllRequests' },
          condition: {
            requestDomains: [domain],
            resourceTypes: ['main_frame', 'sub_frame']
          }
        });
        addRules.push({
          id: baseId + 1,
          priority: 100,
          action: { type: 'allow' },
          condition: {
            initiatorDomains: [domain]
          }
        });
      }
    }

    chrome.declarativeNetRequest.updateDynamicRules({
      removeRuleIds: removeIds,
      addRules: addRules
    });
  });
}

function loadAndSync() {
  chrome.storage.local.get(['settings'], function (result) {
    var stored = result && result.settings;
    var clean = LianAdBlock.cleanSettings(stored);
    if (!stored) {
      chrome.storage.local.set({ settings: clean });
    }
    syncRules(clean);
  });
}

chrome.runtime.onInstalled.addListener(loadAndSync);
chrome.runtime.onStartup.addListener(loadAndSync);

chrome.storage.onChanged.addListener(function (changes, area) {
  if (area !== 'local' || !changes.settings) return;
  syncRules(changes.settings.newValue);
});
