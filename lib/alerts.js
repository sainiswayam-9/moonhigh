import {get,put,del} from '@vercel/blob'
import {QueueClient} from '@vercel/queue'
import {DateTime} from 'luxon'
import {sendNotification} from 'web-push'
import {createHash,randomUUID} from 'node:crypto'
export const queue=new QueueClient()
export const hash=s=>createHash('sha256').update(s).digest('hex')
const path=id=>'alerts/'+id+'.json'
export async function read(id){
 const r=await get(path(id),{access:'private',useCache:false})
 if(!r)return null
 return {...await new Response(r.stream).json(),etag:r.blob.etag}
}
export async function write(id,obj,old){
 await put(path(id),JSON.stringify(obj),{access:'private',contentType:'application/json',addRandomSuffix:false,allowOverwrite:!!old,...(old?{ifMatch:old.etag}:{})})
}
export async function remove(id,old){if(old)await del(path(id),{ifMatch:old.etag})}
export function next(state,after){
 let at=Infinity,bodies=[]
 for(const item of state.items){
  let d=DateTime.fromISO(item.date+'T'+item.time,{zone:state.zone})
  if(!d.isValid)continue
  if(item.daily){
   const today=DateTime.fromMillis(after,{zone:state.zone}).toISODate()
   if(today>item.date)d=DateTime.fromISO(today+'T'+item.time,{zone:state.zone})
   while(d.toMillis()<=after||item.omit.includes(d.toISODate()))d=d.plus({days:1})
  }
  const t=d.toMillis()
  if(t<=after||t>at)continue
  if(t<at)bodies=[]
  at=t;bodies.push(item.body)
 }
 return {at,body:bodies.join(' · ').slice(0,420)}
}
export async function plan(id,state,after,test=false){
 const due=test?after+20000:next(state,after).at
 if(!Number.isFinite(due))return
 const at=Math.min(due,Date.now()+5*86400000)
 await queue.send('moonhigh-reminders',{id,rev:state.rev,at,test},{
  delaySeconds:Math.max(1,Math.ceil((at-Date.now())/1000)),retentionSeconds:604800,
  idempotencyKey:test?randomUUID():hash(id+state.rev+at)})
}
export async function deliver({id,rev,at,test}){
 if(!/^[a-f0-9]{64}$/.test(id))return
 const s=await read(id)
 if(!s||(!test&&s.rev!==rev))return
 const event=test?{at,body:'Your closed-app reminder works.'}:next(s,at-1)
 if(event.at===at&&Date.now()-at<900000){
  try{
   await sendNotification(s.sub,JSON.stringify({body:event.body,tag:'mh-'+at}),{
    TTL:900,urgency:'high',vapidDetails:{subject:'https://moonhigh.vercel.app',publicKey:'BN5Jld7dBy0IDFB0E3Iv4C3Aje1ba5h6JwCqwzfn76exdv5jG8PZK9wqUa2B5IP0wtbcHxCBgEfBLFxCukQbI2E',privateKey:process.env.MOON_VAPID_PRIVATE}})
  }catch(e){
   if([404,410].includes(e.statusCode)){await remove(id,s);return}
   throw Error('Push delivery failed '+(e.statusCode||'network'))
  }
 }
 if(!test)await plan(id,s,Math.max(at,Date.now()))
}
