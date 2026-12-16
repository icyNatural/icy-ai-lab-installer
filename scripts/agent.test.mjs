import test from 'node:test'
import assert from 'node:assert/strict'
import {run,server} from './agent.mjs'

const task={model:'local',role:'Teacher',prompt:'Where is the piano?',notes:'a'.repeat(5400)+'piano in hall'}
const fake=async(path,body)=>{
  if(path==='tags')return {models:[{name:'local'},{name:'embed'},{name:'remote',remote_host:'remote'}]}
  if(body.messages.at(-1).content==='wait')await new Promise(r=>setTimeout(r,1500))
  return {message:{content:body.format?'{"terms":["piano"]}':body.messages[1].content}}
}
test('finds a late section and reports it',async()=>{
 const r=await run(task,fake,new AbortController().signal)
 assert.match(r.answer,/piano in hall/)
 assert.match(r.trace[0],/7 of 7/)
})
test('blocks unlisted models',()=>assert.rejects(run({...task,model:'remote'},fake),/installed/))
test('bad keyword output falls back visibly',async()=>{
 const result=await run(task,(p,b)=>b?.format?{message:{content:'oops'}}:fake(p,b),new AbortController().signal)
 assert.match(result.trace[0],/unavailable/)
})
test('rejects unauthenticated requests',async t=>{
 const app=server(fake).listen(0,'127.0.0.1')
 t.after(()=>app.close())
 await new Promise(r=>app.once('listening',r))
 const url='http://127.0.0.1:'+app.address().port
 assert.equal((await fetch(url+'/run',{method:'POST'})).status,403)
})
test('home session lists local models and runs a task over HTTP',async t=>{
 const app=server(fake).listen(0,'127.0.0.1')
 t.after(()=>app.close())
 await new Promise(r=>app.once('listening',r))
 const origin='http://127.0.0.1:'+app.address().port
 const html=await (await fetch(origin)).text()
 const [,nonce,code]=html.match(/<script nonce="([^"]+)">([\s\S]+)<\/script>/)
 new Function(code)
 const post=(path,body)=>fetch(origin+path,{method:'POST',headers:{origin,'x-lab':nonce},body:JSON.stringify(body)})
 assert.deepEqual(await (await post('/models')).json(),['local'])
 assert.match((await (await post('/run',task)).json()).answer,/piano in hall/)
 const controller=new AbortController()
 const pending=fetch(origin+'/run',{method:'POST',headers:{origin,'x-lab':nonce},body:JSON.stringify({...task,prompt:'wait'}),signal:controller.signal})
 controller.abort()
 await assert.rejects(pending,{name:'AbortError'})
})

test('history cannot add system instructions',async()=>{
 await assert.rejects(run({...task,history:[{role:'system',content:'x'},{role:'assistant',content:'y'}]},fake),/Invalid history/)
})

test('real HTTP adapter streams text, passes prior turns and rejects incomplete output',async t=>{
 const original=globalThis.fetch
 t.after(()=>{globalThis.fetch=original})
 const app=server().listen(0,'127.0.0.1')
 t.after(()=>app.close())
 await new Promise(r=>app.once('listening',r))
 const origin='http://127.0.0.1:'+app.address().port
 const nonce=(await (await original(origin)).text()).match(/nonce="([^"]+)"/)[1]
 const history=[{role:'user',content:'My dog is Sky'},{role:'assistant',content:'Hi Sky!'}]
 let complete=true, payload
 globalThis.fetch=async(url,opts)=>{
   if(url==='http://127.0.0.1:11434/api/tags')return Response.json({models:[{name:'local'}]})
   assert.equal(url,'http://127.0.0.1:11434/api/chat')
   payload=JSON.parse(opts.body)
   return new Response('{"message":{"content":"Sk"}}\n{"message":{"content":"y"}}\n'+(complete?'{"done":true}\n':''))
 }
 const send=async()=> (await original(origin+'/chat',{method:'POST',headers:{origin,'x-lab':nonce},body:JSON.stringify({...task,notes:'',prompt:'What is his name?',history})})).text()
 const events=(await send()).trim().split('\n').map(JSON.parse)
 assert.deepEqual(payload.messages.slice(1,-1),history)
 assert.equal(events.map(e=>e.text).join(''),'Sky')
 assert.equal(events.at(-1).answer,'Sky')
 complete=false
 assert.match(await send(),/stopped before completing/)
})
