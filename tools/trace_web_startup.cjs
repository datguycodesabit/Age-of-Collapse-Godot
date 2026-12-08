#!/usr/bin/env node
// Independent Chrome profiles and CDP; no browser automation dependency.
const fs = require('node:fs');
const path = require('node:path');
const {spawn} = require('node:child_process');
const argv = process.argv.slice(2);
const option = (name, fallback) => argv.includes(name) ? argv[argv.indexOf(name)+1] : fallback;
const url = option('--url', 'http://127.0.0.1:8793/');
const output = path.resolve(option('--output', '/tmp/aoc-startup-check'));
const runs = Number(option('--runs', '5'));
const rate = Number(option('--cpu', '1'));
const chromePath = process.env.CHROME_BIN || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
fs.mkdirSync(output, {recursive:true});
const sleep = ms => new Promise(resolve => setTimeout(resolve,ms));
async function sample(index) {
 const profile = fs.mkdtempSync(path.join(output, 'profile-'));
 const chrome = spawn(chromePath, ['--headless=new','--remote-debugging-port=0','--user-data-dir='+profile,
  '--no-first-run','--no-default-browser-check','--window-size=1280,720','about:blank'], {stdio:'ignore'});
 let ws;
 let cmd;
 let events=[];
 const tracing=[];
 const pending = new Map();
 try {
  let port;
  for(let i=0;i<200;i++){
   if(fs.existsSync(profile+'/DevToolsActivePort'))port=fs.readFileSync(profile+'/DevToolsActivePort','utf8').split('\n')[0];
   if(/^\d+$/.test(port||''))break;
   if(chrome.exitCode!==null)throw new Error('Chrome exited before opening its debug port');
   await sleep(100);
  }
  if(!/^\d+$/.test(port||''))throw new Error('Chrome debug port did not become ready');
  const targets=await(await fetch('http://127.0.0.1:'+port+'/json')).json();
  ws=new WebSocket(targets.find(t=>t.type==='page').webSocketDebuggerUrl);
  await new Promise((resolve,reject)=>{ws.onopen=resolve;ws.onerror=reject;});
  let seq=0;
  ws.onmessage=e=>{const message=JSON.parse(e.data);if(message.method==='Tracing.dataCollected')tracing.push(...message.params.value);if(argv.includes('--verbose')&&message.method==='Runtime.consoleAPICalled')console.log('CONSOLE',message.params.args.map(a=>a.value||a.description).join(' '));if(message.method==='Page.javascriptDialogOpening')console.log('DIALOG',JSON.stringify(message.params));if(message.id){const p=pending.get(message.id);if(!p)return;clearTimeout(p.timer);pending.delete(message.id);message.error?p.reject(message.error):p.resolve(message.result);}else events.push(message);};
  cmd=(method,params={})=>new Promise((resolve,reject)=>{
   const id=++seq;const timer=setTimeout(()=>{pending.delete(id);reject(new Error('CDP timeout: '+method+' '+JSON.stringify(params).slice(0,180)));},30000);
   pending.set(id,{resolve,reject,timer});ws.send(JSON.stringify({id,method,params}));
  });
  if(argv.includes('--browser-trace'))await cmd('Tracing.start',{categories:'devtools.timeline,disabled-by-default-v8.cpu_profiler,v8,blink.user_timing',transferMode:'ReportEvents'});
  await cmd('Page.enable');await cmd('Runtime.enable');await cmd('Network.enable');
  if(argv.includes('--block-engine'))await cmd('Network.setBlockedURLs',{urls:['*.engine.*.js']});
  if(argv.includes('--block-wasm'))await cmd('Network.setBlockedURLs',{urls:['*.wasm']});
  await cmd('Emulation.setCPUThrottlingRate',{rate});
  const injected=`window.__trace={tasks:[],gaps:[],phases:[]};new PerformanceObserver(list=>{for(const e of list.getEntries())__trace.tasks.push({start:e.startTime,duration:e.duration})}).observe({type:'longtask',buffered:true});let last=performance.now();setInterval(()=>{const now=performance.now();if(now-last>200)__trace.gaps.push({start:last,duration:now-last});last=now},50);new MutationObserver(()=>{const p=document.getElementById('phase');const text=p?p.textContent:'ready';if(__trace.phases.at(-1)?.text!==text)__trace.phases.push({time:performance.now(),text})}).observe(document,{subtree:true,childList:true,characterData:true});`;
  let source=injected;
  const fixturePath=option('--save-fixture',null);
  if(fixturePath){
   const fixture=fs.readFileSync(fixturePath,'utf8');
   source+=`let fixtureEngine;Object.defineProperty(window,'Engine',{configurable:true,get(){return fixtureEngine;},set(Original){if(Original.__fixtureWrapped){fixtureEngine=Original;return;}function Wrapped(config){const engine=new Original(config);const start=engine.start.bind(engine);engine.start=function(config){engine.copyToFS('/userfs/godot/app_userdata/Age of Collapse/dice_expedition.json',new TextEncoder().encode(${JSON.stringify(fixture)}).buffer);window.__fixtureInstalled=true;return start(config);};return engine;}Wrapped.__fixtureWrapped=true;Object.setPrototypeOf(Wrapped,Original);fixtureEngine=Wrapped;}});`;
  }
  if(argv.includes('--no-worker'))source+='window.Worker=undefined;';
  if(argv.includes('--no-jspi'))source+="WebAssembly.Suspending=undefined;WebAssembly.promising=undefined;";
  if(argv.includes('--no-parallel'))source+="const originalExtension=WebGL2RenderingContext.prototype.getExtension;const originalExtensions=WebGL2RenderingContext.prototype.getSupportedExtensions;WebGL2RenderingContext.prototype.getSupportedExtensions=function(){return (originalExtensions.call(this)||[]).filter(name=>name!=='KHR_parallel_shader_compile')};WebGL2RenderingContext.prototype.getExtension=function(name){return name==='KHR_parallel_shader_compile'?null:originalExtension.call(this,name)};";
  if(argv.includes('--no-webgl'))source+='HTMLCanvasElement.prototype.getContext=function(){return null;};window.OffscreenCanvas=undefined;';
  await cmd('Page.addScriptToEvaluateOnNewDocument',{source});
  const evaluate=async expression=>{const result=await cmd('Runtime.evaluate',{expression,returnByValue:true});if(result.exceptionDetails)throw new Error(JSON.stringify(result.exceptionDetails));return result.result.value;};
  const reports=[];
  for(const visit of (argv.includes('--cold-only')?['cold']:['cold','warm'])) {
   events=[];
   const profiling=argv.includes('--profile');
   if(profiling){await cmd('Profiler.enable');await cmd('Profiler.start');}
   const started=Date.now();
   if(visit==='cold')await cmd('Page.navigate',{url});else await cmd('Page.reload');
   let state;
   do {
    await sleep(100);
    state=JSON.parse(await evaluate(`JSON.stringify({ready:!!document.getElementById('canvas')&&!document.getElementById('loading'),startup:window.aocStartup,trace:window.__trace,resources:performance.getEntriesByType('resource').map(r=>({name:r.name,start:r.startTime,end:r.responseEnd,transfer:r.transferSize,encoded:r.encodedBodySize})),now:performance.now()})`));
   }while(!state.ready&&state.startup?.state!=='failed'&&Date.now()-started<120000);
   await sleep(100);
   state.trace=JSON.parse(await evaluate('JSON.stringify(window.__trace)'));
   if(profiling){const result=await cmd('Profiler.stop');fs.writeFileSync(path.join(output,`${index}-${visit}-cpu.json`),JSON.stringify(result.profile));}
   const readyPhase=state.startup?.timings?.ready ?? state.trace.phases.find(p=>p.text==='ready')?.time;
   const report={index,visit,cpuRate:rate,url,ready:state.ready,menuMs:readyPhase,elapsedMs:Date.now()-started,...state,
    consoleErrors:events.filter(e=>e.method==='Runtime.consoleAPICalled'&&e.params.type==='error').map(e=>e.params.args.map(a=>a.value||a.description).join(' ')),
    exceptions:events.filter(e=>e.method==='Runtime.exceptionThrown'),failedRequests:events.filter(e=>e.method==='Network.loadingFailed')};
   reports.push(report);
   fs.writeFileSync(path.join(output,`${index}-report.json`),JSON.stringify(reports,null,2));
   console.log(JSON.stringify({index,visit,ready:report.ready,menuMs:report.menuMs,maxTaskMs:Math.max(0,...state.trace.tasks.map(t=>t.duration)),maxGapMs:Math.max(0,...state.trace.gaps.map(t=>t.duration)),transferred:state.resources.reduce((sum,r)=>sum+r.transfer,0),exceptions:report.exceptions.length}));
   if(index===0&&visit==='cold'){
    const png=await cmd('Page.captureScreenshot',{format:'png'});fs.writeFileSync(path.join(output,'menu.png'),Buffer.from(png.data,'base64'));
   }
  }
  const key=async key=>{const vk=key==='Tab'?9:13;await cmd('Input.dispatchKeyEvent',{type:'keyDown',key,code:key,windowsVirtualKeyCode:vk});await cmd('Input.dispatchKeyEvent',{type:'keyUp',key,code:key,windowsVirtualKeyCode:vk});};
  const waitForMatch=async()=>{
   const deadline=Date.now()+45000;
   while(Date.now()<deadline){
    const startup=await evaluate('window.aocStartup');
    if(startup?.state==='failed')throw new Error('Match preparation failed: '+startup.error);
    if(startup?.match?.state==='ready'){await sleep(Number(option('--play-wait','300')));return;}
    await sleep(100);
   }
   throw new Error('Match never reported a rendered game frame');
  };
  if(argv.includes('--join')&&reports.at(-1).ready){
   await key('Tab');await key('Tab');await key('Enter');await sleep(300);
   await key('Enter');await waitForMatch();
   reports.at(-1).afterJoin=await evaluate('({startup:window.aocStartup,trace:window.__trace})');
   const png=await cmd('Page.captureScreenshot',{format:'png',fromSurface:true});fs.writeFileSync(path.join(output,`${index}-joined.png`),Buffer.from(png.data,'base64'));
   reports.at(-1).joinExceptions=events.filter(e=>e.method==='Runtime.exceptionThrown');
   reports.at(-1).joinErrors=events.filter(e=>e.method==='Runtime.consoleAPICalled'&&e.params.type==='error');
  }
  if(argv.includes('--play')&&reports.at(-1).ready){
   if(argv.includes('--profile'))await cmd('Profiler.start');
   if(fixturePath&&!await evaluate('window.__fixtureInstalled===true'))throw new Error('Save fixture was not installed; this flow cannot validate loading');
   if(fixturePath){for(let i=0;i<3;i++)await key('Tab');}
   await key('Enter');await waitForMatch();
   reports.at(-1).afterPlay=await evaluate(`({startup:window.aocStartup,trace:window.__trace})`);
   fs.writeFileSync(path.join(output,`${index}-report.json`),JSON.stringify(reports,null,2));
   if(!argv.includes('--skip-board-shot')){const png=await cmd('Page.captureScreenshot',{format:'png',fromSurface:true});fs.writeFileSync(path.join(output,`${index}-board.png`),Buffer.from(png.data,'base64'));}
   if(fixturePath){
    await key('Enter');await sleep(250);
    const point=await evaluate(`({x:innerWidth/2,y:innerHeight-26})`);
    await cmd('Input.dispatchMouseEvent',{type:'mousePressed',...point,button:'left',clickCount:1});
    await cmd('Input.dispatchMouseEvent',{type:'mouseReleased',...point,button:'left',clickCount:1});
    await sleep(3500);
    const combat=await cmd('Page.captureScreenshot',{format:'png',fromSurface:true});fs.writeFileSync(path.join(output,`${index}-combat.png`),Buffer.from(combat.data,'base64'));
    if(argv.includes('--combat-roll')){
     await key('Enter');await sleep(4000);
     const roll=await cmd('Page.captureScreenshot',{format:'png',fromSurface:true});fs.writeFileSync(path.join(output,`${index}-roll.png`),Buffer.from(roll.data,'base64'));
    }
   }
   const runtime=events.filter(e=>e.method==='Runtime.exceptionThrown');reports.at(-1).playExceptions=runtime;
   reports.at(-1).playConsole=events.filter(e=>e.method==='Runtime.consoleAPICalled').map(e=>({type:e.params.type,text:e.params.args.map(a=>a.value||a.description).join(' ')}));
   if(argv.includes('--profile')){const result=await cmd('Profiler.stop');fs.writeFileSync(path.join(output,`${index}-play-cpu.json`),JSON.stringify(result.profile));}
  }
  if((argv.includes('--lose-context')||argv.includes('--notify-context-loss'))&&index===0&&reports.at(-1).ready){
   if(argv.includes('--no-suspend'))await evaluate(`window.aocSuspendGame=function(){console.log('suspend skipped')}; const fail=window.aocLoadingFailed;window.aocLoadingFailed=function(error){console.log('before failure');fail(error);console.log('after failure')}; true`);
   if(argv.includes('--notify-context-loss')) await evaluate(`document.getElementById('canvas').dispatchEvent(new Event('webglcontextlost',{cancelable:true})); true`);
   else await evaluate(`setTimeout(()=>document.getElementById('canvas').getContext('webgl2').getExtension('WEBGL_lose_context').loseContext(),0); true`);
   await sleep(500);
   reports.at(-1).contextLoss=await evaluate(`({state:window.aocStartup.state,retryVisible:!document.getElementById('retry').hidden,message:document.getElementById('failure').textContent})`);
   reports.at(-1).dialogs=events.filter(e=>e.method==='Page.javascriptDialogOpening');
   if(argv.includes('--retry')) {
    await evaluate(`document.getElementById('retry').click(); true`);
    await sleep(300);
    let retryReady=false;
    for(let i=0;i<100;i++){
     try {retryReady=await evaluate(`window.aocStartup?.state==='ready'`);}catch(_){/* Navigation replaces the execution context. */}
     if(retryReady)break;
     await sleep(100);
    }
    reports.at(-1).retryReady=retryReady;
    if(!retryReady)throw new Error('Retry did not reopen the menu');
   }

  }
  reports.at(-1).finalStartup=await evaluate('window.aocStartup');
  reports.at(-1).dialogs=events.filter(e=>e.method==='Page.javascriptDialogOpening');
  return reports;
 }catch(error){
  fs.writeFileSync(path.join(output,`${index}-failure.json`),JSON.stringify({error:String(error),
   exceptions:events.filter(e=>e.method==='Runtime.exceptionThrown'),
   consoleErrors:events.filter(e=>e.method==='Runtime.consoleAPICalled'&&e.params.type==='error')},null,2));
  throw error;
 }finally{
  if(argv.includes('--browser-trace')&&cmd){try{await cmd('Tracing.end');await sleep(1000);fs.writeFileSync(path.join(output,`${index}-trace.json`),JSON.stringify({traceEvents:tracing}));}catch(error){console.error('Trace flush:',error);}}
  for(const p of pending.values()){clearTimeout(p.timer);p.reject(new Error('Browser closed'));}pending.clear();
  if(ws)ws.close();chrome.kill();await new Promise(resolve=>chrome.exitCode!==null?resolve():chrome.once('exit',resolve));
  // These are profiles created by this invocation; no user browser data.
  fs.rmSync(profile,{recursive:true,force:true});
 }
}
(async()=>{
 const results=[];
 for(let i=0;i<runs;i++){
  results.push(...await sample(i));
  fs.writeFileSync(path.join(output,'report.json'),JSON.stringify(results,null,2));
 }
 console.log('Evidence: '+output);
 if(argv.includes('--strict')&&results.some(r=>!r.ready||r.finalStartup?.state==='failed'
   ||r.exceptions.length||r.consoleErrors.length||r.playExceptions?.length
   ||r.playConsole?.some(e=>e.type==='error')||r.joinExceptions?.length||r.joinErrors?.length||r.dialogs?.length)){
  throw new Error('Browser acceptance failed; inspect report.json and captures');
 }
 const budget=Number(option('--max-task-ms','Infinity'));
 if(results.some(r=>[r.trace,r.afterPlay?.trace,r.afterJoin?.trace].some(trace=>trace?.tasks.some(t=>t.duration>budget)))){
  throw new Error('Startup task budget exceeded: '+budget+' ms');
 }
})().catch(error=>{console.error(error);process.exitCode=1;});
