'use strict';
const $ = id => document.getElementById(id);
let sessions = [];
function inspect() {
  return Array.from(document.querySelectorAll('video,audio')).map((el,index)=>({index,playing:!el.paused&&!el.ended,volume:el.volume,muted:el.muted,kind:el.tagName,position:Number.isFinite(el.currentTime)?el.currentTime:0})).filter(s=>s.playing || s.position>0);
}
async function change(index,action,value) {
  const el=document.querySelectorAll('video,audio')[index]; if(!el) return false;
  if(action==='toggle') { if(el.paused) await el.play(); else el.pause(); }
  else if(action==='pause') el.pause();
  else if(action==='volume') el.volume=Math.max(0,Math.min(1,value));
  else return false;
  return true;
}
async function run(s,action,value) {
  try { await chrome.scripting.executeScript({target:{tabId:s.tabId,frameIds:[s.frameId]},func:change,args:[s.index,action,value??0]}); await scan(); }
  catch { $('status').textContent='Media control failed; the website may have changed or denied access.'; }
}
function render() {
  const root=$('sessions'); root.replaceChildren();
  for(const s of sessions) {
    const item=document.createElement('article'); const title=document.createElement('strong'); title.textContent=s.title; item.append(title,document.createElement('br'));
    const details=document.createElement('small'); details.textContent=`${s.kind} · ${s.playing?'Playing':'Paused'} · frame ${s.frameId}`; item.append(details,document.createElement('br'));
    const button=document.createElement('button'); button.textContent=s.playing?'Pause':'Play'; button.onclick=()=>run(s,'toggle'); item.append(button);
    const slider=document.createElement('input'); slider.type='range';slider.min='0';slider.max='1';slider.step='0.05';slider.value=String(s.volume);slider.setAttribute('aria-label','Media volume');slider.onchange=()=>run(s,'volume',Number(slider.value));item.append(slider);root.append(item);
  }
}
let scanning=false;
async function scan() {
  if(scanning)return; scanning=true; $('status').textContent='Scanning permitted tabs…'; const next=[];
  try {
    for(const tab of await chrome.tabs.query({})) {
      if(!tab.id || !/^https?:/.test(tab.url||''))continue;
      let results; try {results=await chrome.scripting.executeScript({target:{tabId:tab.id,allFrames:true},func:inspect});}catch{try{results=await chrome.scripting.executeScript({target:{tabId:tab.id},func:inspect});}catch{continue;}}
      for(const frame of results) for(const s of frame.result||[]) next.push({...s,tabId:tab.id,frameId:frame.frameId,title:tab.title||'Browser tab'});
    }
    sessions=next;render();$('status').textContent=`${sessions.filter(s=>s.playing).length} playing · ${sessions.length} discovered. Limited to permitted HTML media.`;
  }finally{scanning=false;}
}
$('grant').onclick=async()=>{try{const [tab]=await chrome.tabs.query({active:true,currentWindow:true});const u=new URL(tab.url);if(!['http:','https:'].includes(u.protocol))return;await chrome.permissions.request({origins:[`${u.protocol}//${u.hostname}/*`]});await scan();}catch{$('status').textContent='Website permission unavailable.';}};
$('refresh').onclick=scan;
$('pauseAll').onclick=async()=>{for(const s of sessions.filter(s=>s.playing)){try{await chrome.scripting.executeScript({target:{tabId:s.tabId,frameIds:[s.frameId]},func:change,args:[s.index,'pause',0]});}catch{}}await scan();};
$('bridge').onclick=async()=>{
  try {
    const granted = await chrome.permissions.request({permissions:['nativeMessaging']});
    if(!granted){$('status').textContent='Native messaging permission declined.';return;}
    const res = await chrome.runtime.sendMessage({type:'connectNative'});
    await chrome.runtime.sendMessage({type:'pushSessions'});
    $('status').textContent = res && res.connected ? `Synced to Mac Nexus (ID: ${res.extensionId})` : `Extension ID: ${chrome.runtime.id}. Install host in Mac Nexus Media settings.`;
  } catch {
    $('status').textContent='Native bridge unavailable.';
  }
};
scan();
