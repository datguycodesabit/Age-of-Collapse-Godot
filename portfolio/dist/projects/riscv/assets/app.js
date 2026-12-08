'use strict';

const project = window.RISCV_PROJECT;
const get = id => document.getElementById(id);
const files = new Map(project.files.map(file => [file.path, file]));
const escapeHtml = text => text.replace(/[&<>"']/g, char => ({'&':'&amp;', '<':'&lt;', '>':'&gt;', '"':'&quot;', "'":'&#39;'}[char]));
const cpuOrder = ['cpu_pkg', 'alu', 'immediate_generator', 'register_file', 'program_counter', 'next_pc', 'decoder', 'load_store_unit', 'cpu_core'];
const priority = path => {
  const index = cpuOrder.findIndex(name => path === `rtl/cpu/${name}.sv`);
  return index < 0 ? cpuOrder.length : index;
};
const orderedFiles = [...project.files].sort((a, b) => priority(a.path) - priority(b.path) || a.path.localeCompare(b.path));
const fileIds = new Map(orderedFiles.map((file, index) => [file.path, `file-${index}`]));
let activeSelection;
let selectionWasHandled = false;

function highlight(text) {
  const pattern = /(\/\/.*$|"(?:\\.|[^"\\])*"|\b(?:module|endmodule|package|endpackage|input|output|inout|logic|wire|reg|typedef|enum|struct|always_comb|always_ff|always|begin|end|if|else|unique|case|endcase|default|assign|localparam|parameter|import|function|endfunction|for|return|void|int|unsigned|volatile|static|const|include|define|posedge|negedge)\b|\b\d+(?:'[sS]?[bBoOdDhH][\da-fA-F_xXzZ]+)?\b)/g;
  let result = '', cursor = 0;
  for (const match of text.matchAll(pattern)) {
    result += escapeHtml(text.slice(cursor, match.index));
    const token = match[0];
    const type = token.startsWith('//') ? 'comment' : token.startsWith('"') ? 'string' : /^\d/.test(token) ? 'number' : 'keyword';
    result += `<span class="syntax-${type}">${escapeHtml(token)}</span>`;
    cursor = match.index + token.length;
  }
  return result + escapeHtml(text.slice(cursor));
}

let activePath;
const readerScroll = get('reader-scroll');
const groups = [
  {title: 'CPU', description: 'Instructions, registers & execution', match: p => p.startsWith('rtl/cpu/')},
  {title: 'Memory', description: 'Boot, storage & DDR3 interfaces', match: p => p.startsWith('rtl/memory/')},
  {title: 'System fabric', description: 'Routing, arbitration & memory-mapped I/O', match: p => /^rtl\/(fabric|mmio|fifo|common)\//.test(p)},
  {title: 'Graphics', description: 'Geometry, rasterization & depth', match: p => p.startsWith('rtl/gpu/')},
  {title: 'Video output', description: 'Scanout, timing & display encoding', match: p => p.startsWith('rtl/video/') || /^rtl\/(scanout|scanout_fifo|video_timing|viewport)\.sv$/.test(p)},
  {title: 'Floating point', description: 'FP16 arithmetic & accelerator control', match: p => p.startsWith('rtl/fp16/')},
  {title: 'FPGA integration', description: 'Top-level modules, clocks & probes', match: p => p.startsWith('fpga/')},
  {title: 'Software', description: 'Runtime, drivers & demonstration programs', match: p => p.startsWith('software/')},
  {title: 'Testbenches', description: 'Simulation & verification source', match: p => p.startsWith('tb/')},
  {title: 'Project files', description: 'Supporting source & documentation', match: () => true}
];
let architectureExplorer;
function renderArchitecture() {
  architectureExplorer = window.createArchitectureExplorer({groups, orderedFiles});
  get('file-total').textContent = `${files.size} files`;
}
function resetNotes() {
  window.getSelection()?.removeAllRanges();
  get('selection-notes').classList.remove('is-open');
  document.querySelectorAll('.code-line.is-selected').forEach(row => row.classList.remove('is-selected'));
  activeSelection = undefined;
  get('note-location').textContent = '';
  get('notes-list').innerHTML = '<p class="empty-notes">Select a line of code to read its note.</p>';
  get('copy-link').hidden = true;
  get('action-status').textContent = '';
}
function openFile(path, updateLink = true) {
  const file = files.get(path);
  if (!file) return;
  resetNotes();
  architectureExplorer?.selectFile(path, updateLink || new URLSearchParams(location.hash.slice(1)).has('file'));
  activePath = path;
  const lines = file.code.replace(/\n$/, '').split('\n');
  const noteLines = new Set(file.notes.map(note => note.line));
  const id = fileIds.get(path);
  get('file-sequence').innerHTML = `<article class="source-file" id="${id}" data-file="${escapeHtml(path)}" aria-labelledby="${id}-heading">
    <header class="file-heading"><div><h3 id="${id}-heading">${escapeHtml(path.split('/').pop())}</h3><p class="file-path">${escapeHtml(path)}</p></div><span class="muted">${lines.length} lines</span></header>
    <div class="source-scroll" tabindex="0" aria-label="${escapeHtml(path)} source code"><pre>${lines.map((line, index) => {
      const n = index + 1;
      return `<span class="code-line ${noteLines.has(n) ? 'has-note' : ''}" data-line="${n}" id="${id}-L${n}"><button type="button" class="line-number" aria-label="${escapeHtml(path)}, line ${n}${noteLines.has(n) ? ', with note' : ''}">${n}</button><span class="line-code">${highlight(line) || ' '}</span></span>`;
    }).join('')}</pre></div>
  </article>`;
  const index = orderedFiles.indexOf(file);
  get('previous-file').disabled = index === 0;
  get('next-file').disabled = index === orderedFiles.length - 1;
  readerScroll.scrollTop = 0;
  readerScroll.scrollLeft = 0;
  get('reader-status').textContent = path;
  if (updateLink) history.replaceState(null, '', `#${new URLSearchParams({file:path})}`);
}
get('architecture-map').addEventListener('click', event => {
  const button = event.target.closest('[data-open-file]');
  if (button) openFile(button.dataset.openFile);
});
for (const [id, delta] of [['previous-file', -1], ['next-file', 1]]) {
  get(id).addEventListener('click', () => {
    const index = orderedFiles.findIndex(file => file.path === activePath);
    if (orderedFiles[index + delta]) openFile(orderedFiles[index + delta].path);
  });
}

function showNotes(path, start, end = start, updateLink = true) {
  const file = files.get(path);
  if (!file) return;
  const count = file.code.replace(/\n$/, '').split('\n').length;
  if (!Number.isInteger(start) || !Number.isInteger(end) || start < 1 || end > count || end < start) return;
  activeSelection = {path, start, end};
  document.querySelectorAll('.code-line.is-selected').forEach(row => row.classList.remove('is-selected'));
  const article = get(fileIds.get(path));
  article.querySelectorAll('.code-line').forEach(row => {
    const line = Number(row.dataset.line);
    row.classList.toggle('is-selected', line >= start && line <= end);
  });
  const authored = file.notes.filter(note => note.line >= start && note.line <= end);
  const comments = file.code.split('\n').slice(start - 1, end).filter(line => line.trim().startsWith('//')).map(line => line.trim().slice(2).trim());
  get('note-location').textContent = `${path} · L${start}${end > start ? `–${end}` : ''}`;
  get('notes-list').innerHTML = authored.length ? authored.map(note => `<div class="selected-note"><span class="note-line">L${note.line}</span><p>${escapeHtml(note.text)}</p></div>`).join('') : comments.length ? `<div class="selected-note"><p>${escapeHtml(comments.join('\n'))}</p></div>` : '<p class="empty-notes">No note added for this selection.</p>';
  get('selection-notes').classList.add('is-open');
  get('copy-link').hidden = false;
  get('action-status').textContent = '';
  if (updateLink) {
    const params = new URLSearchParams({file: path, line: start, ...(end > start ? {end} : {})});
    history.replaceState(null, '', `#${params}`);
  }
}

function selectedRow(node) {
  const element = node?.nodeType === Node.ELEMENT_NODE ? node : node?.parentElement;
  return element?.closest('.code-line');
}

function handleTextSelection() {
  const selection = window.getSelection();
  if (!selection || selection.isCollapsed || !selection.rangeCount) return false;
  const range = selection.getRangeAt(0);
  const startRow = selectedRow(range.startContainer);
  const endRow = selectedRow(range.endContainer);
  if (!startRow || !endRow || startRow.closest('.source-file') !== endRow.closest('.source-file')) return false;
  const path = startRow.closest('.source-file').dataset.file;
  const start = Number(startRow.dataset.line);
  const end = Number(endRow.dataset.line);
  showNotes(path, start, end);
  return true;
}

get('file-sequence').addEventListener('pointerup', event => {
  selectionWasHandled = !event.target.closest('.line-number') && handleTextSelection();
});
get('file-sequence').addEventListener('keyup', event => {
  if (event.key === 'Shift' || event.key.startsWith('Arrow')) handleTextSelection();
});
get('file-sequence').addEventListener('click', event => {
  const button = event.target.closest('.line-number');
  if (button) {
    window.getSelection()?.removeAllRanges();
    const row = button.closest('.code-line');
    showNotes(row.closest('.source-file').dataset.file, Number(row.dataset.line));
    selectionWasHandled = false;
    return;
  }
  if (selectionWasHandled) { selectionWasHandled = false; return; }
  if (handleTextSelection()) return;
  const row = event.target.closest('.code-line');
  if (row) showNotes(row.closest('.source-file').dataset.file, Number(row.dataset.line));
});
get('close-notes').addEventListener('click', () => {
  resetNotes();
  if (activePath) history.replaceState(null, '', `#${new URLSearchParams({file:activePath})}`);
});
get('copy-link').addEventListener('click', async () => {
  try {
    await navigator.clipboard.writeText(location.href);
    get('action-status').textContent = 'Link copied';
  } catch {
    get('action-status').textContent = 'Copy unavailable in this browser.';
  }
});
function readLocation() {
  const params = new URLSearchParams(location.hash.slice(1));
  const path = params.get('file');
  if (!files.has(path)) {
    if (!activePath) openFile('fpga/integrated_synthesis_top.sv', false);
    return;
  }
  openFile(path, false);
  if (!params.has('line')) return;
  const line = Number(params.get('line'));
  const end = params.has('end') ? Number(params.get('end')) : line;
  showNotes(path, line, end, false);
  const row = get(`${fileIds.get(path)}-L${line}`);
  if (row && activeSelection) {
    readerScroll.scrollTop = row.getBoundingClientRect().top - readerScroll.getBoundingClientRect().top + readerScroll.scrollTop - readerScroll.clientHeight / 2;
    get('source-reader').scrollIntoView({block: 'start'});
  }
}
renderArchitecture();
readLocation();
window.addEventListener('hashchange', readLocation);
