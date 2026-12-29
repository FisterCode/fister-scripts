// fister-access NUI: the settings menu, edge-glow sound alerts, deaf tags, talking indicator.
(() => {
  const RES = (typeof GetParentResourceName === 'function') ? GetParentResourceName() : 'fister-access';
  const post = (ev, data) => fetch(`https://${RES}/${ev}`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(data || {}) })
    .then(r => r.json()).catch(() => ({}));
  const $ = (id) => document.getElementById(id);
  const esc = (s) => String(s ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));

  let S = {};              // live settings (what is applied)
  let D = null;            // draft while the menu is open
  let tab = 'seeing';
  let who = '';
  let DEF = { size: 0, cb: 0, dys: false, hc: false, tag: false, tagKind: 'deaf', talk: false, alerts: false, flash: false, lights: false, shake: false, blur: false, sprint: false, walk: false, tap: false };
  let INFO = { server: '', command: 'access', walkKey: '=', saved: true };
  let tagHint = 'TYPE OR /ME';

  // ───────── colours ─────────
  const PAL = [
    { police: ['#ff2d3d', '#2d6bff'], ems: ['#ff2d3d', '#ffffff'], gun: ['#ff7a1a'], horn: ['#ffd84a'], alarm: ['#b25cff'] },
    { police: ['#2d6bff', '#ffffff'], ems: ['#ff3df0', '#ffffff'], gun: ['#ff9a1a'], horn: ['#3de0ff'], alarm: ['#8a5cff'] },
    { police: ['#ff2d3d', '#ffffff'], ems: ['#ff3df0', '#ffffff'], gun: ['#ff5a1a'], horn: ['#ffffff'], alarm: ['#3dff7a'] },
  ];
  const STYLE = { police: 'alt', ems: 'alt', gun: 'pulse', horn: 'slow', alarm: 'slow' };
  const KEYROWS = [['police', 'Police siren'], ['gun', 'Gunshots'], ['ems', 'Ambulance / fire'], ['horn', 'Horn'], ['alarm', 'Car alarm']];
  const rgba = (hex, a) => { const n = parseInt(hex.slice(1), 16); return `rgba(${n >> 16},${(n >> 8) & 255},${n & 255},${a})`; };

  function applyBody(s) {
    document.body.classList.toggle('dys', !!s.dys);
    document.body.classList.toggle('hc', !!s.hc);
    document.body.classList.toggle('flash', !!s.flash);
    document.documentElement.style.setProperty('--scale', [1, 1.18, 1.36][s.size || 0]);
  }

  // ───────── sound alerts ─────────
  const ANCHOR = {   // where the words go for each direction (chat is top left, so nothing up there)
    'front':        { css: 'left:50%;top:70px;transform:translateX(-50%)', cls: 'c' },
    'front-right':  { css: 'right:28px;top:28%', cls: 'r' },
    'right':        { css: 'right:28px;top:44%', cls: 'r' },
    'behind-right': { css: 'right:28px;top:60%', cls: 'r' },
    'behind':       { css: 'left:50%;bottom:130px;transform:translateX(-50%)', cls: 'c' },
    'behind-left':  { css: 'left:28px;top:60%', cls: '' },
    'left':         { css: 'left:28px;top:47%', cls: '' },
    'front-left':   { css: 'left:28px;top:38%', cls: '' },
  };
  let keyTimer = null;

  function renderAlerts(list) {
    const pal = PAL[S.cb || 0];
    const edges = $('edges'), labels = $('labels');
    if (!list.length) {
      edges.innerHTML = ''; labels.innerHTML = '';
      if (!keyTimer && !$('key').classList.contains('hidden')) keyTimer = setTimeout(() => { $('key').classList.add('hidden'); keyTimer = null; }, 3000);
      return;
    }
    // edges: one glow per (edge, type); several types on one edge sit on top of each other
    let eh = '';
    const used = {};
    for (const a of list) {
      const c = pal[a.k] || ['#ffffff'];
      for (const e of a.edges) {
        const id = e + a.k; if (used[id]) continue; used[id] = 1;
        const k = 0.6 + 0.6 * (a.near || 0.5);
        const alpha = 0.45 + 0.4 * (a.near || 0.5);
        eh += `<div class="glow on ${e} ${STYLE[a.k]}" style="--k:${k.toFixed(2)};--c1:${rgba(c[0], alpha)};--c2:${rgba(c[1] || c[0], alpha)}"><div class="a"></div><div class="b"></div></div>`;
      }
    }
    edges.innerHTML = eh;
    // words
    const count = {};
    let lh = '';
    for (const a of list) {
      const an = ANCHOR[a.dir] || ANCHOR.left;
      const n = count[a.dir] = (count[a.dir] || 0) + 1;
      const c = pal[a.k] || ['#fff'];
      const shift = (n - 1) * 54;
      const title = a.k === 'police'
        ? `<span style="color:${c[0]}">POLICE</span> <span style="color:${c[1]}">SIREN</span>`
        : `<span style="color:${c[0] === '#ffffff' ? '#fff' : c[0]}">${esc(a.label)}</span>`;
      lh += `<div class="lab ${an.cls}" style="${an.css};margin-top:${shift}px">${a.test ? '<span class="test">TEST</span>' : ''}<span class="t">${title}</span><span class="w">${esc(a.words)}</span></div>`;
    }
    labels.innerHTML = lh;
    // key
    clearTimeout(keyTimer); keyTimer = null;
    $('key').innerHTML = KEYROWS.map(([k, n]) => {
      const c = pal[k];
      const bg = c[1] ? `linear-gradient(90deg,${c[0]} 50%,${c[1]} 50%)` : c[0];
      return `<div class="row"><span class="swa" style="background:${bg}"></span>${n}</div>`;
    }).join('');
    $('key').classList.remove('hidden');
  }

  // ───────── deaf tags ─────────
  const ICON_EAR = '<svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="#1b0f20" stroke-width="2.8" stroke-linecap="round" aria-hidden="true"><path d="M6 9a6 6 0 1 1 12 0c0 4-4 5-4 8a3 3 0 0 1-6 0"/><path d="M3 3l18 18"/></svg>';
  const tagEls = {};
  function renderTags(list) {
    const seen = {};
    for (const t of list) {
      seen[t.id] = 1;
      let el = tagEls[t.id];
      const text = (t.k === 'hoh' ? 'HARD OF HEARING' : 'DEAF') + (tagHint ? ' · ' + tagHint : '');
      if (!el) {
        el = document.createElement('div'); el.className = 'tag';
        el.innerHTML = `<span class="ic">${ICON_EAR}</span><span class="tx"></span>`;
        $('tags').appendChild(el); tagEls[t.id] = el;
      }
      if (el.dataset.t !== text) { el.querySelector('.tx').textContent = text; el.dataset.t = text; }
      el.style.left = (t.x * 100) + 'vw'; el.style.top = (t.y * 100) + 'vh'; el.style.setProperty('--s', t.s);
    }
    for (const id in tagEls) if (!seen[id]) { tagEls[id].remove(); delete tagEls[id]; }
  }

  // ───────── talking ─────────
  const MIC = '<svg class="mic" width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="#fff" stroke-width="2.4" stroke-linecap="round" aria-hidden="true"><rect x="9" y="3" width="6" height="11" rx="3"/><path d="M5 11a7 7 0 0 0 14 0M12 18v3"/></svg>';
  const join = (a) => a.length <= 1 ? (a[0] || '') : a.slice(0, -1).join(', ') + ' and ' + a[a.length - 1];
  function renderTalk(t) {
    const el = $('talk');
    if (!t) { el.classList.add('hidden'); el.innerHTML = ''; return; }
    let h = '';
    if (t.radio && t.radio.length) {
      const names = t.radio.slice(0, 3).map(n => `<b>${esc(n)}</b>`);
      h += `<div class="line"><span class="ch">RADIO${t.ch ? ' ' + esc(t.ch) : ''}</span>${MIC}<span class="who">${join(names)} ${t.radio.length > 1 ? 'are' : 'is'} talking</span></div>`;
    }
    if (t.near && t.near.length) {
      h += `<div class="near">Nearby: ${esc(join(t.near.slice(0, 3)))} ${t.near.length > 1 ? 'are' : 'is'} talking</div>`;
    }
    el.innerHTML = h; el.classList.toggle('hidden', !h);
  }

  // ───────── menu ─────────
  const TABICON = {
    seeing: 'M2 12s3.5-7 10-7 10 7 10 7-3.5 7-10 7S2 12 2 12z M12 9a3 3 0 1 0 0 6 3 3 0 0 0 0-6z',
    hearing: 'M6 9a6 6 0 1 1 12 0c0 4-4 5-4 8a3 3 0 0 1-6 0 M9 9a3 3 0 0 1 6 0',
    comfort: 'M13 2 4 14h7l-1 8 9-12h-7z',
    controls: 'M6 7h12a4 4 0 0 1 4 4v2a4 4 0 0 1-4 4H6a4 4 0 0 1-4-4v-2a4 4 0 0 1 4-4z M7 11v3 M5.5 12.5h3 M16 12h.01 M18 13h.01',
  };
  const ROWS = {
    seeing: [
      ['dys', 'Dyslexia-friendly font', 'Easier-to-read letters in this menu and in apps that support it', 'M4 20h4l10-10-4-4L4 16z M13 7l4 4'],
      ['hc', 'High contrast', 'Darker text and stronger outlines on every panel', 'M12 3a9 9 0 1 0 0 18z M12 3a9 9 0 0 1 0 18'],
    ],
    hearing: [
      ['tag', 'Deaf / HoH tag above me', 'Players near you see it and know to type or use /me', 'M20 12a8 8 0 1 1-16 0 M4 4l16 16'],
      ['talk', 'Talking indicator', 'Shows who is talking on your radio channel and near you', 'M4 5h16v11H8l-4 4z M8 9h8 M8 12h5'],
      ['alerts', 'Sound alerts on screen', 'Sirens, horns, gunshots and alarms near you, with direction', 'M3 11v2 M7 8v8 M11 5v14 M15 8v8 M19 11v2'],
    ],
    comfort: [
      ['flash', 'Flash protection', 'For photosensitive epilepsy. Stops bright GTA screen flashes and calms the flashing of these alerts', 'M12 2v4 M12 18v4 M4.9 4.9l2.8 2.8 M16.3 16.3l2.8 2.8 M2 12h4 M18 12h4 M12 8a4 4 0 1 0 0 8 4 4 0 0 0 0-8z'],
      ['lights', 'Soften emergency lights', 'Dims the glare of police, EMS and fire lights near you', 'M5 17h14l-2-7H7z M9 10V7h6v3'],
      ['shake', 'No camera shake', 'Explosions, crashes and gunfire stop shaking your view', 'M3 7l3-3 M21 7l-3-3 M5 12h14 M8 17h8'],
      ['blur', 'No drunk or high blur', 'Keeps the screen clear. Stumbling and slow reactions still happen', 'M12 3c3 4 6 7 6 11a6 6 0 0 1-12 0c0-4 3-7 6-11z'],
    ],
    controls: [
      ['sprint', 'Tap to sprint', 'One tap of Shift to run, another to walk. No holding', 'M13 4a2 2 0 1 0 0 .1 M7 21l3-7 3 2v5 M10 14l1-5 4 3 3-1'],
      ['walk', 'Auto-walk key', 'Press {KEY} and your character keeps walking. S stops. Rebind in Settings > Key Bindings > FiveM', 'M5 12h12 M13 6l6 6-6 6'],
      ['tap', 'Tap instead of hold', 'In scripts that support it: tap to start an action you would normally hold, tap again to stop', 'M9 11V5a2 2 0 0 1 4 0v6 M13 10a2 2 0 0 1 4 0v3 M9 11a2 2 0 0 0-4 0v3a7 7 0 0 0 7 7h1a6 6 0 0 0 6-6v-2'],
    ],
  };
  const META = { seeing: ['Seeing', 'This menu and apps that support it'], hearing: ['Hearing', 'For deaf and hard of hearing players'], comfort: ['Comfort & seizure safety', 'Only changes your screen'], controls: ['Controls', 'Less holding, fewer keys'] };
  const CB = [['Off', '#2fa84f', '#e0a800', '#c8102e'], ['Red / green', '#1f6fb2', '#e07b00', '#3d2a6b'], ['Blue / yellow', '#0f8f7f', '#c2185b', '#212121']];
  const svg = (d, c, w = 22) => `<svg width="${w}" height="${w}" viewBox="0 0 24 24" fill="none" stroke="${c || 'currentColor'}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="${d}"/></svg>`;
  let msg = '';

  const dirty = () => D && JSON.stringify(D) !== JSON.stringify(S);

  function countOn(k) { return ROWS[k].filter(r => D[r[0]]).length + (k === 'seeing' ? ((D.size ? 1 : 0) + (D.cb ? 1 : 0)) : 0); }

  function renderMenu() {
    if (!D) return;
    applyBody(D);
    const [title, sub] = META[tab];
    const tabs = ['seeing', 'hearing', 'comfort', 'controls'].map(k =>
      `<button class="tab ${tab === k ? 'sel' : ''}" data-tab="${k}" aria-pressed="${tab === k}"><span class="m">${svg(TABICON[k], null, 24)}</span><span><b>${META[k][0].split(' &')[0]}</b><small>${countOn(k)} on</small></span></button>`).join('');

    let tray = `<div class="th"><h2 id="mtitle">${title}</h2><span>${sub}</span></div>`;
    if (tab === 'seeing') {
      tray += `<div class="card col"><div class="ctitle">Text size <span>· this menu, alerts and apps that support it</span></div><div class="seg">${['Normal', 'Large', 'Extra large'].map((l, i) =>
        `<button class="sz ${D.size === i ? 'sel' : ''}" data-size="${i}"><span style="font-size:${[15, 18, 21][i]}px">Aa</span><span style="font-size:12px;font-weight:600">${l}</span></button>`).join('')}</div></div>`;
      tray += `<div class="card col"><div class="ctitle">Colour-blind colours <span>· shapes and words are always used too</span></div><div class="cbs">${CB.map(([l, a, b, c], i) =>
        `<button class="${D.cb === i ? 'sel' : ''}" data-cb="${i}"><span class="dots"><span style="width:14px;height:14px;border-radius:50%;background:${a}"></span><span style="width:14px;height:14px;border-radius:3px;background:${b}"></span><span style="width:12px;height:12px;transform:rotate(45deg);background:${c};margin:1px 2px"></span></span>${l}</button>`).join('')}</div></div>`;
    }
    for (const [key, t, desc, icon] of ROWS[tab]) {
      tray += `<div class="card"><span class="ic">${svg(icon, '#e6b45c')}</span><span class="txt"><b>${t}</b><span>${esc(desc.replace('{KEY}', INFO.walkKey || '='))}</span></span><button class="sw" role="switch" aria-checked="${!!D[key]}" aria-label="${t}" data-key="${key}"></button></div>`;
      if (key === 'tag' && D.tag) {
        tray += `<div class="card col" style="margin-top:-6px"><div class="ctitle">Tag says</div><div class="seg small"><button class="${D.tagKind !== 'hoh' ? 'sel' : ''}" data-kind="deaf">DEAF</button><button class="${D.tagKind === 'hoh' ? 'sel' : ''}" data-kind="hoh">HARD OF HEARING</button></div></div>`;
      }
    }
    if (tab === 'comfort') {
      tray += `<div class="note">${svg('M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18z M12 8v5 M12 16v.5', '#e6b45c', 18)}<span><b>Good to know:</b> a flash another script draws on its own screen (some police flashbangs do this) can't be changed from here, so it may still look the same for everyone.</span></div>`;
    }

    let prev = `<div class="ph"><span>LIVE PREVIEW</span><i></i></div>`;
    const fs = [[17, 13], [20, 15], [24, 17]][D.size || 0];
    const ff = D.dys ? "Verdana,'Trebuchet MS',sans-serif" : 'Inter,sans-serif';
    if (tab === 'seeing') {
      const cb = CB[D.cb || 0];
      prev += `<div class="pc" style="background:${D.hc ? '#fff' : '#f3f1ec'};color:#15181a;${D.hc ? 'box-shadow:0 0 0 3px #000' : ''}"><div style="font-size:11px;font-weight:700;color:#8a6420;letter-spacing:.5px">PHONE APP</div><div style="font-family:${ff};font-weight:700;font-size:${fs[0]}px">Meeting · 20:00</div><div style="font-family:${ff};font-size:${fs[1]}px;color:${D.hc ? '#000' : '#3d4349'};line-height:1.45">Meet Sam at the pier car park. Tap GPS to set a route.</div></div>`;
      prev += `<div class="pc" style="background:#1b2633"><div style="font-size:11px;font-weight:700;color:#b9c3cc;letter-spacing:.5px">MAP KEY</div><div style="display:flex;gap:14px;align-items:center;font-size:13px;font-family:${ff}">
        <span style="display:flex;align-items:center;gap:6px"><span style="width:14px;height:14px;border-radius:50%;background:${cb[1]};border:2px solid #fff"></span>Safe</span>
        <span style="display:flex;align-items:center;gap:6px"><span style="width:13px;height:13px;border-radius:3px;background:${cb[2]};border:2px solid #fff"></span>Warning</span>
        <span style="display:flex;align-items:center;gap:6px"><span style="width:11px;height:11px;transform:rotate(45deg);background:${cb[3]};border:2px solid #fff"></span>Danger</span></div></div>`;
    } else if (tab === 'hearing') {
      prev += `<div style="font-size:12px;color:#b8ab8c;line-height:1.45">Try it in the city. Each test runs on your real screen for a few seconds.</div>`;
      prev += `<button class="pbtn" data-test="all">Run full sound test (all sides)</button>`;
      prev += `<button class="pbtn" data-test="police left">Police siren from the left</button>`;
      prev += `<button class="pbtn" data-test="gun right">Gunshots from the right</button>`;
      prev += `<button class="pbtn" data-test="tag">Show my tag (as others see it)</button>`;
      prev += `<button class="pbtn" data-test="talk">Show the talking indicator</button>`;
      prev += `<div style="font-size:11px;color:#a8937a;line-height:1.45">Or type <b style="color:#f3e6cc">/soundtest all</b> any time. Save first so the test uses your new settings.</div>`;
    } else if (tab === 'comfort') {
      prev += `<div style="font-size:12px;color:#b8ab8c">Emergency lights near you:</div><div style="display:grid;grid-template-columns:1fr 1fr;gap:8px">
        <div><div style="height:110px;border-radius:12px;background:#15181c;display:flex;align-items:center;justify-content:center;gap:6px"><span style="width:34px;height:18px;border-radius:5px;background:#ff2d3d;box-shadow:0 0 22px 8px rgba(255,45,61,.75)"></span><span style="width:34px;height:18px;border-radius:5px;background:#2a3550"></span></div><div style="font-size:12px;color:#f3e6cc;font-weight:700;margin-top:6px">Normal</div><div style="font-size:11px;color:#a8937a">Bright glare</div></div>
        <div><div style="height:110px;border-radius:12px;background:#15181c;display:flex;align-items:center;justify-content:center;gap:6px"><span style="width:34px;height:18px;border-radius:5px;background:#b8424c;box-shadow:0 0 8px 2px rgba(184,66,76,.35)"></span><span style="width:34px;height:18px;border-radius:5px;background:#2a3550"></span></div><div style="font-size:12px;color:#f3e6cc;font-weight:700;margin-top:6px">Softened</div><div style="font-size:11px;color:#a8937a">Glare dimmed</div></div></div>
        <div style="background:#1f1c17;border-radius:12px;padding:10px 12px;color:#f3e6cc;font-size:12px;line-height:1.45">The lights still flash (GTA syncs that for everyone), but the big glow around them is much smaller and dimmer on your screen.</div>`;
    } else {
      prev += `<div class="pc" style="background:#1f1c17;flex-direction:row;align-items:center;gap:12px"><span style="width:48px;height:48px;border-radius:12px;background:#e6b45c;color:#1f1c17;font-weight:800;font-size:13px;display:flex;align-items:center;justify-content:center;box-shadow:inset 0 -3px 0 #a87b2a">LMB</span><span><b style="font-size:15px">Holding a tool</b><br><span style="font-size:12px;color:#d9cdb3">Tap to start, tap again to stop.</span></span></div>
        <div class="pc" style="background:#1f1c17;flex-direction:row;align-items:center;gap:12px"><span style="width:48px;height:48px;border-radius:12px;background:#2b261f;color:#e6b45c;font-weight:800;font-size:13px;display:flex;align-items:center;justify-content:center;border:1.5px solid #e6b45c">SHIFT</span><span><b style="font-size:15px">Sprinting</b><br><span style="font-size:12px;color:#d9cdb3">Tap Shift once. Tap again to walk.</span></span></div>`;
    }

    $('menu').innerHTML = `<div class="dev">
      <div class="hd"><div class="medal-o"><div class="medal">${svg('M12 2.5a2 2 0 1 0 0 4 2 2 0 0 0 0-4z M5 8.5l7 1.5 7-1.5 M12 10v5 M12 15l-3.5 6 M12 15l3.5 6', '#2a1f0e', 22)}</div></div>
        <div style="flex:1"><div class="kick">${INFO.server ? esc(INFO.server) + ' · ' : ''}/${esc(String(INFO.command || 'access').toUpperCase())}</div><h1>Accessibility &amp; comfort</h1></div>
        <div class="saved ${dirty() || !INFO.saved ? 'dirty' : ''}"><i></i>${dirty() ? 'Not saved yet' : (INFO.saved ? 'Saved to ' + esc(who) : 'Not linked to a character yet')} · your screen only</div>
        <button class="x" data-act="close" aria-label="Close">×</button></div>
      <div class="body"><div class="tabs">${tabs}<div class="tip"><div>TIP</div>Open this any time with <b>/${esc(INFO.command || 'access')}</b>. Test hearing features with <b>/soundtest all</b>.</div></div>
        <div class="tray">${tray}</div><div class="prev">${prev}</div></div>
      <div class="ft"><span class="msg">${esc(msg)}</span><button class="b2" data-act="reset">Reset to normal</button><button class="b1" data-act="save">Save</button></div></div>`;
  }

  $('menu').addEventListener('click', async (e) => {
    const b = e.target.closest('button'); if (!b || !D) return;
    msg = '';
    // the menu is redrawn after every press: remember which button it was so keyboard focus stays on it
    const ATTRS = ['tab', 'key', 'size', 'cb', 'kind', 'act'];
    const at = ATTRS.find(a => b.dataset[a] !== undefined);
    const refocus = at ? `button[data-${at}="${b.dataset[at]}"]` : null;
    if (b.dataset.tab) tab = b.dataset.tab;
    else if (b.dataset.key) D[b.dataset.key] = !D[b.dataset.key];
    else if (b.dataset.size) D.size = +b.dataset.size;
    else if (b.dataset.cb) D.cb = +b.dataset.cb;
    else if (b.dataset.kind) D.tagKind = b.dataset.kind;
    else if (b.dataset.test) { post('test', { cmd: b.dataset.test }); return close(); }
    else if (b.dataset.act === 'close') return close();
    else if (b.dataset.act === 'reset') { for (const k in DEF) D[k] = DEF[k]; msg = 'Everything is back to normal. Press Save to keep it.'; }
    else if (b.dataset.act === 'save') {
      const r = await post('save', { settings: D });
      msg = r && r.ok ? 'Saved.' : 'Turned on for now, but not saved for next time yet. Try Save again in a moment.';
      // the new settings are used either way; only remembering them for next time can fail
      S = JSON.parse(JSON.stringify(D));
      if (r && r.ok) INFO.saved = true;
    }
    renderMenu();
    if (refocus && D) { const nb = $('menu').querySelector(refocus); if (nb) nb.focus(); }
  });


  function close() {
    D = null; msg = '';
    $('menu').classList.add('hidden'); $('menu').innerHTML = '';
    applyBody(S);
    post('close');
  }
  document.addEventListener('keydown', (e) => { if (e.key === 'Escape' && D) close(); });

  window.addEventListener('message', (e) => {
    const m = e.data || {};
    switch (m.type) {
      case 'settings': S = m.settings || {}; if (typeof m.tagHint === 'string') tagHint = m.tagHint; if (!D) applyBody(S); break;
      case 'open':
        S = m.settings || S; D = JSON.parse(JSON.stringify(S)); who = m.name || ''; tab = 'seeing'; msg = '';
        if (m.defaults) DEF = m.defaults;
        INFO = { server: m.server || '', command: m.command || 'access', walkKey: m.walkKey || '=', saved: m.saved !== false };
        $('menu').classList.remove('hidden'); renderMenu();
        // keyboard users start on the first tab
        setTimeout(() => { const t = $('menu').querySelector('.tab.sel'); if (t) t.focus(); }, 30);
        break;
      case 'close': if (D) { D = null; $('menu').classList.add('hidden'); applyBody(S); } break;
      case 'alerts': renderAlerts(Array.isArray(m.alerts) ? m.alerts : []); break;
      case 'tags': renderTags(Array.isArray(m.tags) ? m.tags : []); break;
      case 'talk': renderTalk(m.talk); break;
    }
  });

  window.__cmAccess = { renderAlerts, renderTags, renderTalk, renderMenu, setS: (s) => { S = s; } };
})();
