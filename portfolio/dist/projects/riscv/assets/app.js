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

function renderFiles() {
  get('file-sequence').innerHTML = orderedFiles.map(file => {
    const lines = file.code.replace(/\n$/, '').split('\n');
    const noteLines = new Set(file.notes.map(note => note.line));
    const id = fileIds.get(file.path);
    return `<article class="source-file" id="${id}" data-file="${escapeHtml(file.path)}" aria-labelledby="${id}-heading">
      <header class="file-heading"><div><h3 id="${id}-heading">${escapeHtml(file.path.split('/').pop())}</h3><p class="file-path">${escapeHtml(file.path)}</p></div><span class="muted">${lines.length} lines</span></header>
      <div class="source-scroll" tabindex="0" aria-label="${escapeHtml(file.path)} source code"><pre>${lines.map((line, index) => {
        const n = index + 1;
        return `<span class="code-line ${noteLines.has(n) ? 'has-note' : ''}" data-line="${n}" id="${id}-L${n}"><button type="button" class="line-number" aria-label="${escapeHtml(file.path)}, line ${n}${noteLines.has(n) ? ', with note' : ''}">${n}</button><span class="line-code">${highlight(line) || ' '}</span></span>`;
      }).join('')}</pre></div>
    </article>`;
  }).join('');
  get('file-total').textContent = `${files.size} source files`;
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
  window.getSelection()?.removeAllRanges();
  get('selection-notes').classList.remove('is-open');
  document.querySelectorAll('.code-line.is-selected').forEach(row => row.classList.remove('is-selected'));
  activeSelection = undefined;
  get('note-location').textContent = '';
  get('notes-list').innerHTML = '<p class="empty-notes">Select a line of code to read its note.</p>';
  get('copy-link').hidden = true;
  history.replaceState(null, '', location.pathname + location.search);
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
  if (!files.has(path)) return;
  const line = Number(params.get('line')) || 1;
  showNotes(path, line, Number(params.get('end')) || line, false);
  get(`${fileIds.get(path)}-L${line}`)?.scrollIntoView({block: 'center'});
}
renderFiles();
readLocation();
window.addEventListener('hashchange', readLocation);
fetch('assets/definitions.json').then(response => {
  if (!response.ok) throw new Error('Definitions unavailable');
  return response.json();
}).then(definitions => {
  get('definitions-list').innerHTML = definitions.map(item => `<div class="definition"><h3>${escapeHtml(item.term)}</h3><p>${escapeHtml(item.text)}</p></div>`).join('');
}).catch(() => {
  get('definitions-list').innerHTML = '<p class="empty-notes">Definitions could not be loaded. Reload to try again.</p>';
});
