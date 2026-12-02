'use strict';
let port = null;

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
  if (!el) return false;
  if (action === 'toggle') {
    if (el.paused) await el.play(); else el.pause();
  } else if (action === 'pause') {
    el.pause();
  } else if (action === 'volume') {
    el.volume = Math.max(0, Math.min(1, value / 100));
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
      continue;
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
  if (!port) return;
  const sessions = await collectSessions();
  try {
    port.postMessage({ v: 1, type: 'sessions', sessions });
  } catch {
    port = null;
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
            args: [0, msg.action, msg.value ?? 0]
          });
        } catch {}
      }
      await pushToNative();
    });
    port.onDisconnect.addListener(() => { port = null; });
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
