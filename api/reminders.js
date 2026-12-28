import {hash,read,write,remove,plan} from '../lib/alerts.js'
import {randomUUID} from 'node:crypto'
export default async function handler(req,res){
 res.setHeader('Cache-Control','no-store')
 const end=(code,message)=>res.status(code).json({message})
 if(req.method!=='POST'||req.headers.origin!=='https://moonhigh.vercel.app'||req.headers['x-moonhigh']!=='1')return end(403,'Forbidden')
 if(!process.env.MOON_VAPID_PRIVATE||!process.env.BLOB_READ_WRITE_TOKEN)return end(503,'Service unavailable')
 const {key,action,sub,items,zone}=req.body||{}
 if(typeof key!=='string'||!/^[-a-f0-9]{36}$/.test(key))return end(400,'Invalid device')
 const id=hash(key)
 try{
  if(action==='off'){await remove(id,await read(id));return end(200,'Disabled')}
  if(!['sync','test'].includes(action)||!/^https:\/\/(web\.push\.apple\.com|fcm\.googleapis\.com|updates\.push\.services\.mozilla\.com)\/[a-zA-Z0-9_:\/=-]{8,2048}$/.test(sub?.endpoint)||!/^[\w-]{87}$/.test(sub?.keys?.p256dh)||!/^[\w-]{22}$/.test(sub?.keys?.auth))return end(400,'Unsupported subscription')
  if(!Array.isArray(items)||items.length>150||items.some(i=>!/^\d{4}-\d\d-\d\d$/.test(i.date)||!/^([01]\d|2[0-3]):[0-5]\d$/.test(i.time)||typeof i.body!=='string'||i.body.length>240||!Array.isArray(i.omit)||i.omit.length>400)||JSON.stringify(items).length>70000)return end(400,'Check reminder schedule')
  new Intl.DateTimeFormat('en',{timeZone:zone})
  const old=await read(id)
  const s={rev:randomUUID(),zone,items,sub:{endpoint:sub.endpoint,keys:{auth:sub.keys.auth,p256dh:sub.keys.p256dh}}}
  await write(id,s,old)
  const now=Date.now()
  await plan(id,s,now)
  if(action==='test')await plan(id,s,now,true)
  return end(200,'Scheduled')
 }catch(e){console.error('Schedule error',e.name,e.code||e.statusCode);return end(503,'Sync failed. Retry in Settings.')}
}
