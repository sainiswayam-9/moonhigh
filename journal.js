const jstyle=document.createElement('style')
jstyle.textContent=`
#fridayReview,main.diary #jtools #reviewWeek{background:var(--mh-action);color:#241533;font-weight:650;border-radius:17px;min-height:44px;padding:12px 15px}
#weekReview{overflow-wrap:anywhere;margin:14px 0}
#weekReview strong{color:#ffcce2}
#weekReview summary{padding:12px 0;color:#d9caff;cursor:pointer}
#weekReview p,#weekReview small{font-size:14px;line-height:1.5;color:#d6cfe6;white-space:pre-wrap;margin:8px 0}
#weekReview textarea{line-height:1.5;min-height:220px}
#weekReview details{border-top:1px solid #ffffff1f}
main.diary #hero,main.diary #week{display:none}
main.diary #title{font:italic 36px Georgia;color:#f6dcff}
#jtools{display:flex;gap:8px;flex-wrap:wrap;margin:14px 0}
#jtools button,#dictate,#record,#attach{background:#cab4ff14;border:1px solid #eadfff33;border-radius:18px;padding:10px 12px;color:#ecdfff;font-size:14px}
#jtools [aria-pressed=true]{color:#22152f;background:#ffcced}
.jcard{width:100%;text-align:left;display:block;padding:18px;border-radius:22px;border:1px solid #ffffff24;background:linear-gradient(125deg,#a981fe21,#ffffff06);margin:12px 0;overflow-wrap:anywhere}
.jcard strong{font:600 22px Georgia;display:block;margin:10px 0;color:white}
.jcard p{white-space:pre-line;color:#e2def7;font-weight:400;line-height:1.6}
.jcard small{color:#ffc5e2;font-weight:500}
.jcard img{width:100%;max-height:200px;object-fit:cover;border-radius:14px;margin-top:12px}
.jintro{padding:26px 20px;border-radius:24px;background:radial-gradient(circle at 90% 10%,#ffd3e9 0 12px,#f59dc244 13px,transparent 80px),linear-gradient(125deg,#6445a1,#343769);margin-top:20px}
.jintro h2{font:italic 25px/1.3 Georgia;max-width:80%;margin-bottom:18px}
#jcal{background:#bbabff10;border:1px solid #ffffff21;border-radius:22px;padding:8px;margin-top:12px}
#jcal .jnav{display:grid;grid-template-columns:38px minmax(0,1fr) 84px 38px;align-items:center;gap:4px;margin-bottom:6px}
#jcal .jnav select{min-width:0;width:100%;box-sizing:border-box;height:40px;padding:0 4px;border:1px solid #ffffff25;border-radius:12px;background:#332a50;color:#fff;font:500 16px system-ui;color-scheme:dark}
#jcal .jnav button{width:100%;height:42px;font-size:25px}
#jcal button{position:relative;background:transparent;color:white;border:0;border-radius:13px;padding:0;height:34px;font-size:14px}
.jgrid{display:grid;grid-template-columns:repeat(7,1fr);text-align:center;gap:2px}
.jgrid small{color:#c3b8db;padding:5px 0}
#jcal button.filled{background:#694793;color:#fff}
#jcal button[aria-current]{background:#ffcae8;color:#281735}
#jcal button[aria-pressed=true]:not([aria-current]){box-shadow:inset 0 0 0 2px #ffcae8}
#jdate{min-width:0;width:100%}
#form textarea{line-height:1.55}
`
document.head.append(jstyle)
function entryFields(n){
 return '<label>Entry date<input id=jdate type=date name=date readonly required value="'+esc(n.date)+'"></label><label>Category<select name=kind>'+['Note','Learning','Meeting','Song','Reflection','Apple Journal'].map(k=>'<option '+(n.kind===k?'selected':'')+'>'+k+'</option>').join('')+'</select></label><label><input type=checkbox name=star '+(n.star?'checked':'')+'>Bookmark</label>'
}
function enableDictation(){
 const b=document.createElement('button');b.type='button';b.id='dictate';b.textContent='Dictate'
 $('#record').after(b)
 let rec
 b.onclick=()=>{
 const Voice=window.SpeechRecognition||window.webkitSpeechRecognition
 const field=form.elements.body
 if(rec){rec.stop();return}
 field.focus()
 const fallback=()=>{$('#err').textContent='Use the microphone on your keyboard to dictate.'}
 if(!Voice)return fallback()
 try{
 rec=new Voice();rec.lang=navigator.language;rec.continuous=true
 rec.onresult=e=>{for(let i=e.resultIndex;i<e.results.length;i++)if(e.results[i].isFinal)field.setRangeText((field.value?' ':'')+e.results[i][0].transcript,field.selectionStart,field.selectionEnd,'end')}
 rec.onerror=fallback
 rec.onend=()=>{rec=null;b.textContent='Dictate'}
 rec.start();b.textContent='Stop dictation'
 }catch{rec=null;fallback()}
 }
 dialog.addEventListener('close',()=>rec?.abort(),{once:true})
}
let bookmarks=false,images=[]
function daily(rows){
 const days=new Map()
 for(const r of [...rows].sort((a,b)=>(a.created||a.added||0)-(b.created||b.added||0))){
 const n=days.get(r.date)
 if(!n){days.set(r.date,{title:'',body:'',files:[],updated:r.added||r.created,...r,sources:r.sources||[r.source].filter(Boolean)});continue}
 n.body=[n.body,r.title,r.body].filter(Boolean).join('\n\n')
 n.files=n.files.concat(r.files||[])
 n.sources=n.sources.concat(r.sources||[r.source].filter(Boolean))
 n.star=!!(n.star||r.star)
 n.updated=Math.max(n.updated||0,r.updated||r.added||0)
 }
 return [...days.values()]
}
function journalWait(date){
 return date===offset(today(),1)?'Come back tomorrow to write your journal.':'You can write this journal on '+esc(fmt(day(date),{day:'numeric',month:'long',year:'numeric'}))+'.'
}
document.addEventListener('click',e=>{
 if(e.target.closest('#bring')&&$('#dest')?.value==='journal'&&selected>today()){
 e.stopImmediatePropagation();e.preventDefault();$('#msg').textContent=journalWait(selected)
 }
},true)
let journalDay=today()
function refreshJournalDay(){
 if(journalDay===today())return
 journalDay=today()
 if(journal&&!inNotes&&!dialog.open)render()
}
setInterval(refreshJournalDay,15000)
document.addEventListener('visibilitychange',refreshJournalDay)
const baseWrite=writeNote
writeNote=function(item,isEntry=false){
 if(isEntry&&(item?.date||selected)>today())return
 if(isEntry&&ready)item=entries().find(n=>n.date===(item?.date||selected))
 return baseWrite(item,isEntry)
}
function entries(){
 const records=shelf.journal||[],hidden=new Set([...(shelf.retired||[]),...records.map(n=>n.id)])
 return daily(records.concat(db.notes.filter(n=>!hidden.has(n.id))))
}
function saveEntry(n,added,removed,discard=false){
 if(!discard&&n.date>today()){$('#err').textContent=journalWait(n.date);return}
 const records=(shelf.journal||[]).filter(r=>r.date!==n.date)
 if(!discard){n.star=!!form.elements.star.checked;records.unshift(n);selected=n.date}
 bookmarks=false;$('#search').value=''
 const retired=new Set(shelf.retired||[])
 for(const r of db.notes)if(r.date===n.date)retired.add(r.id)
 commit({...shelf,journal:records,retired:[...retired]},added,removed)
}

function reviewMonday(date){
 return offset(date,-((day(date).getDay()+6)%7))
}
function weekData(date,now,records,tasks){
 const monday=reviewMonday(date),end=offset(monday,6)
 const inside=k=>k>=monday&&k<=end&&k<=now
 const days=records.filter(n=>inside(n.date)).sort((a,b)=>a.date.localeCompare(b.date))
 const wins=new Set(),blocks=new Map(),focus=new Set()
 for(const n of days){
 for(const line of n.body.split(/\r?\n/)){
 const m=line.match(/^\s*[-*•]?\s*(wins?|blockers?|blocked|next(?: step| week)?|focus)\s*[:–-]\s*(.+)/i)
 if(!m)continue
 const val=m[2].trim()
 if(!val)continue
 if(/^win/i.test(m[1]))wins.add(val)
 else if(/^block/i.test(m[1])){
 const k=val.toLowerCase().replace(/\s+/g,' ').replace(/[.!]+$/,'')
 if(!blocks.has(k))blocks.set(k,{title:val,dates:new Set()})
 blocks.get(k).dates.add(n.date)
 }else focus.add(val)
 }
 }
 const complete=[],pending=[]
 for(const t of tasks){
 const count=t.done.filter(k=>inside(k)&&!t.skip.includes(k)).length
 if(count)complete.push(t.title+(count>1?' × '+count:''))
 if(!t.daily&&inside(t.date)&&!t.done.includes(t.date)&&!t.skip.includes(t.date))pending.push(t.title)
 }
 const repeated=[...blocks.values()].filter(b=>b.dates.size>1).map(b=>b.title+' · '+b.dates.size+' days')
 return {monday,end,days,complete,pending,repeated,suggestions:[[...new Set([...wins,...complete])],repeated,[...new Set([...focus,...pending])]]}
}
function weeklyReview(date){
 if(!ready)return toast('Journal is still loading.')
 const w=weekData(date,today(),entries(),db.tasks)
 const id='weekly-'+w.monday
 const saved=shelf.notes.find(n=>n.id===id)
 const label=k=>fmt(day(k),{month:'short',day:'numeric'})
 const title='Weekly review · '+label(w.monday)+' – '+label(w.end)+', '+day(w.end).getFullYear()
 const names=['Wins','Recurring blockers','Next week’s focus']
 const draft=names.map((n,i)=>n+'\n'+(w.suggestions[i].slice(0,3).map(v=>'• '+v).join('\n')||'• ')).join('\n\n')
 const list=items=>items.map(x=>'<li>'+esc(x)+'</li>').join('')
 const lines=w.days.map(n=>'<details><summary>'+label(n.date)+' · '+esc(n.title||'Journal')+'</summary><p>'+esc(n.body||'Media only')+'</p></details>').join('')
 const evidence='<details><summary>Review this week’s activity</summary>'+(w.complete.length?'<b>Completed tasks</b><ul>'+list(w.complete)+'</ul>':'')+(w.pending.length?'<b>Still open</b><ul>'+list(w.pending)+'</ul>':'')+(w.repeated.length?'<b>Repeated blockers</b><ul>'+list(w.repeated)+'</ul>':'')+lines+(!lines&&!w.complete.length&&!w.pending.length?'<p>No activity recorded yet.</p>':'')+'</details>'
 editor('Weekly review','<div id="weekReview"><strong>'+esc(title.split(' · ')[1])+'</strong><p>'+w.days.length+' journal days · '+w.complete.length+' completed tasks · '+w.repeated.length+' repeated blockers</p>'+evidence+'<label>'+(saved?'Saved review':'Your draft · edit before saving')+'<textarea name="reviewBody" rows="10" required>'+esc(saved?saved.body:draft)+'</textarea></label><small>Use “Win:”, “Blocker:” and “Next:” in your journal. Matching blockers on two or more days are highlighted. Open tasks suggest next steps.</small></div>')
 $('#saveNote').textContent=saved?'Update review':'Save review'
 form.onsubmit=e=>{
 e.preventDefault()
 const body=form.elements.reviewBody.value.trim()
 if(!body){$('#err').textContent='Write your review first.';return}
 const folders=[...shelf.folders]
 let folder=folders.find(f=>f.name.toLowerCase()==='weekly reviews')
 if(!saved&&!folder){folder={id:uid(),name:'Weekly Reviews'};folders.push(folder)}
 const note={...(saved||{id,title,folder:folder.id,created:Date.now(),files:[]}),body,updated:Date.now()}
 commit({...shelf,folders,notes:[note,...shelf.notes.filter(n=>n.id!==id)]})
 }
}
const fridayButton=document.createElement('button')
fridayButton.id='fridayReview';fridayButton.type='button'
function fridayPrompt(){
 const show=day(today()).getDay()===5&&ready&&!shelf.notes.some(n=>n.id==='weekly-'+reviewMonday(today()))
 if(show&&!fridayButton.isConnected)$('#homeExtras')?.prepend(fridayButton)
 if(!show)fridayButton.remove()
}
fridayButton.textContent='Friday · Review your week  →'
fridayButton.onclick=()=>weeklyReview(today())
document.addEventListener('visibilitychange',fridayPrompt)
setInterval(fridayPrompt,60000)
fridayPrompt()

const originalRender=render
render=function(){
 images.forEach(u=>URL.revokeObjectURL(u));images=[]
 $('#jtools')?.remove();$('#jcal')?.remove()
 const active=journal&&!inNotes
 $('main').classList.toggle('diary',active)
 originalRender()
 fridayPrompt()
 $('#add').disabled=active&&selected>today()
 if(!active)return
 const list=$('#list')
 if(!ready){list.textContent='Opening journal…';return}
 const q=$('#search').value.toLowerCase()
 const all=entries();journalCalendar(list,all)
 const records=all.filter(n=>(q||bookmarks||n.date===selected)&&(!bookmarks||n.star)&&[n.title,n.body,n.date,n.kind].join(' ').toLowerCase().includes(q)).sort((a,b)=>b.date.localeCompare(a.date)||(b.created||b.added)-(a.created||a.added))
 list.insertAdjacentHTML('beforebegin','<div id=jtools><button id=jall aria-pressed="'+(!bookmarks&&!q&&selected===today())+'">Today</button><button id=jstar aria-pressed="'+bookmarks+'">★ Saved</button><button id=reviewWeek>Weekly review</button><button id=jimport>Import Apple ZIP</button></div>')
 $('#jall').onclick=()=>{bookmarks=false;go(today())}
 $('#jstar').onclick=()=>{bookmarks=true;render()}
 $('#jimport').onclick=importApple
 $('#reviewWeek').onclick=()=>weeklyReview(selected>today()?today():selected)
 $('#reviewWeek').textContent=day(today()).getDay()===5?'Friday review':'Weekly review'
 list.innerHTML=''
 if(!q&&!bookmarks&&selected>today()){
 list.innerHTML='<div class=jintro><h2>'+journalWait(selected)+'</h2></div>'
 return
 }
 if(!records.length){
 list.innerHTML=q||bookmarks?'<p class=empty>No matching entries.</p>':'<div class=jintro><h2>What do you want to remember about '+esc(fmt(day(selected),{month:'short',day:'numeric'}))+'?</h2><button class=primary>Write your journal</button></div>'
 if(list.querySelector('button'))list.querySelector('button').onclick=()=>edit()
 }
 for(const n of records){
 const card=document.createElement('button');card.className='jcard'
 const stamp=n.created||n.added
 card.innerHTML='<small>'+(n.star?'★  ':'')+esc(fmt(day(n.date),{month:'short',day:'numeric',year:'numeric'}))+(stamp&&!n.dateOnly?' · '+new Date(stamp).toLocaleTimeString([],{hour:'numeric',minute:'2-digit'}):'')+' · '+esc(n.kind)+'</small>'+(n.title?'<strong>'+esc(n.title)+'</strong>':'')+'<p>'+esc(n.body.slice(0,200))+'</p>'+(n.files?.length?'<small>'+n.files.length+' attachments</small>':'')
 card.onclick=()=>edit(n);list.append(card)
 const photo=n.files?.find(f=>f.type.startsWith('image/'))
 if(photo&&images.length<12&&list.children.length<=12){
 const r=storeDB.transaction('attachments').objectStore('attachments').get(photo.id)
 r.onsuccess=()=>{if(card.isConnected&&r.result){let im=new Image();im.alt='';im.src=URL.createObjectURL(r.result);images.push(im.src);card.append(im)}}
 }
 }
}
function journalCalendar(list,all){
 const filled=new Set(all.map(n=>n.date)),d=day(selected)
 d.setDate(1)
 const year=d.getFullYear(),month=d.getMonth(),box=document.createElement('section')
 box.id='jcal'
 box.innerHTML='<div class=jnav><button type=button aria-label="Previous month">‹</button><select aria-label="Month"></select><select aria-label="Year"></select><button type=button aria-label="Next month">›</button></div><div class=jgrid>'+[...'SMTWTFS'].map(x=>'<small>'+x+'</small>').join('')+'</div>'
 const choose=k=>{bookmarks=false;go(k)}
 const [ms,ys]=box.querySelectorAll('select')
 for(let m=0;m<12;m++)ms.add(new Option(fmt(new Date(year,m,1),{month:'long'}),m))
 const current=day(today()).getFullYear()
 let first=Math.min(1900,year)
 for(const k of filled)first=Math.min(first,Number(k.slice(0,4))||year)
 for(let y=Math.max(current+100,year);y>=first;y--)ys.add(new Option(String(y),y))
 ms.value=String(month);ys.value=String(year)
 function jump(y,m){
 const target=new Date(y,m,1,12)
 target.setDate(Math.min(day(selected).getDate(),new Date(y,m+1,0,12).getDate()))
 choose(key(target))
 }
 ms.onchange=()=>jump(year,Number(ms.value))
 ys.onchange=()=>jump(Number(ys.value),month)
 box.querySelectorAll('button').forEach((b,i)=>b.onclick=()=>jump(year,month+(i?1:-1)))
 while(d.getMonth()===month){
 const k=key(d),b=document.createElement('button')
 b.textContent=d.getDate()
 if(d.getDate()===1)b.style.gridColumnStart=d.getDay()+1
 b.setAttribute('aria-label',k+(filled.has(k)?', has journal':''))
 b.setAttribute('aria-pressed',k===selected)
 if(filled.has(k))b.className='filled'
 if(k===today())b.setAttribute('aria-current','date')
 b.onclick=()=>choose(k)
 box.lastChild.append(b);d.setDate(d.getDate()+1)
 }
 list.before(box)
}
if(journal)render()
function importApple(){
 form.innerHTML='<div class=row><h2>Apple Journal</h2><button type=button id=cancel>Cancel</button></div><p class=sub>On iPhone, open Settings → Apps → Journal → Export All Journal Entries. Select the ZIP saved in Files. This imports a local copy, not a live sync.</p><input id=archive type=file accept=".zip,application/zip"><div id=preview></div><p id=err role=status></p><button class=primary type=button id=bringIn hidden>Import entries</button>'
 form.onsubmit=e=>e.preventDefault()
 $('#cancel').onclick=()=>dialog.close()
 dialog.showModal()
 const pick=$('#archive'),preview=$('#preview'),err=$('#err'),ok=$('#bringIn')
 pick.onchange=async()=>{
 const file=pick.files[0];if(!file)return
 pick.disabled=true;ok.hidden=true;ok.onclick=null;preview.replaceChildren();err.textContent='Reading archive…'
 try{
 if(file.size>180000000)throw Error('Choose an archive under 180 MB.')
 if(!window.fflate)await new Promise((resolve,reject)=>{let script=document.createElement('script');script.src='/zip.js';script.onload=resolve;script.onerror=()=>reject(Error('Reload and retry.'));document.head.append(script)})
 let total=0
 const contents=fflate.unzipSync(new Uint8Array(await file.arrayBuffer()),{filter:f=>{
 if(f.name.startsWith('__MACOSX/')||!/[.](html?|png|heic|heif|jpe?g|webp|gif|mov|mp4|m4a|mp3|aac|wav|webm)$/i.test(f.name))return false
 total+=f.originalSize;if(total>240000000)throw Error('Archive is too large to unpack here.')
 return true}})
 const media=new Map(Object.keys(contents).map(path=>[path.split('/').pop(),path]))
 const types={png:'image/png',heic:'image/heic',heif:'image/heif',jpg:'image/jpeg',jpeg:'image/jpeg',gif:'image/gif',webp:'image/webp',mov:'video/quicktime',mp4:'video/mp4',m4a:'audio/mp4',mp3:'audio/mpeg',aac:'audio/aac',wav:'audio/wav',webm:'video/webm'}
 const rows=[],added=new Map(),known=new Set(entries().flatMap(n=>n.sources).filter(Boolean))
 let skipped=0,duplicate=0,missing=0
 for(const [path,bytes] of Object.entries(contents)){
 if(!/\.html?$/i.test(path))continue
 const source='apple:'+path.split('/').pop()
 if(known.has(source)){duplicate++;continue}
 const template=document.createElement('template')
 template.innerHTML=new TextDecoder().decode(bytes)
 const doc=template.content
 doc.querySelectorAll('script,style,link,iframe,object,svg,head').forEach(el=>el.remove())
 const header=doc.querySelector('.pageHeader,.entryDate,time')
 const stamp=header?.getAttribute('datetime')||header?.textContent.trim()||''
 const iso=(source.match(/\d{4}[-_]\d\d[-_]\d\d/)||[])[0]?.replaceAll('_','-')
 const parsed=Date.parse(stamp.replace(/\s+at\s+/i,' '))
 const date=iso||(Number.isFinite(parsed)?key(new Date(parsed)):'')
 if(!date||date>today()||!Number.isFinite(+day(date))||key(day(date))!==date){skipped++;continue}
 const titleNode=doc.querySelector('.entryTitle,.title,h1,h2')
 const title=titleNode?.textContent.trim()||''
 const files=[],used=new Set()
 for(const el of doc.querySelectorAll('[src],[href],[data-src]')){
 let name=(el.getAttribute('src')||el.getAttribute('href')||el.getAttribute('data-src')||'').split(/[?#]/)[0].split('/').pop()
 try{name=decodeURIComponent(name)}catch{}
 const type=types[name.split('.').pop().toLowerCase()]
 if(!type||used.has(name))continue
 used.add(name)
 const data=contents[media.get(name)]
 if(!data){missing++;continue}
 const id=uid();files.push({id,name,type});added.set(id,new Blob([data],{type}))
 }
 titleNode?.remove();header?.remove()
 doc.querySelectorAll('br').forEach(el=>el.replaceWith('\n'))
 doc.querySelectorAll('p,div,li').forEach(el=>el.append('\n'))
 const body=(doc.querySelector('.entryText,.entryBody')||doc).textContent.trim().replace(/\n\s*\n/g,'\n\n')
 if(!title&&!body&&!files.length){skipped++;continue}
 known.add(source)
 const dateOnly=!Number.isFinite(parsed)||!stamp.includes(':')
 rows.push({id:uid(),date,source,title,body,files,kind:'Apple Journal',dateOnly,created:dateOnly?+day(date):parsed,updated:Date.now()})
 }
 err.textContent=rows.length+' new · '+duplicate+' already imported · '+skipped+' skipped · '+missing+' missing attachments'
 if(!rows.length)return
 for(const n of rows.slice(0,4)){
 const p=document.createElement('p');p.className='note';p.textContent=n.date+' · '+(n.title||n.body||'Media').slice(0,70)+' · '+n.files.length+' files';preview.append(p)
 }
 ok.hidden=false
 ok.onclick=()=>{bookmarks=false;$('#search').value='';commit({...shelf,journal:daily(rows.concat(shelf.journal||[]))},added)}
 }catch(e){err.textContent=e.message||'Choose a Journal export ZIP.'}finally{pick.disabled=false}
 }
}
document.querySelector('#search').oninput=()=>render()
