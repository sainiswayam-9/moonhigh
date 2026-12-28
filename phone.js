(()=>{
const tokenKey='mh.voice.key', url=()=>location.origin+location.pathname+'#journal='+localStorage.getItem(tokenKey)+'&text=';
function receive(){
 if(!location.hash.startsWith('#journal='))return;
 const args=new URLSearchParams(location.hash.slice(1));
 history.replaceState(null,'',location.pathname+location.search);
 const body=args.get('text')?.trim();
 if(!body||!args.get('journal')||args.get('journal')!==localStorage.getItem(tokenKey))return toast('Check your Siri link and use the same Safari profile.');
 if(dialog.open)dialog.close();
 selected=today();
 const latest=JSON.parse(localStorage.getItem('moonhigh.preview.v1')||'null');
 if(latest)db=latest;
 tab('journal');
 if(db.notes.some(n=>n.date===selected&&n.body===body&&Date.now()-n.added<30000))return toast('Already saved');
 const n={id:uid(),date:selected,body,kind:'Note',added:Date.now()};
 db.notes.push(n);
 try{localStorage.setItem('moonhigh.preview.v1',JSON.stringify(db))}catch{db.notes.pop();edit();form.elements.body.value=body;return toast('Storage full. Copy your entry before closing.')}
 render();toast('Saved to today’s journal');
}
window.addEventListener("storage",event=>{if(event.key==="moonhigh.preview.v1"&&event.newValue){db=JSON.parse(event.newValue);if(dialog.open){dialog.close();toast("Updated in another tab. Reopen to edit.")}render()}});
window.addEventListener('hashchange',receive);receive();
const bridge=$('#bridge'),old=bridge.onclick;
bridge.onclick=()=>{
 old();
 $('#bridgePanel').firstElementChild.insertAdjacentHTML('afterend',`<details open><summary>Dictate directly to today’s journal</summary>
 <p>Set up in the Safari profile you use for Moonhigh. Keep this link private. Dictation travels in a URL fragment and may appear in device history.</p>
 <button type=button id=voice>Copy private link prefix</button><small id=feedback role=status></small>
 <p>1. In Shortcuts create “Moonhigh Journal”. Add Dictate Text, then URL Encode the dictated text.</p>
 <p>2. Add Text. Paste the prefix and insert the URL Encoded Text variable right after the final = with no space. Add Open URLs using that Text.</p>
 <p>3. Say “Siri, Moonhigh Journal”, then speak. Allow access when prompted. Safari must open in the same profile. Check for “Saved to today’s journal”.</p>
 <button type=button id=revoke>Disable this link</button></details>
 <details><summary>Daily journal reminder</summary><p>Set your daily prompt in Settings, then import this event into Calendar with alerts enabled. This is a separate copy. Update or remove it in Calendar.</p><button type=button id=every>Export daily prompt</button></details>`);
 $('#voice').onclick=async()=>{
 if(!localStorage.getItem(tokenKey))localStorage.setItem(tokenKey,crypto.randomUUID());
 try{await navigator.clipboard.writeText(url());$('#feedback').textContent=' Copied'}catch{prompt('Copy the entire prefix',url())}
 };
 $('#revoke').onclick=()=>{localStorage.removeItem(tokenKey);$('#feedback').textContent=' Link disabled'};
 $('#every').onclick=()=>db.evening?calendar({date:today(),at:db.evening,id:'journal',title:'Time to journal',daily:true}):$('#every').textContent='Set a prompt time in Settings first';
};
function calendar(t){
 let start=new Date(t.date+'T'+t.at);
 if(start<=new Date()){
 if(!t.daily)return alert('Choose a future time and save first.');
 start=new Date(today()+'T'+t.at);if(start<=new Date())start.setDate(start.getDate()+1);
 }
 const stamp=d=>d.toISOString().replace(/[-:]/g,'').split('.')[0]+'Z';
 const label=(db.private&&t.id!=='journal'?'Task reminder':[db.name,t.message||t.title].filter(Boolean).join(', ')).replace(/[\\;,]/g,'\\$&').replace(/[\r\n]+/g,' ');
 const lines=['BEGIN:VCALENDAR','VERSION:2.0','PRODID:-//Moonhigh//Daily//EN','BEGIN:VEVENT','UID:'+t.id+'@moonhigh','DTSTAMP:'+stamp(new Date()),'DTSTART:'+stamp(start),'DURATION:PT5M',...(t.daily?['RRULE:FREQ=DAILY']:[]),'SUMMARY:'+label,'BEGIN:VALARM','ACTION:DISPLAY','TRIGGER:PT0S','DESCRIPTION:'+label,'END:VALARM','END:VEVENT','END:VCALENDAR',''];
 const a=document.createElement('a');a.href=URL.createObjectURL(new Blob([lines.join('\r\n')],{type:'text/calendar'}));a.download='Moonhigh.ics';a.click();setTimeout(()=>URL.revokeObjectURL(a.href),30000);
}
const wire=wireAlarm;
wireAlarm=t=>{
 wire(t);
 if(t.at){
 $('#alarm').insertAdjacentHTML('beforeend','<button type=button id=exportAlarm>Export saved alert to Calendar</button><small>Import the downloaded event and enable Calendar alerts for closed-app reminders. This copy won’t track edits, skips or completion. Remove it separately in Calendar.</small>');
 $('#exportAlarm').onclick=()=>calendar(t)
 }else $('#alarm').insertAdjacentHTML('beforeend','<small>Save and reopen this task to export a Calendar alert.</small>');
};
})();
