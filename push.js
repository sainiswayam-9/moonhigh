(()=>{
const pub='BN5Jld7dBy0IDFB0E3Iv4C3Aje1ba5h6JwCqwzfn76exdv5jG8PZK9wqUa2B5IP0wtbcHxCBgEfBLFxCukQbI2E',storage='mh.push',enabled=()=>localStorage.getItem(storage)
const ios=/iPhone|iPad|iPod/.test(navigator.userAgent)||navigator.platform==='MacIntel'&&navigator.maxTouchPoints>1
const install=ios&&!navigator.standalone&&!matchMedia('(display-mode: standalone)').matches
const supported=!install&&'serviceWorker'in navigator&&'PushManager'in window&&'Notification'in window
const ready=supported?navigator.serviceWorker.register('/sw.js').then(()=>navigator.serviceWorker.ready).catch(()=>null):null
let status=enabled()?'Checking schedule…':'Off',chain=Promise.resolve()
function report(msg){status=msg;if($('#pushState'))$('#pushState').textContent=msg}
function schedule(){
 const items=[]
 for(const t of db.tasks){
  if(!t.at||(!t.daily&&((t.done||[]).includes(t.date)||t.date<today())))continue
  items.push({date:t.date,time:t.at,daily:!!t.daily,omit:[...t.done,...t.skip].filter(d=>d>=today()),body:[db.name,db.private?'Task reminder':t.message||t.title].filter(Boolean).join(', ').slice(0,240)})
 }
 if(db.evening)items.push({date:today(),time:db.evening,daily:true,omit:[],body:[db.name,'Time to journal'].filter(Boolean).join(', ')})
 return items
}
async function request(action){
 const reg=await ready
 if(!reg)throw Error('Open Moonhigh from the Home Screen and try again.')
 const key=enabled()
 if(!key)return
 const sub=await reg.pushManager.getSubscription()
 if(!sub&&action!=='off')throw Error('Enable push again in Settings.')
 const r=await fetch('/api/reminders',{method:'POST',headers:{'Content-Type':'application/json','X-Moonhigh':'1'},body:JSON.stringify({key,action,sub,items:action==='off'?[]:schedule(),zone:Intl.DateTimeFormat().resolvedOptions().timeZone})})
 if(!r.ok)throw Error((await r.json()).message||'Retry sync')
 if(action==='off'){localStorage.removeItem(storage);await sub?.unsubscribe()}
 report(action==='off'?'Off':action==='test'?'Test scheduled. Close Moonhigh now.':'On · Schedule synced')
 controls()
}
function run(action){
 report('Syncing…')
 chain=chain.then(()=>request(action)).catch(e=>{report(e.message);toast('Push not synced · Retry in Settings');controls()})
 return chain
}
window.syncAlerts=()=>{if(enabled())run('sync')}
function controls(){
 if(!$('#pushOn'))return
 $('#pushOn').textContent=enabled()?'Reconnect & sync':'Enable iPhone notifications'
 $('#pushTest').hidden=$('#pushOff').hidden=!enabled()
}
const settings=$('#settings').onclick
$('#settings').onclick=()=>{
 settings()
 const section=document.createElement('section')
 section.style='margin:14px 0;padding:13px;border-radius:18px;background:#ffffff0d;line-height:1.4'
 section.innerHTML='<b>Lock screen reminders</b><p class=sub></p>'
 form.querySelector('h2').parentElement.after(section)
 if(!supported){
 section.querySelector('p').textContent=install?'Safari → Share → Add to Home Screen. Open that icon, then Settings → Enable iPhone notifications. Check your tasks there first, as Safari data may be separate.':'Web Push unavailable in this browser.'
 return
 }
 section.querySelector('p').textContent='Enable to save reminder times, notification text, time zone and this device’s push subscription on Moonhigh’s server. Private previews hide task text. Save edits before testing.'
 section.insertAdjacentHTML('beforeend','<p id=pushState role=status style="color:#a7f6e7"></p><button type=button class=primary id=pushOn></button> <button type=button id=pushTest>Test push · 20s</button> <button type=button id=pushOff>Disable & erase schedule</button>')
 report(status);controls()
 $('#pushOn').onclick=async()=>{
 try{
 const permission=await Notification.requestPermission()
 if(permission!=='granted')return report('Allow Moonhigh notifications in device settings.')
 const reg=await ready
 if(!reg)return report('Reload and try again.')
 await reg.pushManager.subscribe({userVisibleOnly:true,applicationServerKey:Uint8Array.from(atob(pub.replace(/-/g,'+').replace(/_/g,'/')+'='),c=>c.charCodeAt(0))})
 if(!enabled())localStorage.setItem(storage,crypto.randomUUID())
 await run('sync')
 }catch(e){report('Could not subscribe. '+e.message)}
 }
 $('#pushTest').onclick=()=>run('test')
 $('#pushOff').onclick=()=>run('off')
}
window.addEventListener('online',window.syncAlerts)
if(supported)window.syncAlerts()
})()
