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
let page='home'
function mark(id){
 page=id;main.classList.toggle('home',id==='home');main.classList.toggle('notes',id==='files')
 for(const b of nav.children){if(b.id===id)b.setAttribute('aria-current','page');else b.removeAttribute('aria-current')}
}
const original=tab
tab=id=>{mark(id);original(id);window.scrollTo(0,0)}
function home(){tab('tasks');go(today());mark('home')}
$('#home').onclick=home
$('#reminders').onclick=()=>{
 const tasks=db.tasks.filter(t=>t.at&&(t.daily||(!t.done.includes(t.date)&&t.date>=today()))).sort((a,b)=>a.at.localeCompare(b.at))
 form.innerHTML='<div class=row><h2>Reminders</h2><button type=button id=doneMenu>Done</button></div><p class=sub>Daily & scheduled tasks</p>'+tasks.map((t,i)=>'<button type=button class=note data-alarm="'+i+'"><small>'+esc(t.daily?'Daily from '+t.date:t.date)+' · '+esc(t.at)+'</small>'+esc(t.title)+'</button>').join('')+(tasks.length?'':'<p>No task reminders yet.</p>')+'<button type=button class=primary id=alarmAdd>+ Add reminder</button><button type=button class=note id=alarmJournal>Daily journal · '+esc(db.evening||'Set time')+'</button>'
 form.onsubmit=e=>e.preventDefault()
 $('#doneMenu').onclick=()=>dialog.close()
 $('#alarmJournal').onclick=()=>{dialog.close();settings.click()}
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
