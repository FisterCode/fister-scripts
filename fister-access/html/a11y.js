/* fister-access shared helper for any NUI page or phone / tablet app.
   Add to any page:  <link rel="stylesheet" href="https://cfx-nui-fister-access/html/a11y.css">
                     <script src="https://cfx-nui-fister-access/html/a11y.js"></script>
   It asks fister-access for the player's settings and puts classes on <html>:
     a11y-size1 / a11y-size2, a11y-dys, a11y-hc, a11y-cb1 / a11y-cb2
   Pages can also read window.A11Y (the settings) or listen for the 'a11y' event on window. */
(() => {
  if (window.__a11yLoaded) return;
  window.__a11yLoaded = true;
  const root = document.documentElement;
  // the accessibility resource's name, from where this file was loaded (works if the resource is renamed)
  const src = (document.currentScript && document.currentScript.src) || '';
  const m = src.match(/cfx-nui-([^/]+)\//) || src.match(/^nui:\/\/([^/]+)\//);
  const RES = m ? m[1] : 'fister-access';

  // colour-blind correction filters (daltonize matrices) + high contrast, added once
  const NS = 'http://www.w3.org/2000/svg';
  function addFilters() {
    if (document.getElementById('a11y-filters') || !document.body) return;
    const s = document.createElementNS(NS, 'svg');
    s.setAttribute('id', 'a11y-filters'); s.setAttribute('aria-hidden', 'true');
    s.setAttribute('style', 'position:absolute;width:0;height:0;overflow:hidden');
    s.innerHTML =
      // red/green (deuteranopia/protanopia): move red/green differences into blue/brightness
      '<filter id="a11y-cb1" color-interpolation-filters="linearRGB"><feColorMatrix type="matrix" values="' +
      '0.80 0.20 0.00 0 0  0.26 0.74 0.00 0 0  -0.30 0.55 0.75 0 0  0 0 0 1 0"/></filter>' +
      // blue/yellow (tritanopia): move blue/yellow differences into red/green
      '<filter id="a11y-cb2" color-interpolation-filters="linearRGB"><feColorMatrix type="matrix" values="' +
      '1.00 0.15 -0.15 0 0  0.00 0.86 0.14 0 0  0.00 0.47 0.53 0 0  0 0 0 1 0"/></filter>';
    document.body.appendChild(s);
  }

  function apply(s) {
    s = s || {};
    window.A11Y = s;
    root.classList.remove('a11y-size1', 'a11y-size2', 'a11y-cb1', 'a11y-cb2');
    if (s.size === 1) root.classList.add('a11y-size1');
    if (s.size === 2) root.classList.add('a11y-size2');
    if (s.cb === 1) root.classList.add('a11y-cb1');
    if (s.cb === 2) root.classList.add('a11y-cb2');
    root.classList.toggle('a11y-dys', !!s.dys);
    root.classList.toggle('a11y-hc', !!s.hc);
    root.style.setProperty('--a11y-scale', [1, 1.15, 1.3][s.size || 0]);
    if (s.cb) addFilters();
    window.dispatchEvent(new CustomEvent('a11y', { detail: s }));
  }

  let last = '';
  function pull() {
    fetch('https://' + RES + '/get', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: '{}' })
      .then(r => r.json()).then(s => { const j = JSON.stringify(s || {}); if (j !== last) { last = j; apply(s); } })
      .catch(() => {});
  }
  // our own resources can also push it: SendNUIMessage({ type = 'a11y', settings = ... })
  window.addEventListener('message', (e) => { if (e.data && e.data.type === 'a11y') { last = JSON.stringify(e.data.settings || {}); apply(e.data.settings); } });

  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', pull); else pull();
  setInterval(pull, 5000);
  window.A11yApply = apply;   // for testing
})();
