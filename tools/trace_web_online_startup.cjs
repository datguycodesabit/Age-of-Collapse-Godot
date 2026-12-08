#!/usr/bin/env node
// Own a local test room while a fresh browser joins through the real UI.
const fs=require('node:fs');
const path=require('node:path');
const {spawn}=require('node:child_process');
const argv=process.argv.slice(2);
const option=(name,fallback)=>argv.includes(name)?argv[argv.indexOf(name)+1]:fallback;
const server=option('--server','ws://127.0.0.1:8808');
const game=option('--url','http://127.0.0.1:8809/');
const output=path.resolve(option('--output','/tmp/aoc-online-startup'));
for(const address of [server,game]){
 if(!['127.0.0.1','localhost','[::1]'].includes(new URL(address).hostname)){
  throw new Error('Use isolated localhost services for this room-creating check');
 }
}
fs.mkdirSync(output,{recursive:true});
const socket=new WebSocket(server);
const send=message=>socket.send(JSON.stringify({v:1,...message}));
let room='',configured=false,starting=false,started=false,passed=false,finished=false,child;
const timer=setTimeout(()=>finish(new Error('Online startup check timed out')),120000);
function finish(error){
 if(finished)return;
 finished=true;
 clearTimeout(timer);
 if(child&&child.exitCode===null)child.kill();
 socket.close();
 if(error){console.error(error);process.exitCode=1;}
}
socket.addEventListener('open',()=>send({kind:'create',name:'Startup test host'}));
socket.addEventListener('error',()=>finish(new Error('Local test server connection failed')));
socket.addEventListener('message',event=>{
 if(finished)return;
 try{
  const data=JSON.parse(event.data);
  if(data.error)throw new Error(data.error);
  if(data.token){room=data.room;return;}
  if(!data.settings)return;
  if(!configured){
   configured=true;
   send({kind:'configure',settings:{...data.settings,seats:2,humans:2},layout:data.layout});
   return;
  }
  if(!child&&data.settings.seats===2){
   const url=new URL(game);url.hash='room='+room;
   const args=[path.join(__dirname,'trace_web_startup.cjs'),'--url',url.href,'--runs','1',
    '--cold-only','--join','--strict','--cpu',option('--cpu','1'),'--output',output];
   if(argv.includes('--no-jspi'))args.push('--no-jspi');
   if(argv.includes('--max-task-ms'))args.push('--max-task-ms',option('--max-task-ms','1000'));
   child=spawn(process.execPath,args,{stdio:'inherit'});
   child.once('exit',code=>{
    if(code!==0||!started)finish(new Error(`Browser join acceptance failed (exit ${code}; room started: ${started})`));
    else{
     passed=true;
     fs.writeFileSync(path.join(output,'room-check.json'),JSON.stringify({started:true,seats:2},null,2));
     console.log('PASS: first browser join reached a rendered online match');
     finish();
    }
   });
  }
  if(!data.started&&!starting&&data.connected.filter(Boolean).length===2){
   starting=true;send({kind:'start'});
  }
  if(data.started&&!started){
   started=true;
   send({kind:'action',revision:data.state.revision,action:{kind:'end_turn'}});
  }
 }catch(error){finish(error);}
});
socket.addEventListener('close',()=>{if(!passed&&process.exitCode!==1)finish(new Error('Local test server closed before completion'));});
