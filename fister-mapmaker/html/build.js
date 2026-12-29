/* fister-mapmaker: stitches the photos into map tiles ({z}_{x}_{y}.jpg, 256 px, zoom 0 to 5).
   Runs in the game's NUI page, or in any browser for testing. Works one tile at a time, so memory stays small. */
'use strict';
(function (root) {
  // ------------------------------------------------------------------ maths
  // least-squares homography from n >= 4 point pairs (h33 = 1)
  function homography(src, dst) {
    const A = [], b = [];
    for (let i = 0; i < src.length; i++) {
      const [x, y] = src[i], [u, v] = dst[i];
      A.push([x, y, 1, 0, 0, 0, -u * x, -u * y]); b.push(u);
      A.push([0, 0, 0, x, y, 1, -v * x, -v * y]); b.push(v);
    }
    // normal equations, then Gaussian elimination with pivoting
    const N = 8, M = [];
    for (let r = 0; r < N; r++) {
      M.push(new Array(N + 1).fill(0));
      for (let c = 0; c < N; c++) for (let k = 0; k < A.length; k++) M[r][c] += A[k][r] * A[k][c];
      for (let k = 0; k < A.length; k++) M[r][N] += A[k][r] * b[k];
    }
    for (let c = 0; c < N; c++) {
      let p = c;
      for (let r = c + 1; r < N; r++) if (Math.abs(M[r][c]) > Math.abs(M[p][c])) p = r;
      [M[c], M[p]] = [M[p], M[c]];
      const d = M[c][c]; if (Math.abs(d) < 1e-14) return null;
      for (let k = c; k <= N; k++) M[c][k] /= d;
      for (let r = 0; r < N; r++) if (r !== c) { const f = M[r][c]; if (f) for (let k = c; k <= N; k++) M[r][k] -= f * M[c][k]; }
    }
    const h = M.map(r => r[N]);
    return [[h[0], h[1], h[2]], [h[3], h[4], h[5]], [h[6], h[7], 1]];
  }
  const mul = (A, B) => A.map((r, i) => [0, 1, 2].map(j => r[0] * B[0][j] + r[1] * B[1][j] + r[2] * B[2][j]));
  function inv(m) {
    const [a, b, c] = m[0], [d, e, f] = m[1], [g, h, i] = m[2];
    const A = e * i - f * h, B = -(d * i - f * g), C = d * h - e * g;
    const det = a * A + b * B + c * C;
    return [[A / det, -(b * i - c * h) / det, (b * f - c * e) / det],
            [B / det, (a * i - c * g) / det, -(a * f - c * d) / det],
            [C / det, -(a * h - b * g) / det, (a * e - b * d) / det]];
  }
  const apply = (m, x, y) => { const w = m[2][0] * x + m[2][1] * y + m[2][2]; return [(m[0][0] * x + m[0][1] * y + m[0][2]) / w, (m[1][0] * x + m[1][1] * y + m[1][2]) / w]; };

  // ------------------------------------------------------------------ the build
  async function run(o) {
    const { meta, getPhoto, putTile, progress } = o;
    const MP = meta.settings.map;
    const Z = 5, S = 2 ** Z, N = 256 * S;
    const MARGIN = 64, R = 256 + 2 * MARGIN;
    const sea = o.sea || [59, 98, 137];
    const lut = o.grade ? [o.grade.r, o.grade.g, o.grade.b] : null;
    const gseaR = lut ? lut[0][sea[0]] : sea[0], gseaG = lut ? lut[1][sea[1]] : sea[1], gseaB = lut ? lut[2][sea[2]] : sea[2];
    const B = [[MP.scaleX * S, 0, MP.centerX * S], [0, -MP.scaleY * S, MP.centerY * S], [0, 0, 1]];

    // every photo: map-pixel matrix, its corners, and how much to shrink it before sampling
    const shots = [];
    for (const [key, s] of Object.entries(meta.shots)) {
      const pts = (s.calib || []).filter(c => c.on);
      if (pts.length < 4) continue;
      const Hs = homography(pts.map(c => [c.sx, c.sy]), pts.map(c => [c.x, c.y]));
      if (!Hs) continue;
      const A = [[s.cropX / s.w, 0, 0.5 - s.cropX / 2], [0, s.cropY / s.h, 0.5 - s.cropY / 2], [0, 0, 1]];
      const M = mul(B, mul(Hs, A));
      const cs = [[0, 0], [s.w, 0], [s.w, s.h], [0, s.h]].map(([x, y]) => apply(M, x, y));
      const xs = cs.map(c => c[0]), ys = cs.map(c => c[1]);
      const outw = Math.hypot(cs[1][0] - cs[0][0], cs[1][1] - cs[0][1]);
      const f = Math.min(1, 1.5 * outw / s.w);
      shots.push({ key, M, w: s.w, h: s.h, f, x0: Math.min(...xs), x1: Math.max(...xs), y0: Math.min(...ys), y1: Math.max(...ys) });
    }
    if (!shots.length) throw new Error('No photos to build from.');
    const cover = { x0: Math.min(...shots.map(s => s.x0)), x1: Math.max(...shots.map(s => s.x1)), y0: Math.min(...shots.map(s => s.y0)), y1: Math.max(...shots.map(s => s.y1)) };

    // shrunk photo pixels, most recently used kept
    const cache = new Map(); const CACHE = o.cacheSize || 160;
    async function pixels(s) {
      if (cache.has(s.key)) { const v = cache.get(s.key); cache.delete(s.key); cache.set(s.key, v); return v; }
      const img = await getPhoto(s.key);
      const w = Math.max(2, Math.round(s.w * s.f)), h = Math.max(2, Math.round(s.h * s.f));
      const c = new OffscreenCanvas(w, h), g = c.getContext('2d', { willReadFrequently: true });
      g.imageSmoothingEnabled = true; g.imageSmoothingQuality = 'high';
      g.drawImage(img, 0, 0, w, h);
      if (img.close) img.close();
      // map pixel -> shrunk photo pixel
      // map pixel -> shrunk photo pixel (shrunk pixel * (full / shrunk) = full-size pixel, which s.M maps to the map)
      const Mi = inv(mul(s.M, [[s.w / w, 0, 0], [0, s.h / h, 0], [0, 0, 1]]));
      const v = { w, h, data: g.getImageData(0, 0, w, h).data, Mi };
      cache.set(s.key, v);
      if (cache.size > CACHE) cache.delete(cache.keys().next().value);
      return v;
    }

    const seaTile = (() => {
      const d = new Uint8ClampedArray(256 * 256 * 4);
      for (let i = 0; i < d.length; i += 4) { d[i] = gseaR; d[i + 1] = gseaG; d[i + 2] = gseaB; d[i + 3] = 255; }
      return d;
    })();

    // one zoom-5 tile, worked out with a margin so the sea and coast blend across tile edges
    async function renderZ5(tx, ty) {
      const X0 = tx * 256 - MARGIN, Y0 = ty * 256 - MARGIN;
      if (X0 + R < cover.x0 || X0 > cover.x1 || Y0 + R < cover.y0 || Y0 > cover.y1) return { data: seaTile, sea: true };
      const near = shots.filter(s => s.x1 >= X0 && s.x0 <= X0 + R && s.y1 >= Y0 && s.y0 <= Y0 + R);
      if (!near.length) return { data: seaTile, sea: true };
      const acc = new Float32Array(R * R * 3), ws = new Float32Array(R * R);
      for (const s of near) {
        const p = await pixels(s);
        const { w, h, data, Mi } = p;
        const xa = Math.max(0, Math.floor(s.x0 - X0)), xb = Math.min(R, Math.ceil(s.x1 - X0));
        const ya = Math.max(0, Math.floor(s.y0 - Y0)), yb = Math.min(R, Math.ceil(s.y1 - Y0));
        for (let y = ya; y < yb; y++) {
          const my = Y0 + y + 0.5;
          for (let x = xa; x < xb; x++) {
            const mx = X0 + x + 0.5;
            const q = Mi[2][0] * mx + Mi[2][1] * my + Mi[2][2];
            const u = (Mi[0][0] * mx + Mi[0][1] * my + Mi[0][2]) / q - 0.5;
            const v = (Mi[1][0] * mx + Mi[1][1] * my + Mi[1][2]) / q - 0.5;
            if (u < 0 || v < 0 || u > w - 1 || v > h - 1) continue;
            const du = Math.abs(u / (w - 1) * 2 - 1), dv = Math.abs(v / (h - 1) * 2 - 1);
            const wt = (1 - du) * (1 - du) * (1 - dv) * (1 - dv);
            if (wt <= 0) continue;
            const u0 = u | 0, v0 = v | 0, fu = u - u0, fv = v - v0;
            const u1 = Math.min(u0 + 1, w - 1), v1 = Math.min(v0 + 1, h - 1);
            const i00 = (v0 * w + u0) * 4, i10 = (v0 * w + u1) * 4, i01 = (v1 * w + u0) * 4, i11 = (v1 * w + u1) * 4;
            const a = (1 - fu) * (1 - fv), b = fu * (1 - fv), c = (1 - fu) * fv, d = fu * fv;
            const o3 = (y * R + x) * 3;
            acc[o3] += wt * (data[i00] * a + data[i10] * b + data[i01] * c + data[i11] * d);
            acc[o3 + 1] += wt * (data[i00 + 1] * a + data[i10 + 1] * b + data[i01 + 1] * c + data[i11 + 1] * d);
            acc[o3 + 2] += wt * (data[i00 + 2] * a + data[i10 + 2] * b + data[i01 + 2] * c + data[i11 + 2] * d);
            ws[y * R + x] += wt;
          }
        }
      }
      // colour, with open sea where nothing was photographed
      const P = R * R, img = new Float32Array(P * 3), alpha = new Float32Array(P);
      for (let i = 0; i < P; i++) {
        const al = Math.min(1, ws[i] / 0.0008); alpha[i] = al;
        const k = ws[i] > 1e-9 ? 1 / ws[i] : 0;
        img[i * 3] = acc[i * 3] * k * al + sea[0] * (1 - al);
        img[i * 3 + 1] = acc[i * 3 + 1] * k * al + sea[1] * (1 - al);
        img[i * 3 + 2] = acc[i * 3 + 2] * k * al + sea[2] * (1 - al);
      }
      // texture: how busy each spot is (water is smooth)
      const blur = (src, ch, rad) => { // box blur twice, per channel layout ch
        let a = src, out;
        for (let pass = 0; pass < 2; pass++) {
          out = new Float32Array(a.length);
          for (let c = 0; c < ch; c++) {
            for (let y = 0; y < R; y++) { let s = 0; const row = y * R; for (let x = -rad; x <= rad; x++) s += a[(row + Math.min(R - 1, Math.max(0, x))) * ch + c];
              for (let x = 0; x < R; x++) { out[(row + x) * ch + c] = s / (2 * rad + 1); s += a[(row + Math.min(R - 1, x + rad + 1)) * ch + c] - a[(row + Math.max(0, x - rad)) * ch + c]; } }
          }
          const t = new Float32Array(a.length);
          for (let c = 0; c < ch; c++) {
            for (let x = 0; x < R; x++) { let s = 0; for (let y = -rad; y <= rad; y++) s += out[(Math.min(R - 1, Math.max(0, y)) * R + x) * ch + c];
              for (let y = 0; y < R; y++) { t[(y * R + x) * ch + c] = s / (2 * rad + 1); s += out[(Math.min(R - 1, y + rad + 1) * R + x) * ch + c] - out[(Math.max(0, y - rad) * R + x) * ch + c]; } }
          }
          a = t;
        }
        return a;
      };
      const bl = blur(img, 3, 2);
      const tex0 = new Float32Array(P);
      for (let i = 0; i < P; i++) tex0[i] = Math.abs(img[i * 3] - bl[i * 3]) + Math.abs(img[i * 3 + 1] - bl[i * 3 + 1]) + Math.abs(img[i * 3 + 2] - bl[i * 3 + 2]);
      const tex = blur(tex0, 1, 3);
      // distance from land (two-pass chamfer), in map pixels
      const INF = 1e9, dist = new Float32Array(P);
      for (let i = 0; i < P; i++) {
        const r = img[i * 3], g = img[i * 3 + 1], b = img[i * 3 + 2];
        const water = (b > r + 30 && b >= g && tex[i] < 14) || alpha[i] < 0.5;
        dist[i] = water ? INF : 0;
      }
      const D1 = 1, D2 = 1.4142;
      for (let y = 0; y < R; y++) for (let x = 0; x < R; x++) {
        const i = y * R + x; let d = dist[i]; if (!d) continue;
        if (x > 0) d = Math.min(d, dist[i - 1] + D1);
        if (y > 0) { d = Math.min(d, dist[i - R] + D1); if (x > 0) d = Math.min(d, dist[i - R - 1] + D2); if (x < R - 1) d = Math.min(d, dist[i - R + 1] + D2); }
        dist[i] = d;
      }
      for (let y = R - 1; y >= 0; y--) for (let x = R - 1; x >= 0; x--) {
        const i = y * R + x; let d = dist[i]; if (!d) continue;
        if (x < R - 1) d = Math.min(d, dist[i + 1] + D1);
        if (y < R - 1) { d = Math.min(d, dist[i + R] + D1); if (x < R - 1) d = Math.min(d, dist[i + R + 1] + D2); if (x > 0) d = Math.min(d, dist[i + R - 1] + D2); }
        dist[i] = d;
      }
      // keep the coast, fade water further than ~45 m from land to one sea colour; then the colour grade
      const out = new Uint8ClampedArray(256 * 256 * 4);
      for (let y = 0; y < 256; y++) for (let x = 0; x < 256; x++) {
        const i = (y + MARGIN) * R + (x + MARGIN), o = (y * 256 + x) * 4;
        const k = Math.max(0, Math.min(1, (dist[i] - 18) / 30));
        let r = img[i * 3] * (1 - k) + sea[0] * k, g = img[i * 3 + 1] * (1 - k) + sea[1] * k, b = img[i * 3 + 2] * (1 - k) + sea[2] * k;
        r = Math.max(0, Math.min(255, Math.round(r))); g = Math.max(0, Math.min(255, Math.round(g))); b = Math.max(0, Math.min(255, Math.round(b)));
        out[o] = lut ? lut[0][r] : r; out[o + 1] = lut ? lut[1][g] : g; out[o + 2] = lut ? lut[2][b] : b; out[o + 3] = 255;
      }
      return { data: out, sea: false };
    }

    const canvas = new OffscreenCanvas(256, 256), ctx = canvas.getContext('2d', { willReadFrequently: true });
    const big = new OffscreenCanvas(512, 512), bctx = big.getContext('2d', { willReadFrequently: true });
    async function encode(data) {
      ctx.putImageData(new ImageData(data, 256, 256), 0, 0);
      const blob = await canvas.convertToBlob({ type: 'image/jpeg', quality: o.quality || 0.86 });
      return blob;
    }
    const total = 1365; let done = 0;
    let seaBlob = null;
    async function emit(z, x, y, t) {
      let blob;
      if (t.sea) { seaBlob = seaBlob || await encode(seaTile); blob = seaBlob; } else blob = await encode(t.data);
      await putTile(z, x, y, blob);
      done++; if (progress) progress(done, total);
    }
    // depth first from zoom 0, so only a few tiles are held at once
    async function build(z, x, y) {
      let t;
      if (z === Z) t = await renderZ5(x, y);
      else {
        const kids = [];
        for (const [dx, dy] of [[0, 0], [1, 0], [0, 1], [1, 1]]) kids.push(await build(z + 1, x * 2 + dx, y * 2 + dy));
        if (kids.every(k => k.sea)) t = { data: seaTile, sea: true };
        else {
          kids.forEach((k, i) => bctx.putImageData(new ImageData(k.data, 256, 256), (i % 2) * 256, (i >> 1) * 256));
          ctx.imageSmoothingEnabled = true; ctx.imageSmoothingQuality = 'high';
          ctx.clearRect(0, 0, 256, 256); ctx.drawImage(big, 0, 0, 256, 256);
          t = { data: ctx.getImageData(0, 0, 256, 256).data, sea: false };
        }
      }
      await emit(z, x, y, t);
      return t;
    }
    await build(0, 0, 0);
    return { tiles: done };
  }

  root.MapBuild = { run, homography, inv, mul, apply };
})(typeof window !== 'undefined' ? window : globalThis);
