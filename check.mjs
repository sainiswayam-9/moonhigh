import {next,queue,plan} from './lib/alerts.js'
import assert from 'node:assert/strict'
const after=Date.parse('2026-12-29T01:03:00+05:30'),item={date:'2026-12-29',time:'01:05',daily:false,omit:[],body:'a'},s={zone:'Asia/Kolkata',items:[item]}
assert.equal(next(s,after).at,after+120000)
assert.equal(next(s,after+120000).at,Infinity)
item.daily=true;item.omit=[item.date]
assert.equal(next(s,after).at,after+120000+86400000)
item.time='02:05'
assert.equal(next(s,after).at,after+3720000+86400000)
s.items=[]
assert.equal(next(s,after).at,Infinity)
let sent=0
queue.send=async(n,p,o)=>{sent++;assert.equal(o.delaySeconds,20)}
await plan('id',s,Date.now(),true);assert.equal(sent,1)
console.log('passed')
