(()=>{
const main=$('main'), nav=$('nav'),settings=$('#settings'),header=$('header')
const icon=d=>'<svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="'+d+'"/></svg>'
const style=document.createElement('style')
style.textContent=`
header{justify-content:flex-start;gap:12px}
#menuBtn,#dismissMenu{display:grid;place-items:center;width:42px;height:42px;background:#ffffff0e;border:1px solid #ffffff23;border-radius:15px;color:#e9ddff;padding:0}
main.home :is(.heading,#list,#folders,#search,#bridge),main:not(.home) #weather,main.notes :is(#week,#hero){display:none!important}
main.home #weather{margin-top:18px}
#drawer{position:fixed;inset:0 auto 0 0;margin:0;width:min(81vw,325px);max-width:none;height:100dvh;max-height:none;box-sizing:border-box;padding:max(28px,env(safe-area-inset-top)) 18px 24px;border:0;border-right:1px solid #ffffff34;border-radius:0 29px 29px 0;background:radial-gradient(ellipse at top left,#8454bd58,transparent 54%),linear-gradient(155deg,#282044d9,#10152bec);backdrop-filter:blur(28px) saturate(155%);-webkit-backdrop-filter:blur(28px) saturate(155%);box-shadow:14px 0 64px #03041c59;color:white;overscroll-behavior:contain}
#drawer::backdrop{background:#05052163}
body:has(#drawer[open]){overflow:hidden}
#drawer nav{display:grid;gap:7px;position:static;background:none;padding:0;margin:30px 0 0;box-shadow:none;border:0;backdrop-filter:none}
#drawer nav button{display:flex;gap:16px;align-items:center;padding:15px 17px;width:100%;font:500 17px/1.3 system-ui;border-radius:17px;background:transparent;color:#f1edff;box-shadow:none}
#drawer nav button svg{color:#c7b5ff}
#drawer nav button[aria-current]{background:linear-gradient(105deg,#ffc6e6,#b8acff);color:#211737;font-weight:650;box-shadow:inset 0 1px 1px #fff9}
#drawer nav button[aria-current] svg{color:inherit}
#drawer #settings{margin-top:14px;border-top:1px solid #ffffff24;border-radius:0}
#drawer nav button:active{background:#ffffff20}
#drawer .word{font:600 27px Georgia;letter-spacing:-1px}
#drawer .word em{color:#ffc3e4;font-weight:400}
@media(prefers-reduced-motion:no-preference){#drawer[open]{animation:slideIn .23s ease-out}@keyframes slideIn{from{transform:translateX(-100%)}}}
`
document.head.append(style)
header.insertAdjacentHTML('afterbegin','<button id=menuBtn aria-label="Open menu" aria-controls="drawer" aria-expanded="false">'+icon('M3 5h18M3 12h13M3 19h18')+'</button>')
const trigger=$('#menuBtn'),drawer=document.createElement('dialog')
drawer.id='drawer';drawer.setAttribute('aria-label','Moonhigh menu')
drawer.innerHTML='<div class=row><span class=word>Moon<em>high</em></span><button id=dismissMenu aria-label="Close menu">'+icon('M6 6l12 12M6 18L18 6')+'</button></div>'
document.body.append(drawer);drawer.append(nav)
nav.insertAdjacentHTML('afterbegin','<button id=home>Main page</button>')
nav.insertAdjacentHTML('beforeend','<button id=reminders>Reminders</button>')
const holder=settings.parentNode;nav.append(settings);holder.remove();settings.append('Settings')
const paths=['M3 10l9-7 9 7v11h-6v-8H9v8H3Z','M9 4H4v16h16V9M9 10l4 4 8-10','M12 6Q7 3 2 5v14q5-2 10 1 5-3 10-1V5q-5-2-10 1v14','M4 3h16v12l-6 6H4ZM14 21v-6h6M8 8h8M8 12h4','M4 17h16l-2-4V9a6 6 0 0 0-12 0v4ZM10 20q2 3 4 0']
paths.forEach((d,i)=>nav.children[i].insertAdjacentHTML('afterbegin',icon(d)))
style.textContent+=`
main header #brand svg{background:none;border:none;border-radius:0;padding:0;filter:drop-shadow(0 0 9px #c98bff55)}
main header #brand{gap:10px}main header{gap:12px}
#homeExtras{display:none}
main.home{display:flex;flex-direction:column;min-height:100svh;padding-bottom:max(23px,env(safe-area-inset-bottom));gap:clamp(12px,2.3svh,26px);justify-content:space-between}
main.home header,main.home #weather,main.home #week{margin:0}
main.home #hero{display:flex;align-items:flex-start;justify-content:center;flex-direction:column;min-height:clamp(176px,26svh,292px);padding:clamp(16px,5vw,32px)}
main.home #day{font-size:clamp(36px,11vw,62px);margin:8px 0 20px}
main.home #count{font-size:14px}
main.home #week button{padding-block:clamp(10px,1.6svh,18px)}
main.home #weather:before{left:-16px}main.home #weather{padding:0 4px;min-height:clamp(78px,11svh,114px)}
main.home #homeExtras{display:grid;gap:clamp(16px,2.8svh,30px)}
#horizon{display:flex;position:relative;isolation:isolate;align-items:flex-start;justify-content:center;flex-direction:column;overflow:hidden;text-align:left;padding:20px;min-height:clamp(104px,15svh,150px);border-radius:25px;border:1px solid #ffddf933;background:linear-gradient(112deg,#342254dd,#59356c99 56%,#ff9d9a66);box-shadow:inset 0 1px #fff2}
#horizon>svg{position:absolute;width:100%;height:100%;inset:0;z-index:-1}
#horizon small{display:flex;gap:7px;align-items:center;color:#ffd2ed;font-size:11px;letter-spacing:1.6px;font-weight:650}
#horizon small svg{width:16px;height:16px}
#horizon b{font-size:clamp(17px,4.7vw,23px);margin-top:9px;max-width:72%;overflow:hidden;white-space:nowrap;text-overflow:ellipsis;color:white}
#horizon span{color:#e5deff;font-size:13px;margin-top:3px}
#fast{display:grid;grid-template-columns:repeat(3,1fr);gap:9px}
#fast button{display:grid;place-items:center;gap:10px;background:linear-gradient(150deg,#ffffff15,#ffffff05);border-radius:22px;border:1px solid #ffffff20;padding:clamp(13px,2svh,22px) 2px;font-size:14px;font-weight:550}
#fast button svg{color:#94f2eb}
#fast button:nth-child(2) svg{color:#ffb8da}
#fast button:last-child svg{color:#c8b1ff}
#fast button:active,#horizon:active{background-color:#fff2}
@media(max-height:720px){main.home{gap:10px}main.home #hero{min-height:156px}main.home #day{margin:3px 0 9px}#horizon{padding:14px}}
`
const extras=document.createElement('section')
extras.id='homeExtras'
extras.innerHTML=`<button id="horizon"><svg aria-hidden="true" viewBox="0 0 360 128" preserveAspectRatio="xMaxYMid slice">
<defs>
<radialGradient id="sunrise"><stop stop-color="#ffe0ac"/><stop offset=".42" stop-color="#ff939b" stop-opacity=".65"/><stop offset="1" stop-color="#ff899f" stop-opacity="0"/></radialGradient>
<linearGradient id="mist"><stop stop-color="#34234e"/><stop offset="1" stop-color="#34234e" stop-opacity="0"/></linearGradient>
</defs>
<circle cx="293" cy="61" r="100" fill="url(#sunrise)"/><circle cx="293" cy="61" r="21" fill="#ffe8bd"/>
<path d="M80 110L196 58 220 68 246 57 292 80 345 46 380 51V150H80" fill="#986097"/>
<path d="M60 138L160 71 204 98 258 71 305 89 370 57V148" fill="#684987"/>
<path d="M120 144L216 92 272 109 321 79 376 101V148" fill="#433561"/>
<path d="M100 140Q222 100 256 118T370 90V140" fill="#252142"/>
<path d="M238 22v10m-5-5h10M331 29v6m-3-3h6" stroke="#ffe5ee" stroke-linecap="round"/>
<path fill="url(#mist)" d="M0 0H265V128H0z"/></svg>
<small>${icon(paths[4])} <i style="font-style:normal" id="nextLabel"></i></small><b id="nextTitle"></b><span id="nextTime"></span></button>
<div id="fast"><button id="quickTask">${icon('M12 4v16M4 12h16')}Add task</button><button id="quickJournal">${icon(paths[2])}Journal</button><button id="quickNote">${icon(paths[3])}Notes</button></div>`
main.append(extras)
$('#quickTask').onclick=()=>{tab('tasks');edit()}
$('#quickJournal').onclick=()=>tab('journal')
$('#quickNote').onclick=()=>tab('files')
$('#horizon').onclick=()=>$('#reminders').click()
function refreshHome(){
 const now=new Date(),date=today(),hh=now.toTimeString().slice(0,5)
 const upcoming=[]
 for(const t of db.tasks){
  if(!t.at)continue
  let d=t.date
  if(t.daily){
   if(d<date)d=date
   if(d===date&&t.at<=hh)d=offset(d,1)
   while(t.done.includes(d)||t.skip.includes(d))d=offset(d,1)
  }
  if(d<date||d===date&&t.at<=hh||t.done.includes(d)||t.skip.includes(d))continue
  upcoming.push({d,at:t.at,title:db.private?'Task reminder':t.title})
 }
 if(db.evening)upcoming.push({d:db.evening<=hh?offset(date,1):date,at:db.evening,title:'Time to journal'})
 const n=upcoming.sort((a,b)=>(a.d+a.at).localeCompare(b.d+b.at))[0]
 $('#nextLabel').textContent=n?'UP NEXT':'REMINDERS'
 $('#nextTitle').textContent=n?n.title:'No reminders yet'
 $('#nextTime').textContent=n?((n.d===date?'Today':n.d===offset(date,1)?'Tomorrow':fmt(day(n.d),{month:'short',day:'numeric'}))+' · '+new Date(n.d+'T'+n.at).toLocaleTimeString([],{hour:'numeric',minute:'2-digit'})):'Set a reminder  →'
}
new MutationObserver(refreshHome).observe($('#count'),{childList:true})
setInterval(refreshHome,30000)
document.addEventListener('visibilitychange',refreshHome)
refreshHome()

let page='home'
style.textContent+=`\nbody:has(main:is(.home,.taskview)){background:radial-gradient(ellipse at 90% 0%,#201940,transparent 50%),linear-gradient(155deg,#090c1b,#070813 72%,#100c22);background-attachment:fixed}
main:is(.home,.taskview) #hero{background:radial-gradient(ellipse at 85% 112%,#ae508d88,transparent 41%),radial-gradient(ellipse at 83% 22%,#403e89,transparent 53%),linear-gradient(120deg,#10152e,#201937);border:1px solid #c8c4ff36;box-shadow:inset 0 1px #eceaff1c,0 16px 44px #02031266}
main:is(.home,.taskview) #day{font:italic clamp(36px,10vw,52px)/1.1 Georgia;color:#fff5fe;letter-spacing:-1.4px;margin:8px 0 14px}
main:is(.home,.taskview) #count{color:#e7e2ff;font-weight:500}
main:is(.home,.taskview) progress{appearance:none;height:7px;background:#ffffff19;box-shadow:0 0 14px #ad82ff25}
main:is(.home,.taskview) progress::-webkit-progress-bar{background:transparent}
main:is(.home,.taskview) progress::-webkit-progress-value{background:linear-gradient(90deg,#9de6f4,#bdabff,#ffaacf);border-radius:8px}
main:is(.home,.taskview) #week{background:#15152abb;border:1px solid #b6baff20;border-radius:22px;padding:5px 2px}
main:is(.home,.taskview) #week .chosen{background:linear-gradient(160deg,#ffcee4,#c0a4fa);box-shadow:0 3px 15px #db89eb38}
main.home #horizon{background:linear-gradient(115deg,#15152e,#302344 72%,#643954)}
main.home #fast button{background:linear-gradient(140deg,#22203e,#111326);border-color:#e7dcff24}
main.home #quickTask,main.taskview #add{background:linear-gradient(120deg,#ffd0e4,#bda9fa);color:#251934;box-shadow:0 5px 22px #ba80f225;font-weight:700}
main.home #quickTask svg{color:#482954}
main.taskview #add{min-height:44px;padding:11px 19px;border-radius:17px}
main.taskview #title{font:italic 32px Georgia;color:#f5eaff}
#taskScope{display:none}
main.taskview #taskScope:not([hidden]){display:inline-flex;background:#141528;padding:4px;border-radius:17px;border:1px solid #ffffff16;gap:4px}
#taskScope button{min-height:38px;padding:7px 17px;font-size:14px;color:#cbc6de;border-radius:13px}
#taskScope [aria-pressed=true]{background:#393151;color:#ffe0f1}
.taskview #list .sub{font-size:12px;letter-spacing:1.4px;text-transform:uppercase;color:#c3b9e4;margin:22px 4px 9px}
.taskview #list .line{background:linear-gradient(105deg,#1e203a,#131426);border:1px solid #c6b8fa24;border-radius:19px;margin:9px 0;min-height:64px;box-shadow:inset 0 1px #ffffff08,0 5px 16px #02041233}
.taskview .tick{min-width:44px;min-height:44px}
.taskview .tick span{border-radius:50%;border-color:#e2b3eb}
.taskview .tick.done span{border-color:#90dece}
.taskview #list .line:has(.done){background:#111323;border-color:#ffffff10}
.taskview .done+.edit{color:#a7a6bf}
.taskview .edit small{color:#ffc2dd}
.taskview #list .empty{background:radial-gradient(ellipse at top,#39315b66,transparent),#111323;border:1px dashed #cabaff38;text-align:center;padding:28px 16px}
.taskview.pendingOnly #list .line:has(.done),.taskview.pendingOnly #list .groupDone{display:none}
.taskview.pendingOnly #list.allDone:after{content:'All caught up for this day';display:block;text-align:center;color:#a1e6dd;padding:24px}`
const scope=document.createElement('div')
scope.id='taskScope'
scope.innerHTML='<button type="button" aria-pressed="true">All</button><button type="button" aria-pressed="false">Pending</button>'
const [every,pending]=scope.children
const taskList=$('#list')
taskList.before(scope)
function setScope(enabled){
 main.classList.toggle('pendingOnly',enabled)
 every.setAttribute('aria-pressed',String(!enabled))
 pending.setAttribute('aria-pressed',String(enabled))
}
every.onclick=()=>setScope(false)
pending.onclick=()=>setScope(true)
function refreshScope(){
 if(!main.classList.contains('taskview'))return
 const rows=taskList.querySelectorAll('.line')
 scope.hidden=!rows.length
 if(scope.hidden)setScope(false)
 const left=taskList.querySelectorAll('.tick:not(.done),[data-move]').length
 pending.textContent='Pending · '+left
 taskList.classList.toggle('allDone',rows.length>0&&!left)
 for(const label of taskList.querySelectorAll('.sub')){
 let row=label.nextElementSibling,done=true
 while(row&&!row.classList.contains('sub')){
 if(!row.querySelector('.done'))done=false
 row=row.nextElementSibling
 }
 label.classList.toggle('groupDone',done)
 }
}
new MutationObserver(refreshScope).observe(taskList,{childList:true})

function mark(id){
 main.classList.toggle('taskview',id==='tasks')
 setScope(false)
 page=id;main.classList.toggle('home',id==='home');main.classList.toggle('notes',id==='files')
 for(const b of nav.children){if(b.id===id)b.setAttribute('aria-current','page');else b.removeAttribute('aria-current')}
}
const original=tab
tab=id=>{mark(id);original(id);window.scrollTo(0,0)}
function home(){tab('tasks');go(today());mark('home')}
$('#home').onclick=home
$('#reminders').onclick=()=>{
 const tasks=db.tasks.filter(t=>t.at&&(t.daily||(!t.done.includes(t.date)&&t.date>=today()))).sort((a,b)=>a.at.localeCompare(b.at))
 form.innerHTML='<div class=row><h2>Reminders</h2><button type=button id=doneMenu>Done</button></div><div style="display:grid;gap:12px;margin-top:20px"><button type=button class=primary style="width:100%;height:56px;border-radius:18px;font-size:16px;margin:0" id=alarmAdd>+ Add reminder</button><button type=button class=primary style="width:100%;height:56px;border-radius:18px;font-size:16px;margin:0" id=alarmJournal>+ Daily Journal Reminder</button></div>'+tasks.map((t,i)=>'<button type=button class=note data-alarm="'+i+'"><small>'+esc(t.daily?'Daily from '+t.date:t.date)+' · '+esc(t.at)+'</small>'+esc(t.title)+'</button>').join('')
 form.onsubmit=e=>e.preventDefault()
 $('#doneMenu').onclick=()=>dialog.close()
 $('#alarmJournal').onclick=()=>{
  dialog.close()
  openForm('Daily Journal Reminder','<label>Daily Journal prompt<input type="time" name="evening" style="display:block;box-sizing:border-box;width:100%;min-width:0;margin-top:12px;padding:16px;font-size:24px;text-align:center" value="'+esc(db.evening||'')+'"></label>',v=>{db.evening=v.evening||''})
  if(db.evening){
   form.querySelector('.tools').insertAdjacentHTML('beforebegin','<button type="button" id="journalOff" class="danger" style="margin:12px 0;width:100%;color:#ffb6cf;background:#ff8ab513">Turn off reminder</button>')
   $('#journalOff').onclick=()=>{db.evening='';dialog.close();save();toast('Daily journal reminder off')}
  }
 }
 $('#alarmAdd').onclick=()=>{dialog.close();tab('tasks');edit();$('#remind').click()}
 form.querySelectorAll('[data-alarm]').forEach(b=>b.onclick=()=>{const t=tasks[b.dataset.alarm];dialog.close();tab('tasks');go(t.daily&&t.date<today()?today():t.date);edit(t)})
 dialog.showModal()
}
function open(){if(dialog.open||drawer.open)return;drawer.showModal();trigger.setAttribute('aria-expanded','true')}
function close(){drawer.close();trigger.setAttribute('aria-expanded','false')}
trigger.onclick=open;$('#dismissMenu').onclick=close
drawer.onclose=()=>trigger.setAttribute('aria-expanded','false')
drawer.onclick=e=>{if(e.clientX>drawer.getBoundingClientRect().right)close()}
nav.addEventListener('click',e=>{if(e.target.closest('button'))close()},true)
let start
document.addEventListener('touchstart',e=>{
 start=e.touches.length===1&&!dialog.open&&!e.target.closest('input,textarea,select,audio,video')?e.touches[0]:null
},{passive:true})
document.addEventListener('touchend',e=>{
 if(!start)return
 const x=e.changedTouches[0].clientX-start.clientX,y=e.changedTouches[0].clientY-start.clientY
 start=null
 if(Math.abs(x)<55||Math.abs(x)<1.6*Math.abs(y))return
 if(x>0&&!drawer.open){e.preventDefault();open()}
 else if(x<0&&drawer.open){e.preventDefault();close()}
},{passive:false})
document.addEventListener('touchcancel',()=>start=null)
if(journal)mark('journal');else home()
})()
