'use strict';
let port = null;
<<<<<<< HEAD

function inspectFrame() {
  return Array.from(document.querySelectorAll('video,audio')).map((el, index) => ({
    index,
    playing: !el.paused && !el.ended,
    volume: el.volume,
    muted: el.muted,
    kind: el.tagName,
    position: Number.isFinite(el.currentTime) ? el.currentTime : 0,
    duration: Number.isFinite(el.duration) ? el.duration : 0
  })).filter(s => s.playing || s.position > 0);
}

async function applyAction(index, action, value) {
  const el = document.querySelectorAll('video,audio')[index];
=======
let scanTimer = null;
let scanning = false;

function inspectFrame() {
  const identity = globalThis.__macNexusMediaIdentity ??= {
    elements: new WeakMap(),
    next: crypto.getRandomValues(new Uint32Array(1))[0] * 1048576
  };
  return Array.from(document.querySelectorAll('video,audio')).map((el) => {
    if (!identity.elements.has(el)) identity.elements.set(el, identity.next++);
    return {
      index: identity.elements.get(el),
      playing: !el.paused && !el.ended,
      volume: el.volume,
      muted: el.muted,
      kind: el.tagName,
      position: Number.isFinite(el.currentTime) ? el.currentTime : 0,
      duration: Number.isFinite(el.duration) ? el.duration : 0
    };
  }).filter(s => s.playing || s.position > 0);
}

async function applyAction(index, action, value) {
  const identity = globalThis.__macNexusMediaIdentity;
  if (!identity) return false;
  const el = Array.from(document.querySelectorAll('video,audio')).find(element => identity.elements.get(element) === index);
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
  if (!el) return false;
  if (action === 'toggle') {
    if (el.paused) await el.play(); else el.pause();
  } else if (action === 'pause') {
    el.pause();
  } else if (action === 'volume') {
    el.volume = Math.max(0, Math.min(1, value / 100));
<<<<<<< HEAD
=======
  } else if (action === 'seek' && Number.isFinite(el.duration) && Number.isFinite(value)) {
    el.currentTime = Math.max(0, Math.min(el.duration, value));
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
  } else {
    return false;
  }
  return true;
}

async function collectSessions() {
  const out = [];
  for (const tab of await chrome.tabs.query({})) {
    if (!tab.id || !/^https?:/.test(tab.url || '')) continue;
    let origin = 'Browser';
    try { origin = new URL(tab.url).hostname; } catch {}
    let results;
    try {
      results = await chrome.scripting.executeScript({ target: { tabId: tab.id, allFrames: true }, func: inspectFrame });
    } catch {
<<<<<<< HEAD
      continue;
=======
      try {
        results = await chrome.scripting.executeScript({ target: { tabId: tab.id }, func: inspectFrame });
      } catch {
        continue;
      }
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
    }
    for (const frame of results) {
      for (const s of frame.result || []) {
        out.push({ ...s, tabId: tab.id, frameId: frame.frameId, title: tab.title || origin, origin });
      }
    }
  }
  return out;
}

async function pushToNative() {
<<<<<<< HEAD
  if (!port) return;
  const sessions = await collectSessions();
  try {
    port.postMessage({ v: 1, type: 'sessions', sessions });
  } catch {
    port = null;
=======
  if (!port || scanning) return;
  const connection = port;
  scanning = true;
  try {
    const sessions = await collectSessions();
    if (port === connection) connection.postMessage({ v: 1, type: 'sessions', sessions: sessions.slice(0, 20) });
  } catch {
    // A tab may close during collection. The next scan will refresh the list.
  } finally {
    scanning = false;
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
  }
}

function connectNative() {
  if (port) return;
  try {
    port = chrome.runtime.connectNative('com.macnexus.bridge');
    port.onMessage.addListener(async (msg) => {
      if (!msg || msg.v !== 1) return;
      if (msg.action === 'pauseAll') {
        const list = await collectSessions();
        for (const s of list.filter(x => x.playing)) {
          try { await chrome.scripting.executeScript({ target: { tabId: s.tabId, frameIds: [s.frameId] }, func: applyAction, args: [s.index, 'pause', 0] }); } catch {}
        }
      } else if (typeof msg.tabId === 'number' && typeof msg.frameId === 'number') {
        try {
          await chrome.scripting.executeScript({
            target: { tabId: msg.tabId, frameIds: [msg.frameId] },
            func: applyAction,
<<<<<<< HEAD
            args: [0, msg.action, msg.value ?? 0]
=======
            args: [msg.index ?? 0, msg.action, msg.value ?? 0]
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
          });
        } catch {}
      }
      await pushToNative();
    });
<<<<<<< HEAD
    port.onDisconnect.addListener(() => { port = null; });
=======
    port.onDisconnect.addListener(() => {
      port = null;
      clearInterval(scanTimer);
      scanTimer = null;
    });
    scanTimer = setInterval(pushToNative, 3000);
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
    pushToNative();
  } catch {
    port = null;
  }
}

chrome.runtime.onMessage.addListener((msg, _sender, sendResponse) => {
  if (msg && msg.type === 'connectNative') {
    connectNative();
    sendResponse({ connected: Boolean(port), extensionId: chrome.runtime.id });
    return true;
  }
  if (msg && msg.type === 'pushSessions' && port) {
    pushToNative().then(() => sendResponse({ ok: true }));
    return true;
  }
  return false;
});
