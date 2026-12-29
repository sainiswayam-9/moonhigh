const jstyle=document.createElement('style')
jstyle.textContent=`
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
#jdate{min-width:0;width:100%}
#form textarea{line-height:1.55}
`
document.head.append(jstyle)
function entryFields(n){
 return '<label>Entry date<input id=jdate type=date name=date required value="'+esc(n.date)+'"></label><label>Category<select name=kind>'+['Note','Learning','Meeting','Song','Reflection','Apple Journal'].map(k=>'<option '+(n.kind===k?'selected':'')+'>'+k+'</option>').join('')+'</select></label><label><input type=checkbox name=star '+(n.star?'checked':'')+'>Bookmark</label>'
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
function entries(){
 const records=shelf.journal||[],hidden=new Set([...(shelf.retired||[]),...records.map(n=>n.id)])
 return records.concat(db.notes.filter(n=>!hidden.has(n.id)))
}
function saveEntry(n,added,removed,discard=false){
 const records=(shelf.journal||[]).filter(r=>r.id!==n.id)
 if(!discard){n.star=!!form.elements.star.checked;records.unshift(n);selected=n.date}
 bookmarks=false;$('#search').value=''
 const retired=new Set(shelf.retired||[])
 if(db.notes.some(r=>r.id===n.id))retired.add(n.id)
 commit({...shelf,journal:records,retired:[...retired]},added,removed)
}
const originalRender=render
render=function(){
 images.forEach(u=>URL.revokeObjectURL(u));images=[]
 $('#jtools')?.remove()
 const active=journal&&!inNotes
 $('main').classList.toggle('diary',active)
 originalRender()
 if(!active)return
 const list=$('#list')
 if(!ready){list.textContent='Opening journal…';return}
 const q=$('#search').value.toLowerCase()
 const records=entries().filter(n=>(!bookmarks||n.star)&&[n.title,n.body,n.date,n.kind].join(' ').toLowerCase().includes(q)).sort((a,b)=>b.date.localeCompare(a.date)||(b.created||b.added)-(a.created||a.added))
 list.insertAdjacentHTML('beforebegin','<div id=jtools><button id=jall aria-pressed="'+!bookmarks+'">All entries</button><button id=jstar aria-pressed="'+bookmarks+'">★ Saved</button><button id=jimport>Import Apple ZIP</button></div>')
 $('#jall').onclick=()=>{bookmarks=false;render()}
 $('#jstar').onclick=()=>{bookmarks=true;render()}
 $('#jimport').onclick=importApple
 list.innerHTML=''
 if(!records.length){
 list.innerHTML=q||bookmarks?'<p class=empty>No matching entries.</p>':'<div class=jintro><h2>What do you want to remember about today?</h2><button class=primary>Write a reflection</button></div>'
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
 const rows=[],added=new Map(),known=new Set(entries().map(n=>n.source).filter(Boolean))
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
 if(!date||!Number.isFinite(+day(date))){skipped++;continue}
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
 ok.onclick=()=>{bookmarks=false;$('#search').value='';commit({...shelf,journal:rows.concat(shelf.journal||[])},added)}
 }catch(e){err.textContent=e.message||'Choose a Journal export ZIP.'}finally{pick.disabled=false}
 }
}
document.querySelector('#search').oninput=()=>render()
