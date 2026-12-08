// Exercise the actual shell controller with deterministic browser/engine doubles.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const source = fs.readFileSync(`${__dirname}/../game/presentation/web_shell.html`, 'utf8').match(/<script>\n([\s\S]*?)<\/script>/)[1];
function browser(options = {}) {
 let now = 0;
 const events = [], intervals = new Map(), timeouts = new Map();
 let id = 0;
 const nodes = Object.fromEntries(['loading','phase','failure','retry','progress','percent','download','canvas'].map(name => [name, {
  hidden: ['failure','retry'].includes(name), isConnected: true, textContent: '',
  handlers: {}, addEventListener(type, fn) { this.handlers[type] = fn; },
  remove() { this.isConnected = false; }, removeAttribute() {}, focus() { this.focused = true; },
  getContext() { events.push('fallback probe'); return options.noGL ? null : {getExtension() {return {loseContext() {events.push('released fallback');}};}}; }
 }]));
 const document = {
  hidden: false, handlers: {}, getElementById: name => nodes[name],
  createElement: name => name==='canvas'?nodes.canvas:{tagName:'SCRIPT'},
  addEventListener(type, fn) { this.handlers[type] = fn; },
  body: {appendChild(node) {node.isConnected = true;if(node.tagName==='SCRIPT'){events.push('script '+node.src);queueMicrotask(()=>node.onload());}}}
 };
 class Engine {
  constructor(config) { events.push('engine'); this.config = config; Engine.instance = this; }
  requestQuit() {events.push('quit');}
  init() { events.push('download wasm'); return options.rejectDownload ? Promise.reject(new Error('network failed')) : Promise.resolve(); }
  preloadFile() { events.push('download pack'); return options.rejectPack ? Promise.reject(new Error('pack missing')) : Promise.resolve(); }
  start(config) { events.push('start'); this.args = config.args; return options.rejectStart ? Promise.reject(new Error('engine failed')) : Promise.resolve(); }
 }
 class Worker {
  constructor() { events.push('worker probe'); if(options.workerHangs)return; queueMicrotask(() => this.onmessage({data: !options.workerNoGL})); }
  terminate() { events.push('terminated worker'); }
 }
 const window = {Engine:options.noEngine?undefined:Engine,aocSuspendGame() {events.push('suspend');},isSecureContext: !options.insecure, location: {reload() {events.push('reload');}}, handlers: {}, addEventListener(type, fn) {this.handlers[type] = fn;}};
 const context = vm.createContext({window,document,Engine:options.noEngine?undefined:Engine,Worker: options.noWorker ? undefined : Worker,
  OffscreenCanvas: class {}, Blob: class {}, URL: {createObjectURL() {return 'blob:probe';}, revokeObjectURL() {events.push('revoked worker URL');}},
  fetch() {}, WebAssembly: options.jspi?{RuntimeError:WebAssembly.RuntimeError,Suspending:class {},promising() {}}:{RuntimeError:WebAssembly.RuntimeError}, performance: {now: () => now}, requestAnimationFrame: fn => queueMicrotask(fn),
  setTimeout(fn, ms) {if(ms === 0) {queueMicrotask(fn); return ++id;} timeouts.set(++id, fn);return id;}, clearTimeout: i => timeouts.delete(i),
  setInterval(fn) {intervals.set(++id,fn);return id;}, clearInterval: i => intervals.delete(i),
 });
 vm.runInContext(source, context);
 return {window,nodes,events,Engine,document,intervals, async start() {await window.aocStartGame({executable:'index',mainPack:'index.hash.pck',args:['--seed','5']});},
  async load(config) {window.aocLoadEngine(config);await new Promise(setImmediate);},
  advance(ms) {now+=ms;for(const fn of intervals.values()) fn();}, expireWorker() {for(const fn of timeouts.values()) fn();}};
}
(async () => {
 const dual={executable:'index.fast',aocRequiresJspi:true,aocFallback:{executable:'index.stock',aocRequiresJspi:false}};
 let selected=browser();await selected.load(dual);assert.equal(selected.window.aocStartup.engine,'compatibility');assert.equal(selected.Engine.instance.config.executable,'index.stock');
 await selected.load(dual);assert.equal(selected.events.filter(x=>x.startsWith('script ')).length,1);
 selected=browser({jspi:true});await selected.load(dual);assert.equal(selected.window.aocStartup.engine,'jspi');assert.equal(selected.Engine.instance.config.executable,'index.fast');
 selected=browser();await selected.load({executable:'index.fast',aocRequiresJspi:true});assert.equal(selected.window.aocStartup.state,'failed');
 let b = browser(); await b.start();
 assert.deepEqual(b.events.slice(0,4), ['engine','download wasm','download pack','worker probe']);
 assert(b.events.includes('terminated worker') && b.events.includes('revoked worker URL'));
 assert.equal(b.window.aocStartup.state,'menu');
 assert.deepEqual(Array.from(b.Engine.instance.args),['--main-pack','index.hash.pck','--seed','5']);
 await b.start(); assert.equal(b.events.filter(x=>x==='engine').length,1);
 b.advance(30001); assert.equal(b.nodes.failure.hidden,false); assert.equal(b.nodes.retry.hidden,true);
 b.advance(90000); assert.equal(b.nodes.retry.hidden,false);
 b.window.aocGameReady(); assert.equal(b.nodes.loading.isConnected,false); assert.equal(b.intervals.size,0);
 assert.equal(b.window.aocStartup.state,'ready');assert.equal(b.nodes.canvas.focused,true);
 b.window.aocMatchPreparing();b.advance(20);b.window.aocMatchStage('board');b.advance(20);b.window.aocMatchReady();
 assert.equal(b.window.aocStartup.match.state,'ready');assert(b.window.aocStartup.match.timings.ready>b.window.aocStartup.match.timings.board);
 let stopped=false;b.nodes.canvas.handlers.webglcontextlost({preventDefault() {},stopImmediatePropagation() {stopped=true;}});assert(stopped);
 assert.equal(b.nodes.loading.isConnected,true);assert.equal(b.window.aocStartup.state,'failed');assert(b.events.includes('suspend'));assert.equal(b.nodes.retry.focused,true);
 b.window.aocMatchReady();assert.equal(b.window.aocStartup.match.state,'failed');
 b.nodes.retry.handlers.click();assert(b.events.includes('reload'));
 b = browser({rejectDownload:true});await b.start(); assert.equal(b.window.aocStartup.state,'failed');
 b.window.aocGameReady();assert.equal(b.window.aocStartup.state,'failed');assert(!b.events.includes('start'));
 for(const option of ['rejectPack','rejectStart']) {b=browser({[option]:true});await b.start();assert.equal(b.window.aocStartup.state,'failed');}
 b = browser({workerHangs:true});const pending=b.start();for(let i=0;i<12;i++)await Promise.resolve();b.expireWorker();await pending;assert.equal(b.window.aocStartup.state,'failed');assert(!b.events.includes('fallback probe'));
 b = browser({noWorker:true});await b.start();assert(b.events.includes('released fallback'));assert(b.events.includes('start'));
 b = browser({workerNoGL:true});await b.start();assert(b.events.includes('fallback probe'));assert(b.events.includes('start'));
 b = browser({noWorker:true,noGL:true});await b.start();assert.equal(b.window.aocStartup.state,'failed');assert(!b.events.includes('start'));
 b = browser();b.window.aocLoadingFailed(new Error('WebAssembly CompileError: local count too large'));assert(!b.nodes.failure.textContent.includes('local count'));assert(b.window.aocStartup.error.includes('local count'));
 b = browser({noEngine:true});await b.start();assert.equal(b.window.aocStartup.state,'failed');assert(!b.events.includes('engine'));
 b = browser({insecure:true});await b.start();assert.equal(b.window.aocStartup.state,'failed');
 b = browser();await b.start();b.advance(29000);b.document.hidden=true;b.advance(90000);assert.equal(b.nodes.failure.hidden,true);
 b.document.hidden=false;b.document.handlers.visibilitychange();b.advance(2000);assert.equal(b.nodes.failure.hidden,true);
 b.Engine.instance.config.onProgress(50,100);b.advance(31000);assert.equal(b.nodes.failure.hidden,false);
 b.Engine.instance.config.onProgress(60,100);assert.equal(b.nodes.failure.hidden,true);
 b.Engine.instance.config.onExit(1);assert.equal(b.window.aocStartup.state,'failed');
 for(const type of ['error','unhandledrejection']) {
  b=browser();await b.start();b.window.aocGameReady();
  const field=type==='error'?'error':'reason';
  b.window.handlers[type]({[field]:new Error('optional browser feature failed')});
  assert.equal(b.window.aocStartup.state,'ready');
  b.window.handlers[type]({[field]:new WebAssembly.RuntimeError('unreachable')});
  assert.equal(b.window.aocStartup.state,'failed');assert(b.events.includes('suspend'));assert.equal(b.nodes.retry.hidden,false);
 }
 b=browser();await b.start();b.window.aocGameReady();b.window.aocMatchPreparing();
 b.advance(30001);assert.equal(b.nodes.loading.isConnected,true);assert.equal(b.nodes.retry.hidden,true);
 b.advance(90000);assert.equal(b.nodes.retry.hidden,false);
 b.window.aocMatchStage('board');assert.equal(b.nodes.retry.hidden,true);
 b.window.aocMatchReady();assert.equal(b.nodes.loading.isConnected,false);assert.equal(b.intervals.size,0);
 console.log('PASS: web startup recovery and asynchronous preflight');
})().catch(error => {console.error(error);process.exitCode=1;});
