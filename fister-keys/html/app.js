// fister-keys NUI
const RES = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'fister-keys';
function post(name, data) {
  return fetch('https://' + RES + '/' + name, {
    method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(data || {})
  }).catch(function () {});
}
const $ = function (id) { return document.getElementById(id); };
const DOT = '● ', MID = ' · ';
const S = { entries: [], groups: [], tab: null, suggest: [] };

// text (English defaults; the server's locale file replaces them)
let U = {
  title: 'MY KEYS', sub: 'Every server key in one place. Lit keys are in use. Red keys do two jobs at once.',
  set: 'set', clash: 'clash', clashes: 'clashes', not_set: 'not set',
  search: 'Search a key or action... e.g. radio, seatbelt, B',
  move: 'Move', change: 'Change', search_key: 'Search', close: 'Close',
  needs_look: 'Needs a look', nothing_uses: 'Nothing uses that.', all_good: 'Nothing here. All good.',
  gta_key: 'GTA KEY', good: 'GOOD', clashes_with: 'CLASHES WITH', no_key_yet: 'NO KEY YET',
  btn_set: 'SET KEY', btn_change: 'CHANGE', not_set_cap: 'NOT SET',
  changing: 'CHANGING A KEY', now_its: 'Right now it’s', and_so_is: 'and so is', now_none: 'Right now it has', no_key: 'no key',
  two_jobs: 'Two jobs, one key.', two_jobs_txt: "Pick a new key so they don't fire together.",
  step1: 'We opened <b>Settings &rsaquo; Key Bindings &rsaquo; FiveM</b> for you. If not, go there from the pause menu.',
  step2: 'Find <b id="h-find">-</b> in the list.',
  step3: 'Press <span class="cap mini">ENTER</span>, then press the key you want.',
  step4: "Close settings. We'll check it worked.",
  watching: 'Watching for your new key...', free_keys: 'Free keys you could use:',
  tip: 'Tip: pick a key your thumb or little finger can reach while you drive.', your_keys: 'Your keys'
};

function applyText(ui, brand, command) {
  if (ui) U = Object.assign({}, U, ui);
  if (brand) $('u-badge').textContent = String(brand).toUpperCase() + MID + '/' + String(command || 'keys').toUpperCase();
  $('u-title').textContent = U.title;
  $('u-sub').textContent = U.sub;
  $('search').placeholder = U.search;
  $('u-move').textContent = U.move; $('u-change').textContent = U.change;
  $('u-searchkey').textContent = U.search_key; $('u-close').textContent = U.close;
  $('u-changing').textContent = U.changing;
  $('u-twojobs').textContent = U.two_jobs; $('u-twojobstxt').textContent = U.two_jobs_txt;
  // the step lines carry a little fixed markup from the locale file (bold text, a key cap)
  $('u-step1').innerHTML = U.step1; $('u-step2').innerHTML = U.step2;
  $('u-step3').innerHTML = U.step3; $('u-step4').textContent = U.step4;
  $('u-free').textContent = U.free_keys; $('u-tip').textContent = U.tip;
  $('u-yourkeys').textContent = U.your_keys;
}
applyText();

// ---------------- keyboard ----------------
const KEYBOARD_ROWS = [
  [['ESC'], ['', 0.5], ['F1'], ['F2'], ['F3'], ['F4'], ['', 0.3], ['F5'], ['F6'], ['F7'], ['F8'], ['', 0.3],
   ['F9'], ['F10'], ['F11'], ['F12'], ['', 0.3], ['INS'], ['HOME'], ['PGUP']],
  [['`'], ['1'], ['2'], ['3'], ['4'], ['5'], ['6'], ['7'], ['8'], ['9'], ['0'], ['-'], ['='], ['BKSP', 2.1],
   ['', 0.3], ['DEL'], ['END'], ['PGDN']],
  [['TAB', 1.55], ['Q'], ['W'], ['E'], ['R'], ['T'], ['Y'], ['U'], ['I'], ['O'], ['P'], ['['], [']'], ['\\', 1.55]],
  [['CAPS', 1.85], ['A'], ['S'], ['D'], ['F'], ['G'], ['H'], ['J'], ['K'], ['L'], [';'], ["'"], ['ENTER', 2.3]],
  [['L-SHIFT', 2.4], ['Z'], ['X'], ['C'], ['V'], ['B'], ['N'], ['M'], [','], ['.'], ['/'], ['R-SHIFT', 2.9],
   ['', 0.3], ['', 1], ['UP'], ['', 1]],
  [['L-CTRL', 1.4], ['WIN', 1.2], ['L-ALT', 1.3], ['SPACE', 6.7], ['R-ALT', 1.3], ['R-CTRL', 1.4], ['', 0.3],
   ['LEFT'], ['DOWN'], ['RIGHT']]
];
const KEY_TEXT = { UP: '↑', DOWN: '↓', LEFT: '←', RIGHT: '→' };

function buildKeyboard(container) {
  if (!container || container.children.length > 0) return;
  KEYBOARD_ROWS.forEach(function (row) {
    const rowEl = document.createElement('div');
    rowEl.className = 'row';
    row.forEach(function (item) {
      const label = item[0];
      const w = typeof item[1] === 'number' ? item[1] : 1;
      const k = document.createElement('div');
      k.className = label === '' ? 'k gap' : 'k';
      k.dataset.key = label;
      k.style.flex = '0 0 ' + (48 * w + 6 * (w - 1)) + 'px';
      k.textContent = KEY_TEXT[label] || label;
      if (label !== '') {
        k.addEventListener('click', function () { $('search').value = label; renderList(); });
      }
      rowEl.appendChild(k);
    });
    container.appendChild(rowEl);
  });
}

function lightKeyboard(container, entries, groupColors) {
  container.querySelectorAll('.k').forEach(function (el) {
    el.classList.remove('lit', 'clash');
    el.style.removeProperty('--c');
    const b = el.querySelector('span.badge');
    if (b) b.remove();
  });

  const byKey = {};
  entries.forEach(function (e) {
    if (!e.key) return;
    const parts = String(e.key).split(' + ');
    const target = parts[parts.length - 1];
    (byKey[target] = byKey[target] || []).push(e);
  });

  Object.keys(byKey).forEach(function (target) {
    const list = byKey[target];
    const el = container.querySelector('.k[data-key="' + CSS.escape(target) + '"]');
    if (!el) return;
    if (list.some(function (e) { return e.status === 'clash'; })) {
      el.classList.add('clash');
      const badge = document.createElement('span');
      badge.className = 'badge';
      badge.textContent = String(list.length);
      el.appendChild(badge);
      return;
    }
    const mine = list.find(function (e) { return e.group !== 'game'; });
    if (mine) {
      el.classList.add('lit');
      el.style.setProperty('--c', groupColors[mine.group] || '#e9dfcf');
    }
  });
}

// ---------------- tabs ----------------
function tabList() {
  const tabs = [];
  let need = 0;
  S.entries.forEach(function (e) {
    if (e.group !== 'game' && (e.status === 'clash' || e.status === 'unset')) need++;
  });
  tabs.push({ id: '_need', label: U.needs_look, color: '#ff4a4a', count: need });
  S.groups.forEach(function (g) {
    let count = 0;
    S.entries.forEach(function (e) { if (e.group === g.id) count++; });
    if (count > 0) tabs.push({ id: g.id, label: g.label, color: g.color, count: count });
  });
  return tabs;
}

function renderTabs() {
  const host = $('tabs');
  host.textContent = '';
  tabList().forEach(function (t) {
    const el = document.createElement('div');
    el.className = 'tab' + (S.tab === t.id ? ' on' : '');
    el.style.setProperty('--c', t.color);
    el.appendChild(document.createElement('i'));
    el.appendChild(document.createTextNode(t.label));
    const c = document.createElement('span');
    c.textContent = String(t.count);
    el.appendChild(c);
    el.addEventListener('click', function () {
      S.tab = t.id;
      $('search').value = '';
      renderTabs();
      renderList();
    });
    host.appendChild(el);
  });
}

function pickDefaultTab() {
  const tabs = tabList();
  if (S.tab && tabs.some(function (t) { return t.id === S.tab; }) && S.tab !== '_need') return; // keep their tab
  S.tab = tabs[0].count > 0 ? '_need' : (tabs[1] ? tabs[1].id : '_need');
}

// ---------------- list ----------------
function el(tag, cls, text) {
  const n = document.createElement(tag);
  if (cls) n.className = cls;
  if (text != null) n.textContent = text;
  return n;
}

function groupLabel(id) {
  const g = S.groups.find(function (x) { return x.id === id; });
  return g ? g.label : id;
}

function renderList() {
  const host = $('list');
  host.textContent = '';
  const q = $('search').value.trim().toLowerCase();

  let rows;
  if (q) {
    rows = S.entries.filter(function (e) {
      return [e.label, e.script, e.key].some(function (v) { return v && String(v).toLowerCase().indexOf(q) !== -1; });
    });
    // an exact key match (e.g. clicking a key) beats partial matches
    const exact = rows.filter(function (e) { return e.key && String(e.key).toLowerCase().split(' + ').pop() === q; });
    if (exact.length) rows = exact;
  } else if (S.tab === '_need') {
    rows = S.entries.filter(function (e) { return e.group !== 'game' && (e.status === 'clash' || e.status === 'unset'); });
  } else {
    rows = S.entries.filter(function (e) { return e.group === S.tab; });
  }

  if (!rows.length) {
    host.appendChild(el('div', 'empty', q ? U.nothing_uses : U.all_good));
    return;
  }

  rows.forEach(function (e) {
    const r = el('div', 'r' + (e.status === 'clash' ? ' hot' : ''));

    const n = el('div', 'n');
    n.appendChild(el('b', null, e.label));
    n.appendChild(el('small', null, groupLabel(e.group) + (e.script ? MID + e.script : '')));
    r.appendChild(n);

    const kc = el('div');
    kc.appendChild(e.key ? el('span', 'cap dark', e.key) : el('span', 'cap none', U.not_set_cap));
    r.appendChild(kc);

    let stCls = 'ok', stText = DOT + (e.group === 'game' ? U.gta_key : U.good);
    if (e.status === 'clash' || (e.group === 'game' && e.clashWith && e.clashWith.length)) {
      stCls = 'bad'; stText = DOT + U.clashes_with + ' ' + e.clashWith.join(', ').toUpperCase();
    } else if (e.status === 'unset') {
      stCls = 'warn'; stText = DOT + U.no_key_yet;
    }
    r.appendChild(el('div', 'st ' + stCls, stText));

    if (e.group !== 'game') {
      const b = el('div', 'btn' + (e.status === 'ok' ? ' ghost' : ''), e.status === 'unset' ? U.btn_set : U.btn_change);
      b.dataset.id = e.id;
      r.appendChild(b);
    } else {
      r.appendChild(el('div'));
    }
    host.appendChild(r);
  });
}

$('list').addEventListener('click', function (ev) {
  const b = ev.target.closest('.btn');
  if (b) post('change', { id: b.dataset.id });
});
$('search').addEventListener('input', renderList);

function moveSel(dir) {
  const rows = Array.prototype.slice.call(document.querySelectorAll('#list .r'));
  if (!rows.length) return;
  const idx = rows.findIndex(function (r) { return r.classList.contains('sel'); });
  const next = Math.max(0, Math.min(rows.length - 1, idx + dir));
  rows.forEach(function (r) { r.classList.remove('sel'); });
  rows[next].classList.add('sel');
  rows[next].scrollIntoView({ block: 'nearest' });
}

// ---------------- open / render ----------------
function setCounts(c) {
  $('n-ok').textContent = c.ok + ' ' + U.set;
  $('n-bad').textContent = c.clash + ' ' + (c.clash === 1 ? U.clash : U.clashes);
  $('n-warn').textContent = c.unset + ' ' + U.not_set;
  $('n-bad').parentNode.classList.toggle('off', c.clash === 0);
  $('n-warn').parentNode.classList.toggle('off', c.unset === 0);
}

function fitScale() {
  const s = Math.min(1, window.innerWidth / 1300, window.innerHeight / 1000);
  document.querySelector('.board').style.setProperty('--s', s);
}
window.addEventListener('resize', fitScale);

function open(msg) {
  applyText(msg.ui, msg.brand, msg.command);
  S.entries = (msg.state && msg.state.entries) || [];
  S.groups = msg.groups || [];
  S.suggest = msg.suggest || [];
  const colors = {};
  S.groups.forEach(function (g) { colors[g.id] = g.color; });

  buildKeyboard($('kb'));
  lightKeyboard($('kb'), S.entries, colors);
  setCounts((msg.state && msg.state.counts) || { ok: 0, clash: 0, unset: 0 });
  pickDefaultTab();
  renderTabs();
  renderList();
  fitScale();
  $('app').classList.add('show');
}

function closeMenu() {
  $('app').classList.remove('show');
  $('search').blur();
}

// ---------------- helper / toast / first note ----------------
function showHelper(msg) {
  const e = msg.entry || {};
  $('h-title').textContent = e.label || '';
  const now = $('h-now');
  now.textContent = '';
  if (e.key) {
    now.appendChild(document.createTextNode(U.now_its + ' '));
    now.appendChild(el('span', 'cap dark', e.key));
    if (e.clashWith && e.clashWith.length) {
      now.appendChild(document.createTextNode(' ' + U.and_so_is + ' '));
      now.appendChild(el('b', null, e.clashWith.join(', ')));
      now.appendChild(document.createTextNode('.'));
    }
  } else {
    now.appendChild(document.createTextNode(U.now_none + ' '));
    now.appendChild(el('b', null, U.no_key));
    now.appendChild(document.createTextNode('.'));
  }
  $('h-warn').style.display = e.clashWith && e.clashWith.length ? '' : 'none';
  const find = $('h-find');
  if (find) find.textContent = (msg.settingsName || e.label || '');

  const free = $('h-free');
  free.textContent = '';
  (msg.suggest || []).slice(0, 3).forEach(function (k, i) {
    if (i) free.appendChild(document.createTextNode(MID));
    free.appendChild(el('b', null, k));
  });
  $('h-status').textContent = U.watching;
  $('helper').classList.add('show');
}

let toastTimer = null;
function showToast(msg) {
  $('t-key').textContent = msg.key || '-';
  $('t-title').textContent = msg.title || '';
  $('t-text').textContent = msg.text || '';
  $('toast').classList.toggle('bad', msg.ok === false);
  $('toast').classList.add('show');
  clearTimeout(toastTimer);
  toastTimer = setTimeout(function () { $('toast').classList.remove('show'); }, 4500);
}

let firstTimer = null;
function showFirst(msg) {
  if (msg.ui) applyText(msg.ui);
  $('f-text').textContent = msg.text || '';
  $('first').classList.add('show');
  clearTimeout(firstTimer);
  firstTimer = setTimeout(function () { $('first').classList.remove('show'); }, 15000);
}

window.addEventListener('message', function (ev) {
  const m = ev.data || {};
  switch (m.action) {
    case 'open': open(m); break;
    case 'close': closeMenu(); break;
    case 'helper': showHelper(m); break;
    case 'helperHide': $('helper').classList.remove('show'); break;
    case 'toast': showToast(m); break;
    case 'first': showFirst(m); break;
  }
});

document.addEventListener('keydown', function (ev) {
  if (!$('app').classList.contains('show')) return;
  const inSearch = document.activeElement === $('search');
  if (ev.key === 'Escape') {
    if (inSearch && $('search').value) { $('search').value = ''; renderList(); return; }
    post('close');
  } else if (ev.key === '/' && !inSearch) {
    ev.preventDefault();
    $('search').focus();
  } else if (ev.key === 'ArrowDown' || ev.key === 'ArrowUp') {
    ev.preventDefault();
    moveSel(ev.key === 'ArrowDown' ? 1 : -1);
  } else if (ev.key === 'Enter') {
    const b = document.querySelector('#list .r.sel .btn');
    if (b) b.click();
  }
});

// preview in a normal browser (not in game): show sample data
if (typeof GetParentResourceName !== 'function' && location.search.indexOf('preview') !== -1) {
  window.__preview = open;
}
