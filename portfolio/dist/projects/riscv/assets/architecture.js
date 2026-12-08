'use strict';

window.createArchitectureExplorer = function ({groups, orderedFiles}) {
  const host = document.getElementById('architecture-map');
  const escape = value => value.replace(/[&<>"']/g, char => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[char]));
  const assigned = new Set(), expanded = new Set(), nodes = new Map(), fileNodes = new Map();
  let nextId = 0;
  function makeNode(kind, title, parent = null, path = '') {
    const node = {id:`node-${nextId++}`, kind, title, parent, path, children:[], count:0};
    nodes.set(node.id, node);
    if (parent) parent.children.push(node);
    return node;
  }
  const branches = groups.map(group => {
    const members = orderedFiles.filter(file => !assigned.has(file.path) && group.match(file.path));
    members.forEach(file => assigned.add(file.path));
    const branch = makeNode('subsystem', group.title);
    if (!members.length) return branch;
    const common = members[0].path.split('/').slice(0,-1);
    while (common.length && !members.every(file => file.path.startsWith(common.join('/')+'/'))) common.pop();
    for (const file of members) {
      const parts = file.path.split('/').slice(common.length);
      let parent = branch;
      for (const folder of parts.slice(0,-1)) {
        let child = parent.children.find(node => node.kind === 'folder' && node.title === folder);
        if (!child) child = makeNode('folder', folder, parent);
        parent = child;
      }
      const leaf = makeNode('file', parts.at(-1), parent, file.path);
      fileNodes.set(file.path, leaf);
    }
    return branch;
  }).filter(node => node.children.length);
  function countFiles(node) {
    node.count = node.kind === 'file' ? 1 : node.children.reduce((sum, child) => sum + countFiles(child),0);
    return node.count;
  }
  branches.forEach(countFiles);
  const world = {width:1000,height:440};
  let positions = new Map();
  let focusedSubsystem = null, overviewView = null;
  let selectedPath, explicitView = false, listView = matchMedia('(max-width: 700px)').matches;
  let view = {x:0,y:0,scale:1}, initialized = false;
  const pointers = new Map();
  let gesture, suppressClick = false;
  const clamp = (value,min,max) => Math.max(min,Math.min(max,value));
  host.innerHTML = `<div class="tree-controls"><div class="tree-view-switch" role="group" aria-label="Explorer view"><button type="button" id="diagram-view" aria-pressed="${!listView}">Diagram</button><button type="button" id="list-view" aria-pressed="${listView}">List view</button><button type="button" id="collapse-tree" hidden>Collapse folders</button></div><div id="zoom-controls" role="group" aria-label="Diagram zoom"><button type="button" id="zoom-out" aria-label="Zoom out">−</button><output id="zoom-level" aria-label="Zoom level">100%</output><button type="button" id="zoom-in" aria-label="Zoom in">+</button><button type="button" id="fit-tree">Fit diagram</button></div><button type="button" id="close-subsystem" hidden aria-label="Back to whole computer" title="Back to computer"><span aria-hidden="true">×</span></button></div><p id="tree-instructions" class="tree-hint">Open a subsystem to explore its tree · drag to pan · + / − to zoom</p><div id="tree-viewport" class="tree-viewport" tabindex="0" role="region" aria-label="Draggable source tree" aria-describedby="tree-instructions"><div id="tree-world" class="tree-world"></div></div><div id="tree-list" class="tree-list" role="group" aria-label="Expandable source files"></div>`;
  const get = id => host.querySelector(`#${id}`);
  const viewport = get('tree-viewport'), stage = get('tree-world');
  function fitScale() { return Math.min((viewport.clientWidth-32)/world.width,(viewport.clientHeight-32)/world.height,1); }
  function minimumScale() { return Math.max(.001,Math.min(.25,fitScale())); }
  function paint() {
    viewport.scrollTop = 0; viewport.scrollLeft = 0;
    stage.style.transform = `translate(${view.x}px, ${view.y}px) scale(${view.scale})`;
    get('zoom-level').textContent = `${Math.round(view.scale*100)}%`;
    get('zoom-out').disabled = view.scale <= minimumScale()+.00001;
    get('zoom-in').disabled = view.scale >= 2;
  }
  function fit() {
    if (!viewport.clientWidth || !viewport.clientHeight) return;
    view.scale = Math.max(.001,fitScale());
    view.x = (viewport.clientWidth-world.width*view.scale)/2;
    view.y = (viewport.clientHeight-world.height*view.scale)/2;
    initialized = true;
    paint();
  }
  function zoom(scale,x=viewport.clientWidth/2,y=viewport.clientHeight/2) {
    const next = clamp(scale,minimumScale(),2), ratio = next/view.scale;
    view = {x:x-(x-view.x)*ratio,y:y-(y-view.y)*ratio,scale:next};
    paint();
  }
  function visibleChildren(node) { return focusedSubsystem && (node===focusedSubsystem || expanded.has(node.id)) ? node.children : []; }
  function button(node,variant) {
    const current = node.path === selectedPath ? ' aria-current="true"' : '';
    if (node.kind === 'file') return `<button type="button" class="tree-node file-node ${variant}" data-open-file="${escape(node.path)}" data-node="${node.id}" title="${escape(node.path)}" aria-label="${escape(node.path)}"${current}><span>${escape(node.title)}</span></button>`;
    if (node===focusedSubsystem) return `<div class="tree-node subsystem-node ${variant} focus-root"><span>${escape(node.title)}</span><small>${node.count} files</small></div>`;
    return `<button type="button" class="tree-node ${node.kind}-node ${variant}" data-toggle-node="${node.id}" data-node="${node.id}" aria-expanded="${!!visibleChildren(node).length}" aria-controls="${variant}-children-${node.id}"><span>${escape(node.title)}</span><small>${node.count} files</small><span class="tree-disclosure" aria-hidden="true">${visibleChildren(node).length ? '−' : '+'}</span></button>`;
  }
  function listNode(node) {
    return `<li>${button(node,'list-node')}${node.kind !== 'file' ? `<ul id="list-node-children-${node.id}" ${visibleChildren(node).length ? '' : 'hidden'}>${visibleChildren(node).map(listNode).join('')}</ul>` : ''}</li>`;
  }
  function reveal(box) {
    if (listView || !box) return;
    const left = box.x*view.scale+view.x, right = (box.x+box.width)*view.scale+view.x;
    const top = box.y*view.scale+view.y, bottom = (box.y+box.height)*view.scale+view.y;
    if (right > viewport.clientWidth-20) view.x -= right-viewport.clientWidth+20;
    if (left < 20) view.x += 20-left;
    if (bottom > viewport.clientHeight-20) view.y -= bottom-viewport.clientHeight+20;
    if (top < 20) view.y += 20-top;
    paint();
  }
  function renderTree(anchorId) {
    const previous = positions.get(anchorId);
    positions = new Map();
    const measurements = new Map();
    function measure(node) {
      if (measurements.has(node.id)) return measurements.get(node.id);
      const header = node.kind === 'subsystem' ? 76 : node.kind === 'folder' ? 50 : 58;
      const children = visibleChildren(node), rows = [];
      for (let i=0;i<children.length;i++) {
        const child = children[i];
        if (child.kind === 'file' && children[i+1]?.kind === 'file') rows.push([child,children[++i]]);
        else rows.push([child]);
      }
      const rowSizes = rows.map(row=>({width:row.reduce((sum,child)=>sum+measure(child).width,0)+(row.length-1)*20,height:Math.max(...row.map(child=>measure(child).height))}));
      const width = children.length ? Math.max(node.kind==='subsystem' ? 300 : 264, ...rowSizes.map(row=>row.width+40)) : node.kind==='subsystem' ? 168 : 224;
      const height = header + (children.length ? 30+rowSizes.reduce((sum,row)=>sum+row.height,0)+Math.max(0,rows.length-1)*24+20 : 0);
      const size = {width,height,header,rows,rowSizes};
      measurements.set(node.id,size);
      return size;
    }
    const widths = Array.from({length:5},(_,col)=>Math.max(196,...branches.filter((_,i)=>i%5===col).map(node=>measure(node).width+28)));
    const xs = widths.map((_,col)=>24+widths.slice(0,col).reduce((a,b)=>a+b,0));
    world.width = widths.reduce((a,b)=>a+b,0)+48;
    const edges = [], markup = [], frames = [];
    function layout(node,x,y) {
      const size = measure(node), children = visibleChildren(node);
      const box = {x,y,width:size.width,height:size.header};
      positions.set(node.id,box);
      if (children.length) frames.push(`<div class="tree-box ${node.kind}-box" data-box="${node.id}" aria-hidden="true" style="left:${x}px;top:${y}px;width:${size.width}px;height:${size.height}px"></div>`);
      markup.push(`<div class="tree-position ${node.kind}-position ${children.length ? 'box-header' : ''}" style="left:${box.x}px;top:${box.y}px;width:${box.width}px;height:${box.height}px">${button(node,'diagram-node')}</div>`);
      if (node.kind !== 'file') markup.push(`<div id="diagram-node-children-${node.id}" ${children.length ? '' : 'hidden'}>`);
      let cursor = y+size.header+30;
      size.rows.forEach((row,index)=>{
        const rowSize = size.rowSizes[index];
        let childX = row.every(child=>child.kind==='file') ? x+20 : x+(size.width-rowSize.width)/2;
        for (const child of row) {
          layout(child,childX,cursor);
          const childBox = positions.get(child.id);
          edges.push(`<path d="M${x+size.width/2} ${y+size.header} V${y+size.header+10} H${x+10} V${cursor-10} H${childX+childBox.width/2} V${cursor}"/>`);
          childX += measure(child).width+20;
        }
        cursor += rowSize.height+24;
      });
      if (node.kind !== 'file') markup.push('</div>');
      return y+size.height;
    }
    let rowY = 180;
    const center = world.width/2;
    if (focusedSubsystem) {
      const size = measure(focusedSubsystem);
      world.width = size.width+48;
      world.height = size.height+48;
      layout(focusedSubsystem,24,24);
    } else {
      for (let row=0;row<Math.ceil(branches.length/5);row++) {
        let bottom = rowY;
        for (let col=0;col<5;col++) {
          const branch = branches[row*5+col];
          if (!branch) continue;
          bottom = Math.max(bottom,layout(branch,xs[col],rowY));
          const box = positions.get(branch.id), x=box.x+box.width/2;
          edges.push(`<path d="${row===0 ? `M${center} 100 V140 H${x} V${rowY}` : `M${center} 100 V120 H12 V${rowY-24} H${x} V${rowY}`}"/>`);
        }
        rowY = bottom+64;
      }
      world.height = Math.max(440,rowY-24);
    }
    stage.style.width = `${world.width}px`; stage.style.height = `${world.height}px`;
    stage.innerHTML = `${frames.join('')}<svg width="${world.width}" height="${world.height}" aria-hidden="true" class="tree-connectors">${edges.join('')}</svg>${focusedSubsystem ? '' : `<button type="button" class="tree-root" style="left:${center-120}px" data-open-file="fpga/integrated_synthesis_top.sv" title="fpga/integrated_synthesis_top.sv"><span>RISC-V32I Computer</span><small>View integration top</small></button>`}${markup.join('')}`;
    get('tree-list').innerHTML = `<ul>${(focusedSubsystem ? [focusedSubsystem] : branches).map(listNode).join('')}</ul>`;
    const next = positions.get(anchorId);
    if (previous && next) { view.x+=(previous.x-next.x)*view.scale; view.y+=(previous.y-next.y)*view.scale; }
    paint();
  }
  function setView(list) {
    listView = list;
    viewport.hidden = list;
    get('tree-list').hidden = !list;
    get('zoom-controls').hidden = list;
    get('tree-instructions').hidden = list;
    get('diagram-view').setAttribute('aria-pressed',String(!list));
    get('list-view').setAttribute('aria-pressed',String(list));
    if (!list && !initialized) fit();
  }
  function focusSubsystem(node) {
    if (!focusedSubsystem) overviewView={...view};
    focusedSubsystem=node;
    get('close-subsystem').hidden=false;
    get('collapse-tree').hidden=false;
    get('tree-instructions').textContent = `${node.title} tree · choose a file to update the reader below · drag to pan`;
    viewport.setAttribute('aria-label',`${node.title} source tree`);
    renderTree();
    if (listView) initialized=false; else fit();
  }
  function returnToComputer() {
    focusedSubsystem=null;
    get('close-subsystem').hidden=true;
    get('collapse-tree').hidden=true;
    get('tree-instructions').textContent='Open a subsystem to explore its tree · drag to pan · + / − to zoom';
    viewport.setAttribute('aria-label','Draggable source tree');
    renderTree();
    if(overviewView){view={...overviewView};paint();} else fit();
    if(!listView)viewport.focus({preventScroll:true});
  }
  host.addEventListener('click',event=>{
    const toggle=event.target.closest('[data-toggle-node]');
    if(!toggle)return;
    const node=nodes.get(toggle.dataset.toggleNode);
    if(!node)return;
    if(node.kind==='subsystem'){focusSubsystem(node);get('close-subsystem').focus({preventScroll:true});return;}
    const opening=!expanded.has(node.id);
    if(opening)expanded.add(node.id);else expanded.delete(node.id);
    renderTree(node.id);
    const surface=listView?get('tree-list'):stage;
    surface.querySelector(`[data-toggle-node="${node.id}"]`)?.focus({preventScroll:true});
    if(opening&&!listView){
      const parent=positions.get(node.id), first=positions.get(node.children[0].id);
      reveal({x:parent.x,y:parent.y,width:Math.max(parent.width,first.x+first.width-parent.x),height:first.y+first.height-parent.y});
    }
  });
  get('close-subsystem').addEventListener('click',returnToComputer);
  host.addEventListener('keydown',event=>{
    if(event.key==='Escape'&&focusedSubsystem){event.preventDefault();returnToComputer();}
  });
  get('diagram-view').addEventListener('click',()=>{explicitView=true;setView(false);});
  get('list-view').addEventListener('click',()=>{explicitView=true;setView(true);});
  get('collapse-tree').addEventListener('click',()=>{expanded.clear();renderTree();if(listView)initialized=false;else fit();});
  get('zoom-in').addEventListener('click',()=>zoom(view.scale*1.2));
  get('zoom-out').addEventListener('click',()=>zoom(view.scale/1.2));
  get('fit-tree').addEventListener('click',fit);

  function beginGesture() {
    const points = [...pointers.values()];
    if (points.length >= 2) {
      const rect = viewport.getBoundingClientRect();
      const mid = {x:(points[0].x + points[1].x) / 2 - rect.left, y:(points[0].y + points[1].y) / 2 - rect.top};
      gesture = {type:'pinch', distance: Math.max(1, Math.hypot(points[0].x-points[1].x, points[0].y-points[1].y)), mid, view:{...view}};
    } else if (points.length) gesture = {type:'pan', start:points[0], view:{...view}, moved:false};
    else gesture = undefined;
  }
  viewport.addEventListener('pointerdown', event => {
    suppressClick = false;
    if (event.button !== 0 || event.target.closest('button')) return;
    pointers.set(event.pointerId, {x:event.clientX,y:event.clientY});
    viewport.setPointerCapture(event.pointerId);
    beginGesture();
  });
  viewport.addEventListener('pointermove', event => {
    if (!pointers.has(event.pointerId)) return;
    pointers.set(event.pointerId, {x:event.clientX,y:event.clientY});
    if (gesture?.type === 'pinch' && pointers.size >= 2) {
      const points = [...pointers.values()];
      const rect = viewport.getBoundingClientRect();
      const mid = {x:(points[0].x+points[1].x)/2-rect.left,y:(points[0].y+points[1].y)/2-rect.top};
      const scale = clamp(gesture.view.scale * Math.hypot(points[0].x-points[1].x,points[0].y-points[1].y) / gesture.distance,minimumScale(),2);
      view = {scale,x:mid.x-(gesture.mid.x-gesture.view.x)*scale/gesture.view.scale,y:mid.y-(gesture.mid.y-gesture.view.y)*scale/gesture.view.scale};
      suppressClick = true;
      paint();
    } else if (gesture?.type === 'pan') {
      const dx = event.clientX - gesture.start.x, dy = event.clientY - gesture.start.y;
      if (!gesture.moved && Math.hypot(dx,dy) < 5) return;
      gesture.moved = true;
      suppressClick = true;
      viewport.classList.add('is-dragging');
      view.x = gesture.view.x + dx;
      view.y = gesture.view.y + dy;
      paint();
    }
  });
  function finishPointer(event) {
    pointers.delete(event.pointerId);
    if (viewport.hasPointerCapture(event.pointerId)) viewport.releasePointerCapture(event.pointerId);
    viewport.classList.remove('is-dragging');
    beginGesture();
  }
  viewport.addEventListener('pointerup', finishPointer);
  viewport.addEventListener('pointercancel', finishPointer);
  viewport.addEventListener('lostpointercapture', event => {
    if (pointers.has(event.pointerId)) { pointers.delete(event.pointerId); viewport.classList.remove('is-dragging'); beginGesture(); }
  });
  viewport.addEventListener('click', event => {
    if (suppressClick) { event.preventDefault(); event.stopPropagation(); suppressClick = false; }
  }, true);
  viewport.addEventListener('wheel', event => {
    if (!event.ctrlKey && !event.metaKey) return;
    event.preventDefault();
    const rect = viewport.getBoundingClientRect();
    zoom(view.scale * Math.exp(-event.deltaY * .01), event.clientX-rect.left, event.clientY-rect.top);
  }, {passive:false});
  viewport.addEventListener('keydown', event => {
    if (event.target !== viewport) return;
    const shifts = {ArrowLeft:[40,0],ArrowRight:[-40,0],ArrowUp:[0,40],ArrowDown:[0,-40]};
    if (shifts[event.key]) { event.preventDefault(); view.x+=shifts[event.key][0]; view.y+=shifts[event.key][1]; paint(); }
    else if (event.key === '+' || event.key === '=') { event.preventDefault(); zoom(view.scale*1.2); }
    else if (event.key === '-') { event.preventDefault(); zoom(view.scale/1.2); }
    else if (event.key === 'Home' || event.key === '0') { event.preventDefault(); fit(); }
  });


  const resize = new ResizeObserver(()=>{if(!listView&&!initialized)fit();});
  resize.observe(viewport);
  matchMedia('(max-width: 700px)').addEventListener('change',event=>{if(!explicitView)setView(event.matches);});
  renderTree();
  setView(listView);
  viewport.addEventListener('focusin',event=>{
    if (!event.target.matches('button:focus-visible')) return;
    const box = positions.get(event.target.dataset.node);
    if (box) reveal(box);
  });
  return {selectFile(path,revealFile=true) {
    selectedPath = path;
    const node = fileNodes.get(path);
    if (!node) return;
    let changed=false;
    if (revealFile) {
      let subsystem=node.parent;
      while(subsystem.parent)subsystem=subsystem.parent;
      if(focusedSubsystem!==subsystem)focusSubsystem(subsystem);
    }
    if (revealFile) for(let parent=node.parent;parent;parent=parent.parent) {
      if(!expanded.has(parent.id)){expanded.add(parent.id);changed=true;}
    }
    if(changed) renderTree();
    host.querySelectorAll('[data-open-file]').forEach(button=>{
      if(button.dataset.openFile===path)button.setAttribute('aria-current','true');
      else button.removeAttribute('aria-current');
    });
    if(revealFile)reveal(positions.get(node.id));
  }};
};
