// Drawing. Everything is painted in code: no image files.
(() => {
  const D = EH.D, K = 40, SQ = 0.6, ZK = 32, S3 = Math.sqrt(3), TAU = Math.PI * 2;
  const R = (EH.R = { cam: { x: 0, y: -30, z: 1 }, ghost: null, hover: null, sel: null, heat: false, motion: true });
  let cv, g, W = 0, H = 0, dpr = 1, S = null, clock = 0;
  const light = document.createElement('canvas'), lg = light.getContext('2d');

  // ---------- colour ----------
  const rgb = (h) => [1, 3, 5].map((i) => parseInt(h.slice(i, i + 2), 16));
  const css = (c, a = 1) => `rgba(${c.map((v) => Math.max(0, Math.min(255, v | 0))).join()},${a})`;
  const shade = (h, f) => css(rgb(h).map((v) => v * f));
  const mix = (a, b, t) => a.map((v, i) => v + (b[i] - v) * t);
  const noise = (a, b = 0) => { const n = Math.sin(a * 127.1 + b * 311.7) * 43758.5453; return n - Math.floor(n); };

  // ---------- tiny 3D painter: x right, y towards the viewer, z up ----------
  function painter(c, lit) {
    const P = (x, y, z = 0) => [x * K, y * K * SQ - z * ZK];
    const poly = (pts, fill, stroke) => {
      c.beginPath(); pts.forEach((p, i) => { const q = P(...p); i ? c.lineTo(q[0], q[1]) : c.moveTo(q[0], q[1]); }); c.closePath();
      c.fillStyle = lit ? '#000' : fill; c.fill();
      if (!lit) { c.strokeStyle = stroke || 'rgba(20,24,32,.28)'; c.lineWidth = 0.7; c.stroke(); }
    };
    const turn = (cx, cy, rot) => { const a = Math.cos(rot), b = Math.sin(rot); return (x, y, z) => [cx + x * a - y * b, cy + x * b + y * a, z]; };
    const face = (nx, ny) => 0.72 + 0.3 * (-nx * 0.75 + ny * 0.25);
    const walls = (cx, cy, w, d, h, rot, col, z0 = 0) => {
      const T = turn(cx, cy, rot), q = [[-w / 2, -d / 2], [w / 2, -d / 2], [w / 2, d / 2], [-w / 2, d / 2]];
      for (let i = 0; i < 4; i++) {
        const a = q[i], b = q[(i + 1) % 4], nx0 = (b[1] - a[1]), ny0 = -(b[0] - a[0]), l = Math.hypot(nx0, ny0);
        const n = turn(0, 0, rot)(nx0 / l, ny0 / l, 0);
        if (n[1] > 0.01) poly([T(...a, z0), T(...b, z0), T(...b, z0 + h), T(...a, z0 + h)], shade(col, face(n[0], n[1])));
      }
      return T;
    };
    const box = (cx, cy, w, d, h, rot, col, z0 = 0, top) => {
      const T = walls(cx, cy, w, d, h, rot, col, z0);
      poly([T(-w / 2, -d / 2, z0 + h), T(w / 2, -d / 2, z0 + h), T(w / 2, d / 2, z0 + h), T(-w / 2, d / 2, z0 + h)], top || shade(col, 1.18));
    };
    const gable = (cx, cy, w, d, h, rh, rot, col, roof, z0 = 0, snow = 0.7) => {
      const T = walls(cx, cy, w, d, h, rot, col, z0), t = z0 + h, e = 0.06;
      for (const s of [-1, 1]) if (Math.sin(rot) * s > 0.01) poly([T(s * w / 2, -d / 2, t), T(s * w / 2, d / 2, t), T(s * w / 2, 0, t + rh)], shade(col, face(s * Math.cos(rot), Math.sin(rot) * s)));
      for (const s of [-1, 1]) {
        const y = s * (d / 2 + e), zl = t - rh * e / (d / 2), f = s < 0 ? 0.8 : 1;
        const slab = (k, z) => [T(-w / 2 - e, k, z), T(w / 2 + e, k, z)];
        const lo = slab(y, zl), hi = slab(0, t + rh); poly([lo[0], lo[1], hi[1], hi[0]], shade(roof, f));
        if (snow) { const m = slab(y * snow, zl + (t + rh - zl) * (1 - snow)); poly([m[0], m[1], hi[1], hi[0]], s < 0 ? '#aebccb' : '#e3e9ee', 'rgba(120,140,160,.3)'); }
      }
      return T;
    };
    const cyl = (cx, cy, r, h, col, z0 = 0, r2 = r, top) => {
      const a = P(cx, cy, z0), b = P(cx, cy, z0 + h);
      if (!lit) { const G = c.createLinearGradient(a[0] - r * K, 0, a[0] + r * K, 0); G.addColorStop(0, shade(col, 1.12)); G.addColorStop(0.45, shade(col, 0.9)); G.addColorStop(1, shade(col, 0.5)); c.fillStyle = G; } else c.fillStyle = '#000';
      c.beginPath(); c.ellipse(a[0], a[1], r * K, r * K * SQ, 0, 0, Math.PI); c.lineTo(b[0] - r2 * K, b[1]); c.ellipse(b[0], b[1], r2 * K, r2 * K * SQ, 0, Math.PI, TAU); c.closePath(); c.fill();
      c.beginPath(); c.ellipse(b[0], b[1], r2 * K, r2 * K * SQ, 0, 0, TAU); c.fillStyle = lit ? '#000' : top || shade(col, 1.15); c.fill();
    };
    const cone = (cx, cy, r, z0, h, col) => {
      const a = P(cx, cy, z0), b = P(cx, cy, z0 + h);
      if (!lit) { const G = c.createLinearGradient(a[0] - r * K, 0, a[0] + r * K, 0); G.addColorStop(0, shade(col, 1.15)); G.addColorStop(1, shade(col, 0.55)); c.fillStyle = G; } else c.fillStyle = '#000';
      c.beginPath(); c.ellipse(a[0], a[1], r * K, r * K * SQ, 0, 0, Math.PI); c.lineTo(b[0], b[1]); c.closePath(); c.fill();
    };
    const win = (T, x, y, z, w = 0.1, h = 0.12, col = '#ffb45e') => { // flat pane facing the viewer side
      const q = [T(x - w / 2, y, z), T(x + w / 2, y, z), T(x + w / 2, y, z + h), T(x - w / 2, y, z + h)].map((p) => P(...p));
      c.beginPath(); q.forEach((p, i) => (i ? c.lineTo(...p) : c.moveTo(...p))); c.closePath(); c.fillStyle = lit ? col : '#4a3a30'; c.fill();
      if (lit) { c.save(); c.globalCompositeOperation = 'lighter'; const m = P(...T(x, y, z + h / 2)), G = c.createRadialGradient(m[0], m[1], 0, m[0], m[1], 11); G.addColorStop(0, col + '66'); G.addColorStop(1, col + '00'); c.fillStyle = G; c.fillRect(m[0] - 11, m[1] - 11, 22, 22); c.restore(); }
    };
    const line = (a, b, col, w = 1.5) => { const p = P(...a), q = P(...b); c.strokeStyle = lit ? '#000' : col; c.lineWidth = w; c.beginPath(); c.moveTo(...p); c.lineTo(...q); c.stroke(); };
    const ring = (x, y, z, r, col, w = 1.6) => { const p = P(x, y, z); c.strokeStyle = lit ? '#000' : col; c.lineWidth = w; c.beginPath(); c.arc(p[0], p[1], r * K, 0, TAU); c.stroke(); for (let i = 0; i < 3; i++) { const a = i * 1.05; c.beginPath(); c.moveTo(p[0] - Math.cos(a) * r * K, p[1] - Math.sin(a) * r * K); c.lineTo(p[0] + Math.cos(a) * r * K, p[1] + Math.sin(a) * r * K); c.lineWidth = 0.7; c.stroke(); } };
    const rock = (x, y, r, h, col, seed) => {
      const n = 6, b = [], t = []; for (let i = 0; i < n; i++) { const a = i / n * TAU + seed, k = 0.75 + noise(seed, i) * 0.4; b.push([x + Math.cos(a) * r * k, y + Math.sin(a) * r * k, 0]); t.push([x + Math.cos(a) * r * k * 0.55 - 0.02, y + Math.sin(a) * r * k * 0.5, h * (0.8 + noise(i, seed) * 0.4)]); }
      for (let i = 0; i < n; i++) { const j = (i + 1) % n, my = (b[i][1] + b[j][1]) / 2 - y, mx = (b[i][0] + b[j][0]) / 2 - x; if (my > -r * 0.3) poly([b[i], b[j], t[j], t[i]], shade(col, 0.75 - mx / r * 0.3)); }
      poly(t, shade(col, 1.3));
    };
    return { c, lit, P, poly, turn, box, walls, gable, cyl, cone, win, line, ring, rock };
  }

  const WOOD = '#7d5a3e', PLANK = '#93704e', BRICK = '#8c4c3a', SLATE = '#6f7985', DARK = '#3b444f', IRON = '#59616b', CLOTH = '#c6ad82', SNOW = '#e3e9ee', TEAL = '#7fe0d0', BRASS = '#b98a45';
  const DRAW = {
    tent(m, r) { const T = m.gable(0, 0, 0.95, 0.72, 0.1, 0.56, r, CLOTH, CLOTH, 0, 0.35); m.line([0.5, 0, 0], [0.5, 0, 0.75], '#5b4632'); m.win(T, -0.2, 0.37, 0.02, 0.12, 0.13); m.win(T, 0.2, 0.37, 0.02, 0.12, 0.13); m.box(-0.62, 0.35, 0.18, 0.14, 0.12, 0.3, WOOD); },
    bunk(m, r) { const T = m.gable(0, 0, 1.15, 0.7, 0.42, 0.3, r, WOOD, '#574030'); for (const x of [-0.38, -0.13, 0.13, 0.38]) m.win(T, x, 0.352, 0.16); m.box(-0.35, -0.12, 0.12, 0.12, 0.32, r, BRICK, 0.6); },
    house(m, r) { const T = m.gable(0, 0, 1.15, 0.78, 0.72, 0.42, r, SLATE, DARK, 0, 0.55); for (const z of [0.14, 0.46]) for (const x of [-0.38, -0.13, 0.13, 0.38]) m.win(T, x, 0.392, z, 0.1, 0.14); m.box(-0.42, -0.1, 0.14, 0.14, 0.4, r, BRICK, 0.95); m.box(0.42, -0.1, 0.14, 0.14, 0.4, r, BRICK, 0.95); },
    gather(m, r) { const T = m.gable(-0.12, -0.08, 0.7, 0.6, 0.34, 0.26, r, PLANK, '#574030'); m.win(T, 0, 0.302, 0.12, 0.16, 0.16); m.box(0.5, 0.25, 0.3, 0.2, 0.14, -0.3, IRON); m.rock(0.5, 0.2, 0.13, 0.24, '#33373e', 2); m.box(-0.5, 0.4, 0.34, 0.1, 0.1, 0.2, WOOD); },
    drill(m, r) { m.box(0, 0, 1, 0.75, 0.2, r, IRON); m.box(-0.36, 0.05, 0.36, 0.42, 0.42, r, WOOD, 0.2, SNOW); m.win(m.turn(-0.36, 0.05, r), 0, 0.212, 0.36); const t = [0.22, -0.02, 1.75]; for (const [x, y] of [[-0.08, -0.25], [0.52, -0.25], [0.52, 0.25], [-0.08, 0.25]]) m.line([x, y, 0.2], t, '#6b5240', 2.6); for (const z of [0.6, 1]) { const k = 1 - (z - 0.2) / 1.55; m.line([0.22 - 0.3 * k, 0.25 * k, z], [0.22 + 0.3 * k, 0.25 * k, z], '#6b5240', 1.6); } m.line([0.22, 0, 0.1], t, '#aab2ba', 2.4); m.ring(0.22, -0.02, 1.72, 0.14, '#2c3138'); },
    mine(m, r) { m.box(-0.3, -0.1, 0.62, 0.7, 0.62, r, BRICK, 0, SNOW); const T = m.turn(-0.3, -0.1, r); m.win(T, -0.15, 0.352, 0.24, 0.12, 0.2); m.win(T, 0.15, 0.352, 0.24, 0.12, 0.2); m.cyl(-0.5, -0.25, 0.1, 1.1, BRICK, 0.6, 0.08, '#2a2020'); m.box(0.38, 0.05, 0.5, 0.5, 0.18, r, '#2a2e35'); for (const y of [-0.2, 0.28]) { m.line([0.2, y, 0.18], [0.34, 0.04, 2.1], '#4c545e', 2.8); m.line([0.72, y, 0.18], [0.42, 0.04, 2.1], '#4c545e', 2.8); } m.ring(0.38, 0.04, 2.05, 0.24, '#1f242a', 2.4); m.line([0.38, 0.04, 1.9], [0.38, 0.05, 0.2], '#20252b', 1); m.rock(0.05, 0.6, 0.2, 0.2, '#2d3138', 5); },
    saw(m, r) { for (const [x, y] of [[-0.45, -0.3], [0.45, -0.3]]) m.line([x, y, 0], [x, y, 0.62], '#5b4632', 3); m.box(0, 0.05, 0.7, 0.3, 0.18, r, IRON); m.ring(0, 0.06, 0.32, 0.17, '#cfd6dc', 1.6); m.win(m.turn(0, 0, 0), 0.28, 0.21, 0.2, 0.08, 0.08); for (const [x, y] of [[-0.45, 0.32], [0.45, 0.32]]) m.line([x, y, 0], [x, y, 0.62], '#5b4632', 3); m.gable(0, 0, 1.05, 0.75, 0.02, 0.28, r, WOOD, '#574030', 0.6); for (let i = 0; i < 3; i++) m.box(0.1 + i * 0.04, 0.56 + i * 0.04, 0.8, 0.1, 0.1, 0.08, PLANK, i * 0.09); },
    steelw(m, r) { m.cyl(-0.32, -0.28, 0.13, 1.55, BRICK, 0, 0.09, '#201818'); m.cyl(0.3, -0.28, 0.13, 1.75, BRICK, 0, 0.09, '#201818'); const T = m.gable(0, 0.05, 1.15, 0.65, 0.5, 0.24, r, BRICK, DARK, 0, 0.4); m.win(T, 0, 0.327, 0.02, 0.26, 0.32, '#ff7a3c'); m.win(T, -0.4, 0.327, 0.2); m.win(T, 0.4, 0.327, 0.2); m.box(0.5, 0.52, 0.36, 0.14, 0.1, 0.1, '#8b949d'); },
    depot(m, r) { const T = m.gable(0, -0.05, 1.2, 0.8, 0.4, 0.22, r, '#6c5440', '#4d5661'); m.win(T, 0.35, 0.402, 0.2, 0.08); m.poly([T(-0.2, 0.402, 0), T(0.14, 0.402, 0), T(0.14, 0.402, 0.32), T(-0.2, 0.402, 0.32)], '#3a2c22'); m.box(-0.42, 0.52, 0.2, 0.18, 0.18, 0.2, PLANK); m.box(-0.18, 0.56, 0.16, 0.16, 0.14, -0.1, PLANK); m.box(-0.4, 0.5, 0.14, 0.14, 0.13, 0.5, PLANK, 0.18); },
    cook(m) { m.cyl(0, 0, 0.5, 0.36, '#9a8263'); m.win(m.turn(0, 0, 0), -0.18, 0.47, 0.12, 0.11, 0.13); m.win(m.turn(0, 0, 0), 0.18, 0.47, 0.12, 0.11, 0.13); m.cone(0, 0, 0.62, 0.34, 0.46, SNOW); m.cyl(0.1, -0.05, 0.11, 0.5, BRICK, 0.62, 0.09, '#201818'); m.box(-0.62, 0.35, 0.2, 0.2, 0.16, 0.3, WOOD); m.cyl(0.62, 0.35, 0.1, 0.18, '#7a5638'); },
    lodge(m, r) { const T = m.gable(0.1, -0.05, 0.75, 0.72, 0.04, 0.82, r, '#6b4d35', '#584030', 0, 0.75); m.win(T, 0, 0.38, 0.02, 0.14, 0.14); for (const x of [-0.7, -0.38]) m.line([x, 0.35, 0], [x, 0.35, 0.5], '#5b4632', 2); m.line([-0.72, 0.35, 0.48], [-0.36, 0.35, 0.48], '#5b4632', 2); m.poly([[-0.66, 0.36, 0.46], [-0.42, 0.36, 0.46], [-0.46, 0.36, 0.12], [-0.6, 0.36, 0.14]], '#a98763'); },
    hothouse(m, r) { m.box(0, 0, 1.15, 0.75, 0.12, r, SLATE); const T = m.walls(0, 0, 1.1, 0.7, 0.34, r, '#7fa89a', 0.12); for (let i = -4; i <= 4; i++) m.win(T, i * 0.12, 0.352, 0.15, 0.09, 0.27, '#a8e07a'); const G = m.gable(0, 0, 1.1, 0.7, 0.02, 0.34, r, '#7fa89a', '#8fc0ae', 0.46, 0); for (let i = -4; i <= 4; i++) m.line(G(i * 0.13, 0.4, 0.46), G(i * 0.13, 0, 0.82), '#e6f2ee', 0.8); },
    medic(m, r) { const T = m.gable(0, 0, 1, 0.7, 0.36, 0.3, r, '#cfd3cf', '#5c7f80', 0, 0.45); m.win(T, -0.3, 0.352, 0.14); m.win(T, 0.3, 0.352, 0.14); m.poly([T(-0.09, 0.352, 0), T(0.09, 0.352, 0), T(0.09, 0.352, 0.26), T(-0.09, 0.352, 0.26)], '#5c7f80'); m.line([0.62, 0.3, 0], [0.62, 0.3, 0.62], '#4c545e', 2); m.win(m.turn(0, 0, 0), 0.62, 0.3, 0.6, 0.12, 0.14, TEAL); },
    infirm(m, r) { m.gable(0.05, -0.25, 1.2, 0.5, 0.62, 0.26, r, '#c3c8c6', '#4f7273', 0, 0.5); const T = m.gable(-0.05, 0.2, 0.75, 0.55, 0.5, 0.28, r, '#d4d8d4', '#4f7273', 0, 0.5); for (const x of [-0.24, 0, 0.24]) m.win(T, x, 0.277, 0.2, 0.11, 0.17); for (const x of [-0.55, 0.55]) { m.line([x, 0.5, 0], [x, 0.5, 0.6], '#4c545e', 2); m.win(m.turn(0, 0, 0), x, 0.5, 0.58, 0.12, 0.14, TEAL); } },
    shop(m, r) { const T = m.walls(0, 0, 1, 0.75, 0.42, r, '#77614c'); m.poly([T(-0.55, 0.42, 0.4), T(0.55, 0.42, 0.4), T(0.55, -0.42, 0.86), T(-0.55, -0.42, 0.86)], SNOW); for (const x of [-0.3, 0, 0.3]) { m.poly([T(x - 0.11, 0.25, 0.5), T(x + 0.11, 0.25, 0.5), T(x + 0.11, -0.18, 0.74), T(x - 0.11, -0.18, 0.74)], '#47606e'); m.win((a, b, z) => T(x + a, 0.22 - z * 0.9, 0.52 + z * 0.5), 0, 0, 0, 0.18, 0.42, '#ffd48a'); } m.win(T, -0.3, 0.377, 0.14); m.win(T, 0.3, 0.377, 0.14); m.line([0.5, -0.3, 0.7], [0.5, -0.3, 1.25], '#4c545e', 1.6); m.ring(0.5, -0.3, 1.25, 0.09, BRASS, 1.6); },
    post(m) { m.cyl(0, 0, 0.34, 0.14, SLATE); m.cyl(0, 0, 0.17, 0.75, '#7a5144', 0.14, 0.15); m.cyl(0, 0, 0.24, 0.1, BRASS, 0.86); m.cyl(0, 0, 0.1, 0.16, IRON, 0.96); for (const a of [0.5, 2.6]) m.line([Math.cos(a) * 0.15, Math.sin(a) * 0.15, 0.3], [Math.cos(a) * 0.6, Math.sin(a) * 0.5, 0.06], BRASS, 3); m.win(m.turn(0, 0, 0), 0, 0.17, 0.34, 0.1, 0.16, '#ff8a45'); },
    scouts(m, r) { const T = m.gable(-0.2, 0, 0.72, 0.62, 0.4, 0.26, r, WOOD, '#3f5a66'); m.win(T, -0.15, 0.312, 0.16); m.win(T, 0.15, 0.312, 0.16); m.box(0.45, -0.1, 0.28, 0.28, 1.15, r, PLANK, 0, SNOW); m.win(m.turn(0.45, -0.1, r), 0, 0.142, 0.88, 0.14, 0.12); m.line([0.45, -0.1, 1.15], [0.45, -0.1, 1.75], '#3b2d22', 1.6); m.poly([[0.45, -0.1, 1.72], [0.8, -0.1, 1.62], [0.45, -0.1, 1.5]], '#d9713f'); m.box(0.3, 0.5, 0.5, 0.14, 0.07, 0.15, BRASS); },
    yard(m, r) { const T = m.gable(-0.35, -0.2, 0.5, 0.45, 0.32, 0.22, r, PLANK, '#574030'); m.win(T, 0, 0.227, 0.12); for (let i = 0; i < 5; i++) m.line([-0.1 + i * 0.18, -0.4 + i * 0.06, 0], [-0.1 + i * 0.18, -0.4 + i * 0.06, 0.26], '#5b4632', 2); m.box(0.3, 0.05, 0.6, 0.26, 0.08, 0.12, WOOD); m.box(0.18, 0.02, 0.24, 0.2, 0.2, 0.12, CLOTH, 0.08); m.box(0.45, 0.06, 0.2, 0.2, 0.14, 0.12, PLANK, 0.08); m.box(-0.1, 0.42, 0.6, 0.24, 0.08, -0.1, WOOD); m.cyl(-0.2, 0.42, 0.09, 0.18, '#5d6f7a', 0.08); m.cyl(0.05, 0.4, 0.09, 0.18, '#5d6f7a', 0.08); },
    foundry(m, r) { m.cyl(0.42, -0.35, 0.14, 1.7, BRICK, 0, 0.1, '#201818'); const T = m.walls(0, 0, 1.25, 0.85, 0.5, r, '#7a4a3c'); for (const x of [-0.42, 0, 0.42]) { const a = x - 0.21, b = x + 0.21; m.poly([T(a, 0.425, 0.5), T(b, 0.425, 0.5), T(a, 0.425, 0.8)], '#64392e'); m.poly([T(a, 0.425, 0.8), T(b, 0.425, 0.5), T(b, -0.425, 0.5), T(a, -0.425, 0.8)], SNOW); } m.win(T, -0.02, 0.427, 0.02, 0.36, 0.36, '#ff8a45'); m.win(T, -0.45, 0.427, 0.2); m.win(T, 0.45, 0.427, 0.2); },
    school(m, r) { const T = m.gable(0, 0, 1.05, 0.68, 0.4, 0.34, r, '#a3624a', '#574030'); for (const x of [-0.34, -0.12, 0.12, 0.34]) m.win(T, x, 0.342, 0.13, 0.12, 0.18); m.box(0, 0, 0.18, 0.18, 0.28, r, PLANK, 0.66); m.cone(0, 0, 0.17, 0.94, 0.26, DARK); },
    cairn(m) { for (const [x, y, s] of [[-0.45, -0.3, 1], [0.1, -0.4, 2], [0.5, -0.1, 3], [-0.15, 0.05, 4], [-0.5, 0.25, 5], [0.3, 0.35, 6]]) { m.rock(x, y, 0.16, 0.16, SLATE, s); m.rock(x, y - 0.02, 0.1, 0.32, '#8a949f', s + 9); } m.win(m.turn(0, 0, 0), -0.15, 0.28, 0.02, 0.06, 0.08); },
    song(m, r) { const T = m.gable(0, 0, 1.1, 0.78, 0.44, 0.44, r, '#8a5a34', '#a04c34', 0, 0.5); for (const x of [-0.4, -0.2, 0, 0.2, 0.4]) m.win(T, x, 0.392, 0.13, 0.13, 0.22, '#ffa040'); for (let i = 0; i < 6; i++) m.win(m.turn(0, 0, 0), -0.6 + i * 0.24, 0.55, 0.52 + Math.abs(i - 2.5) * 0.04, 0.05, 0.06, ['#ff9a4a', '#ffd070', '#7fe0d0'][i % 3]); },
    hall(m) { m.cyl(0, 0, 0.66, 0.14, SLATE); m.cyl(0, 0, 0.56, 0.5, '#9b8a72', 0.14); for (const x of [-0.36, -0.12, 0.12, 0.36]) m.win(m.turn(0, 0, 0), x, Math.sqrt(0.31 - x * x), 0.24, 0.11, 0.24); m.cone(0, 0, 0.66, 0.62, 0.42, SNOW); m.cyl(0, 0, 0.14, 0.24, BRASS, 0.9); m.win(m.turn(0, 0, 0), 0, 0.14, 0.94, 0.16, 0.18, '#ffcf70'); m.cone(0, 0, 0.19, 1.14, 0.22, DARK); },
    watch(m, r) { const T = m.gable(-0.25, 0.1, 0.62, 0.5, 0.36, 0.22, r, '#4e5863', DARK); m.win(T, 0, 0.252, 0.14); m.box(0.32, -0.08, 0.3, 0.3, 1.35, r, '#5b6570'); m.box(0.32, -0.08, 0.42, 0.42, 0.24, r, '#3b444f', 1.35, SNOW); m.win(m.turn(0.32, -0.08, r), 0, 0.212, 1.38, 0.3, 0.16, '#ffe2a0'); },
    // piles
    coal(m, r, f) { for (let i = 0; i < 9 * f + 1; i++) m.rock((noise(i, 1) - 0.5) * 1.1 * f, (noise(i, 2) - 0.5) * 0.9 * f + i * 0.02, 0.2, 0.18 + noise(i, 3) * 0.24 * f, '#2b2f37', i); },
    wood(m, r, f) { for (let i = 0; i < 8 * f + 1; i++) m.box((noise(i, 4) - 0.5) * 0.6, (i / 8 - 0.5) * 0.9, 0.85, 0.11, 0.1, (noise(i, 5) - 0.5) * 1.3, i % 3 ? PLANK : WOOD, noise(i, 6) * 0.24 * f, i % 2 ? SNOW : undefined); },
    steel(m, r, f) { for (let i = 0; i < 7 * f + 1; i++) m.box((noise(i, 7) - 0.5) * 0.7, (i / 7 - 0.5) * 0.8, 0.5 + noise(i, 9) * 0.3, 0.12 + noise(i, 3) * 0.2, 0.06 + noise(i, 2) * 0.12, noise(i, 8) * 3, i % 3 ? '#7b8791' : '#98603f', noise(i, 5) * 0.14 * f); m.ring(0.2, 0.1, 0.24, 0.2 * f, '#4a525b', 2); },
    seam(m) { for (let i = 0; i < 7; i++) m.rock(-0.6 + i * 0.2, -0.25 + noise(i, 3) * 0.5, 0.26, 0.45 + noise(i, 1) * 0.55, i % 3 ? '#1f2329' : '#4a525d', i + 3); },
    grove(m) { for (let i = 0; i < 7; i++) { const x = -0.55 + i * 0.18, y = -0.3 + noise(i, 4) * 0.6; m.cyl(x, y, 0.09, 0.35 + noise(i, 2) * 0.6, '#5a4a41', 0, 0.07, '#b99a74'); } m.poly([[-0.7, 0.35, 0], [0.65, 0.4, 0], [0.4, 0.55, 0.12], [-0.45, 0.5, 0.14]], '#a9c6d4'); },
    lode(m) { for (let i = 0; i < 7; i++) m.rock(-0.55 + i * 0.18, -0.25 + noise(i, 7) * 0.5, 0.24, 0.3 + noise(i, 5) * 0.45, i % 3 ? '#7d4632' : '#5f666f', i + 11); },
    site(m) { for (const [x, y] of [[-0.45, -0.3], [0.45, -0.3], [0.45, 0.3], [-0.45, 0.3]]) m.line([x, y, 0], [x, y, 0.6], '#8a6a48', 2.4); m.line([-0.45, 0.3, 0.55], [0.45, 0.3, 0.55], '#8a6a48', 2); m.line([-0.45, -0.3, 0.55], [0.45, -0.3, 0.55], '#8a6a48', 2); m.line([-0.45, 0.3, 0], [0.45, 0.3, 0.55], '#8a6a48', 1.4); m.box(0, 0.05, 0.5, 0.2, 0.1, 0.2, PLANK); },
    kiln(m) {
      m.cyl(0, 0, 2.05, 0.16, '#5f6771'); m.cyl(0, 0, 1.75, 0.55, '#7a4436', 0.16, 1.7); m.cone(0, 0, 1.86, 0.68, 1.4, '#49525d');
      const prof = [[0.6, 1.22], [1.2, 1.3], [2, 1.16], [2.9, 0.82], [3.8, 0.56], [4.7, 0.46], [5.1, 0.54]];
      for (let i = 0; i < prof.length - 1; i++) m.cyl(0, 0, prof[i][1], prof[i + 1][0] - prof[i][0] + 0.01, BRICK, prof[i][0], prof[i + 1][1], i === prof.length - 2 ? '#1d1412' : BRICK);
      if (!m.lit) for (let z = 1.3; z < 5; z += 0.17) { let j = prof.findIndex((p) => p[0] > z); const a = prof[j - 1], b = prof[j], rr = a[1] + (b[1] - a[1]) * (z - a[0]) / (b[0] - a[0]), q = m.P(0, 0, z), iron = Math.abs(z - 2.32) < 0.08 || Math.abs(z - 3.68) < 0.08; m.c.strokeStyle = iron ? '#2c3036' : 'rgba(40,18,14,.32)'; m.c.lineWidth = iron ? 4 : 0.8; m.c.beginPath(); m.c.ellipse(q[0], q[1], rr * K, rr * K * SQ, 0, 0, Math.PI); m.c.stroke(); }
      for (let i = 0; i < 7; i++) { const a = 0.25 + i * 0.44, x = Math.cos(a) * 1.74, y = Math.sin(a) * 1.74; m.win((u, v, z) => [x - Math.sin(a) * u, y + Math.cos(a) * u, z], 0, 0, 0.22, 0.3, 0.32, '#ff8238'); }
      for (const x of [-0.42, 0.42]) m.win(m.turn(0, 0, 0), x, 1.1, 1.95, 0.13, 0.26, '#ff9a4a');
      for (const a of [0.1, 1.05, 2.1, 3.05]) m.line([Math.cos(a) * 1.7, Math.sin(a) * 1.7, 0.45], [Math.cos(a) * 2.45, Math.sin(a) * 2.35, 0.1], BRASS, 5);
    },
  };
  const sprites = {};
  function sprite(type, rot = 0, f = 1) {
    const k = type + rot + ':' + f; if (sprites[k]) return sprites[k];
    const w = type === 'kiln' ? 240 : 110, h = type === 'kiln' ? 270 : 130, oy = type === 'kiln' ? 200 : 95, Q = 2.5, o = { w, h, ox: w / 2, oy };
    for (const lit of [0, 1]) { const c = document.createElement('canvas'); c.width = w * Q; c.height = h * Q; const x = c.getContext('2d'); x.scale(Q, Q); x.translate(w / 2, oy); x.lineJoin = x.lineCap = 'round'; DRAW[type](painter(x, lit), rot, f); o[lit ? 'lit' : 'base'] = c; }
    return (sprites[k] = o);
  }
  R.icon = (type) => { const sp = sprite(type, 0.3), c = document.createElement('canvas'), tall = ['mine', 'drill', 'foundry', 'steelw', 'scouts', 'watch'].includes(type), h = tall ? 92 : 68; c.width = 240; c.height = 160; const w = h * 1.5, q = 2.5; c.getContext('2d').drawImage(sp.base, (sp.ox - w / 2) * q, (sp.oy + 26 - h) * q, w * q, h * q, 0, 0, 240, 160); return c.toDataURL(); };
  const soft = {}; // blurred smoke discs, one per colour
  const blob = (c) => { if (soft[c]) return soft[c]; const k = document.createElement('canvas'); k.width = k.height = 64; const x = k.getContext('2d'), G = x.createRadialGradient(32, 32, 0, 32, 32, 32); G.addColorStop(0, `rgba(${c},.9)`); G.addColorStop(0.5, `rgba(${c},.45)`); G.addColorStop(1, `rgba(${c},0)`); x.fillStyle = G; x.fillRect(0, 0, 64, 64); return (soft[c] = k); };
  const put = (c, sp, x, y, layer = 'base') => c.drawImage(sp[layer], x - sp.ox, y - sp.oy, sp.w, sp.h);

  // ---------- terrain ----------
  const TX = 1150, TY = 700, TS = 1.6;
  const corner = (i, k = 1) => { const a = (i * 60 - 30) * Math.PI / 180; return [Math.cos(a) * k * K, Math.sin(a) * k * K * SQ]; };
  const hexPath = (c, x, y, k = 1) => { c.beginPath(); for (let i = 0; i < 6; i++) { const p = corner(i, k); i ? c.lineTo(x + p[0], y + p[1]) : c.moveTo(x + p[0], y + p[1]); } c.closePath(); };
  let ground = null, dyn = null, dynKey = '';
  const layer = () => { const c = document.createElement('canvas'); c.width = TX * 2 * TS; c.height = TY * 2 * TS; const x = c.getContext('2d'); x.scale(TS, TS); x.translate(TX, TY); return [c, x]; };
  function bakeGround() {
    const [c, x] = layer(); ground = c;
    const tiles = [...EH.map.tiles.values()].sort((a, b) => a.r - b.r || a.q - b.q);
    for (const t of tiles) {
      const px = t.x * K, py = t.y * K * SQ, z = t.h * 21, n = noise(t.q, t.r);
      if (t.h === 0) { hexPath(x, px, py, 1.03); x.fillStyle = css(mix([196, 208, 220], [214, 223, 231], n)); x.fill(); continue; }
      const face = (i, f) => { const a = corner(i), b = corner(i + 1); x.beginPath(); x.moveTo(px + a[0], py + a[1] - z); x.lineTo(px + b[0], py + b[1] - z); x.lineTo(px + b[0], py + b[1]); x.lineTo(px + a[0], py + a[1]); x.closePath(); const G = x.createLinearGradient(0, py - z, 0, py + 20); const col = [78 + n * 14, 88 + n * 12, 104 + n * 10]; G.addColorStop(0, css(mix(col, [0, 0, 0], 1 - f))); G.addColorStop(1, css(mix(col, [150, 165, 185], 0.35).map((v) => v * f))); x.fillStyle = G; x.fill();
        x.strokeStyle = 'rgba(25,30,42,.35)'; x.lineWidth = 0.8; for (let s = 9 + n * 5; s < z; s += 11 + noise(s, t.q) * 7) { x.beginPath(); x.moveTo(px + a[0], py + a[1] - s); x.lineTo(px + b[0], py + b[1] - s); x.stroke(); } };
      face(1, 0.72); face(2, 1);
      hexPath(x, px, py - z, 1.01); x.fillStyle = css(mix([190, 203, 217], [226, 233, 239], n * 0.6 + 0.4)); x.fill(); x.strokeStyle = 'rgba(110,130,155,.4)'; x.lineWidth = 1; x.stroke();
    }
    x.save(); // soft drifts, only over the floor
    for (let i = 0; i < 420; i++) { const t = tiles[(noise(i, 1) * tiles.length) | 0]; if (t.h || t.ice) continue; const a = noise(i, 2) * TAU, px = t.x * K + Math.cos(a) * 20, py = t.y * K * SQ + Math.sin(a) * 10, r = 14 + noise(i, 3) * 26; const G = x.createRadialGradient(0, 0, 0, 0, 0, r), up = i % 3; G.addColorStop(0, up ? 'rgba(244,248,252,.5)' : 'rgba(140,160,185,.28)'); G.addColorStop(1, 'rgba(220,230,240,0)'); x.save(); x.translate(px, py); x.scale(1, 0.4); x.fillStyle = G; x.fillRect(-r, -r, r * 2, r * 2); x.restore(); }
    x.restore();
    for (const t of tiles) if (t.ice) { hexPath(x, t.x * K, t.y * K * SQ, 1.02); x.fillStyle = '#8fb4c9'; x.fill(); x.strokeStyle = 'rgba(235,247,255,.6)'; x.lineWidth = 0.9; for (let i = 0; i < 3; i++) { x.beginPath(); x.moveTo(t.x * K - 25 + noise(i, t.q) * 50, t.y * K * SQ - 14); x.lineTo(t.x * K - 25 + noise(i, t.r) * 50, t.y * K * SQ + 14); x.stroke(); } }
    const rows = {}; for (const t of tiles) if (t.gate) (rows[t.r] = rows[t.r] || []).push(t.x);
    const road = Object.keys(rows).map(Number).sort((a, b) => a - b).map((r) => [rows[r].reduce((a, v) => a + v, 0) / rows[r].length * K, 1.5 * r * K * SQ]);
    if (road.length) for (const [w, a] of [[34, 0.12], [22, 0.18], [5, 0.2]]) { x.strokeStyle = `rgba(92,86,92,${a})`; x.lineWidth = w; x.lineCap = x.lineJoin = 'round'; x.beginPath(); x.moveTo(0, 30); road.forEach((p, i) => { const q = road[i + 1] || p; x.quadraticCurveTo(p[0], p[1], (p[0] + q[0]) / 2, (p[1] + q[1]) / 2); }); x.stroke(); }
    // fade the rim into mist
    x.globalCompositeOperation = 'destination-out'; x.save(); x.translate(60, -40); x.scale(1, 0.56); const G = x.createRadialGradient(0, 0, 720, 0, 0, 1010); G.addColorStop(0, 'rgba(0,0,0,0)'); G.addColorStop(1, 'rgba(0,0,0,1)'); x.fillStyle = G; x.fillRect(-1600, -1600, 3200, 3200); x.restore();
  }
  function bakeDyn() { // thawed ground and trodden paths
    const [c, x] = layer(); dyn = c;
    const warm = (px, py, rad, a) => { x.save(); x.translate(px, py); x.scale(1, SQ); const r = (rad + 0.45) * S3 * K, G = x.createRadialGradient(0, 0, 0, 0, 0, r); G.addColorStop(0, `rgba(94,78,74,${a})`); G.addColorStop(0.7, `rgba(110,98,98,${a * 0.7})`); G.addColorStop(1, 'rgba(120,120,130,0)'); x.fillStyle = G; x.beginPath(); x.arc(0, 0, r, 0, TAU); x.fill(); x.restore(); };
    if (S.kiln.lit) { warm(0, 0, D.KILN.radius[S.kiln.range], 0.62); for (const b of S.b) if (b.type === 'post' && b.done && b.on) { const p = at(b); warm(p[0], p[1], 2, 0.45); } }
    x.lineCap = 'round'; x.strokeStyle = 'rgba(84,76,78,.3)';
    for (const b of S.b) { const p = at(b); for (const w of [9, 4]) { x.lineWidth = w; x.beginPath(); x.moveTo(p[0], p[1] + 8); x.quadraticCurveTo(p[0] * 0.5 + (b.id % 5 - 2) * 6, p[1] * 0.62, 0, 26); x.stroke(); } }
  }
  const at = (o) => { const x = S3 * (o.q + o.r / 2), y = 1.5 * o.r; return [x * K, y * K * SQ]; };
  const rotOf = (b) => [0.28, -0.24, 0.12, -0.36][b.id % 4];

  // ---------- particles ----------
  const puffs = [], flakes = Array.from({ length: 900 }, (_, i) => ({ x: noise(i, 1), y: noise(i, 2), d: 0.4 + noise(i, 3) * 0.9 }));
  const puff = (x, y, o = {}) => { if (puffs.length < 320) puffs.push({ x, y, vx: 5 + Math.random() * 6, vy: -16 - Math.random() * 9, r: 3, g: 6, life: 1, k: 0.32, c: '205,212,220', ...o }); };
  function emit(dt) {
    const wind = R.wind || 0;
    if (S.kiln.lit) { const p = EH.kilnPower(S); if (Math.random() < dt * (3 + p * 2)) puff((Math.random() - 0.5) * 16, -164, { r: 8, g: 11 + p * 2, k: 0.17, vy: -26, c: '122,116,124' }); if (Math.random() < dt * p * (S.kiln.over ? 9 : 2)) puff((Math.random() - 0.5) * 18, -164, { r: 1.1, g: 0, k: 0.45, vy: -46, c: '255,150,70', add: 1 }); }
    for (const b of S.b) if (b.done && Math.random() < dt * 0.9) {
      const p = at(b), a = { bunk: [-12, -34], house: [-17, -48], cook: [4, -40], steelw: [12, -62], foundry: [17, -64], mine: [-20, -60], drill: [8, -58], post: [0, -40] }[b.type];
      if (a && (D.B[b.type].cap || b.type === 'post' || b.want || b.ox)) puff(p[0] + a[0], p[1] + a[1], b.type === 'post' ? { c: '235,240,245' } : {});
    }
    for (let i = puffs.length - 1; i >= 0; i--) { const q = puffs[i]; q.life -= dt * q.k; q.x += (q.vx + wind * 40) * dt; q.y += q.vy * dt; q.r += q.g * dt; if (q.life <= 0) puffs.splice(i, 1); }
  }

  // ---------- small figures ----------
  function person(x, y, p, night, step) {
    const s = p.k === 'c' ? 0.72 : 1, col = p.k === 'e' ? '#b0673f' : p.k === 'c' ? '#7f8f6a' : ['#3d4754', '#574a44', '#44504a'][p.i % 3], bob = Math.abs(Math.sin(step)) * 1.2;
    g.fillStyle = 'rgba(40,50,70,.3)'; g.beginPath(); g.ellipse(x, y, 3 * s, 1.4 * s, 0, 0, TAU); g.fill();
    g.fillStyle = col; g.beginPath(); g.moveTo(x - 2.3 * s, y); g.lineTo(x + 2.3 * s, y); g.lineTo(x + 1.3 * s, y - 6 * s - bob); g.lineTo(x - 1.3 * s, y - 6 * s - bob); g.fill();
    g.fillStyle = '#d7b699'; g.beginPath(); g.arc(x, y - 7.2 * s - bob, 1.6 * s, 0, TAU); g.fill();
    if (night) lamps.push([x + 3, y - 3, 26, 0.55]);
  }
  function ox(x, y, step, flip) {
    g.save(); g.translate(x, y); g.scale(flip ? -1.25 : 1.25, 1.25);
    g.fillStyle = 'rgba(40,50,70,.35)'; g.beginPath(); g.ellipse(0, 0, 14, 5, 0, 0, TAU); g.fill();
    g.strokeStyle = '#3d3a3a'; g.lineWidth = 2.6; for (const [i, lx] of [[0, -8], [1, -5], [2, 5], [3, 8]]) { const k = Math.sin(step + i * 1.7) * 2.4; g.beginPath(); g.moveTo(lx, -8); g.lineTo(lx + k * 0.6, -4); g.lineTo(lx + k, 0); g.stroke(); }
    const G = g.createLinearGradient(0, -20, 0, -6); G.addColorStop(0, '#d3a458'); G.addColorStop(1, '#6e4c2a'); g.fillStyle = G; g.beginPath(); g.roundRect(-11, -19, 21, 12, 6); g.fill();
    g.strokeStyle = '#4b351f'; g.lineWidth = 1; for (const k of [-5, 1, 6]) { g.beginPath(); g.moveTo(k, -19); g.lineTo(k, -7); g.stroke(); }
    g.fillStyle = '#8b6535'; g.beginPath(); g.roundRect(9, -18, 8, 8, 3); g.fill(); g.strokeStyle = '#e5dcc6'; g.lineWidth = 1.7; g.beginPath(); g.arc(13, -21, 4.5, 0.2, Math.PI - 0.2); g.stroke();
    g.fillStyle = '#3d3a3a'; g.fillRect(-7, -25, 3, 7); g.fillStyle = '#ffb060'; g.fillRect(14, -15, 2, 2); g.restore();
    lamps.push([x + (flip ? -18 : 18), y - 16, 34, 0.7]);
    if (Math.random() < 0.05) puff(x - (flip ? -7 : 7), y - 32, { r: 1.5, g: 5, k: 0.7 });
  }
  let lamps = [];
  function drawPeople(list) {
    const h = EH.hour(S), night = h < 7.5 || h > 17, places = {};
    for (const b of S.b) places['b' + b.id] = b; for (const n of S.nodes) places['n' + n.id] = n;
    for (const p of S.p) {
      if (p.away || p.s || p.bed) continue;
      const home = p.h && places['b' + p.h], ho = home ? at(home) : [Math.cos(p.i) * 95, Math.sin(p.i) * 58 + 8], o = p.j && places[p.j];
      const seed = noise(p.i, 5), jit = seed * 0.8; let pos = null, moving = true;
      const go = (a, b, t) => { const k = Math.max(0, Math.min(1, t)), bow = Math.sin(k * Math.PI) * (seed - 0.5) * 50; return [a[0] + (b[0] - a[0]) * k + bow, a[1] + (b[1] - a[1]) * k + bow * 0.3 + 12]; };
      if (o) {
        const w = at(o), s = o.shift === 1 ? 6 : 8, e = o.shift === 1 ? 20 : 18, open = !o.type || o.type === 'gather' || o.type === 'saw';
        if (o.shift === 2) { if (open) pos = [w[0] + Math.cos(p.i * 2.4) * 26, w[1] + Math.sin(p.i * 2.4) * 13 + 8]; moving = false; }
        else if (h > s - 1 - jit && h < s + 0.2 - jit) pos = go(ho, w, h - (s - 1 - jit));
        else if (h > e + jit && h < e + 1.2 + jit) pos = go(w, ho, h - e - jit);
        else if (h >= s && h <= e && open) { let c = w; if (o.type === 'gather') { const P = EH.pilesNear(S, o); if (P.length) c = at(P[p.i % P.length]); } pos = [c[0] + Math.cos(p.i * 2.4) * (20 + seed * 10), c[1] + Math.sin(p.i * 2.4) * (11 + seed * 5) + 6]; moving = false; }
      } else if (h >= 7 && h < 21 && EH.outside(S) > -60) {
        const site = S.b.find((b) => !b.done || b.upTo);
        if (site && p.k !== 'c' && h < 20) { const w = at(site); pos = [w[0] + Math.cos(p.i * 1.9 + clock * 0.1) * 28, w[1] + Math.sin(p.i * 1.9 + clock * 0.1) * 14 + 6]; }
        else if (seed < 0.55 || !home) { const a = p.i * 1.7 + clock * 0.03 * (p.i % 2 ? 1 : -1), rr = 2.7 + seed * 1.2; pos = [Math.cos(a) * rr * K, Math.sin(a) * rr * K * SQ + 4]; }
      } else if (!home) pos = ho;
      if (pos) list.push({ y: pos[1], f: () => person(pos[0], pos[1], p, night, moving && R.motion ? clock * 7 + p.i : 0) });
    }
    let i = 0;
    for (const b of S.b) if (b.ox) { const w = at(b), a = clock * 0.35 + b.id; list.push({ y: w[1] + Math.sin(a) * 16 + 10, f: () => ox(w[0] + Math.cos(a) * 34, w[1] + Math.sin(a) * 16 + 10, clock * 5, Math.sin(a) > 0) }); }
    for (; i < EH.oxFree(S); i++) { const x = 110 + i * 34; list.push({ y: 52, f: () => ox(x, 52, 0, false) }); }
  }

  // ---------- frame ----------
  const SKY = [[0, [44, 54, 88]], [5.5, [50, 60, 96]], [7.5, [150, 134, 150]], [9.5, [222, 226, 232]], [14, [228, 232, 236]], [16.5, [196, 160, 152]], [18.5, [84, 80, 118]], [21, [48, 58, 94]], [24, [44, 54, 88]]];
  const ambient = (h) => { for (let i = 0; i < SKY.length - 1; i++) if (h >= SKY[i][0] && h <= SKY[i + 1][0]) return mix(SKY[i][1], SKY[i + 1][1], (h - SKY[i][0]) / (SKY[i + 1][0] - SKY[i][0])); return SKY[0][1]; };
  const toScreen = (x, y) => [(x - R.cam.x) * R.cam.z + W / 2, (y - R.cam.y) * R.cam.z + H / 2];
  R.toScreen = (o) => toScreen(...at(o));
  R.pickTile = (sx, sy) => {
    const x = ((sx - W / 2) / R.cam.z + R.cam.x) / K, y = ((sy - H / 2) / R.cam.z + R.cam.y) / K / SQ;
    let q = S3 / 3 * x - y / 3, r = 2 / 3 * y, s = -q - r, a = Math.round(q), b = Math.round(r), c = Math.round(s);
    const da = Math.abs(a - q), db = Math.abs(b - r), dc = Math.abs(c - s); if (da > db && da > dc) a = -b - c; else if (db > dc) b = -a - c;
    return EH.map.tiles.get(EH.key(a, b)) || null;
  };
  R.resize = () => { dpr = Math.min(2, window.devicePixelRatio || 1); W = innerWidth; H = innerHeight; cv.width = W * dpr; cv.height = H * dpr; light.width = Math.ceil(W / 4); light.height = Math.ceil(H / 4); };
  R.init = (canvas) => { cv = canvas; g = cv.getContext('2d'); R.resize(); addEventListener('resize', R.resize); bakeGround(); };
  R.fit = () => { R.cam.z = Math.max(0.6, Math.min(1.5, Math.min(W / 1250, H / 760))); R.cam.x = 40; R.cam.y = -20; };

  function badge(x, y, text, bg, fg = '#12171d') { g.font = '700 11px "Segoe UI",sans-serif'; const w = g.measureText(text).width + 10; g.fillStyle = bg; g.beginPath(); g.roundRect(x - w / 2, y - 8, w, 16, 4); g.fill(); g.fillStyle = fg; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText(text, x, y + 0.5); }

  R.draw = (state, dt) => {
    S = state; if (R.motion) clock += dt;
    const T = EH.outside(S), h = EH.hour(S), storm = Math.max(0, Math.min(1, (-T - 50) / 45)), cold = Math.max(0, Math.min(1, (-T - 20) / 60));
    R.wind = 0.25 + storm * 2.4; emit(Math.min(dt, 0.1));
    let amb = ambient(h); amb = mix(amb, [92, 106, 138], storm * 0.75);
    const key = [S.kiln.lit, S.kiln.range, S.b.map((b) => b.id + b.type + b.done + b.on).join()].join('|');
    if (key !== dynKey || !dyn) { dynKey = key; bakeDyn(); }
    g.setTransform(dpr, 0, 0, dpr, 0, 0);
    g.fillStyle = css(mix([176, 190, 207], [120, 134, 156], storm)); g.fillRect(0, 0, W, H);
    const z = R.cam.z; g.setTransform(dpr * z, 0, 0, dpr * z, dpr * (W / 2 - R.cam.x * z), dpr * (H / 2 - R.cam.y * z));
    g.drawImage(ground, -TX, -TY, TX * 2, TY * 2); g.drawImage(dyn, -TX, -TY, TX * 2, TY * 2);

    // overlays that lie on the ground
    const warmTile = (t) => EH.band(T + (EH.heated(S, t.q, t.r) ? EH.kilnHeat(S) : 0));
    if (R.heat || R.ghost) for (const t of EH.map.tiles.values()) if (t.floor && !t.kiln) {
      const ok = R.ghost ? EH.canPlace(S, R.ghost, t.q, t.r).ok : true;
      hexPath(g, t.x * K, t.y * K * SQ, 0.95);
      if (R.heat) { g.globalAlpha = 0.42; g.fillStyle = D.BANDS[warmTile(t)].c; g.fill(); g.globalAlpha = 1; }
      else if (ok) { g.fillStyle = EH.heated(S, t.q, t.r) ? 'rgba(242,166,90,.2)' : 'rgba(110,160,200,.14)'; g.fill(); g.strokeStyle = 'rgba(40,60,85,.35)'; g.lineWidth = 0.8; g.stroke(); }
    }
    const reach = (o, n, col) => { for (const t of EH.map.tiles.values()) if (t.floor && EH.hexDist(t.q, t.r, o.q, o.r) <= n) { hexPath(g, t.x * K, t.y * K * SQ, 0.95); g.fillStyle = col; g.fill(); } };
    const focus = R.sel && R.sel.o; if (focus && (focus.type === 'gather' || focus.type === 'post')) reach(focus, 2, 'rgba(255,190,110,.18)');
    if (R.hover && !R.ghost && R.hover.floor) { hexPath(g, R.hover.x * K, R.hover.y * K * SQ, 0.97); g.strokeStyle = 'rgba(255,244,220,.75)'; g.lineWidth = 1.4; g.stroke(); }
    if (focus) { const p = at(focus); hexPath(g, p[0], p[1], 0.99); g.strokeStyle = '#f08a4b'; g.lineWidth = 2.6; g.stroke(); }

    // things that stand up, back to front
    const list = [], lit = []; lamps = [];
    const shadow = (x, y, r) => { g.fillStyle = 'rgba(45,58,84,.22)'; g.beginPath(); g.ellipse(x + 5, y + 3, r, r * 0.5, 0, 0, TAU); g.fill(); };
    for (const n of S.nodes) if ((n.amt > 0 || !n.max) && !S.b.some((b) => b.q === n.q && b.r === n.r)) { const p = at(n); list.push({ y: p[1] - 2, f: () => { shadow(p[0], p[1], 27); put(g, sprite(n.kind, 0, n.max ? 0.4 + Math.ceil(n.amt / n.max * 4) * 0.15 : 1), p[0], p[1]); } }); }
    list.push({ y: 34, f: () => { shadow(10, 6, 88); put(g, sprite('kiln'), 0, 0); } });
    for (const b of S.b) {
      const p = at(b);
      list.push({ y: p[1], f: () => {
        shadow(p[0], p[1], 27);
        if (!b.done) { const f = Math.min(1, b.prog / b.need); put(g, sprite('site'), p[0], p[1]); if (f > 0.05) { g.save(); g.beginPath(); g.rect(p[0] - 60, p[1] + 25 - 85 * f, 120, 85 * f); g.clip(); put(g, sprite(b.type, rotOf(b)), p[0], p[1]); g.restore(); } }
        else { put(g, sprite(b.type, rotOf(b)), p[0], p[1]); if (b.upTo) { g.globalAlpha = 0.8; put(g, sprite('site'), p[0], p[1]); g.globalAlpha = 1; } }
      } });
      const def = D.B[b.type]; if (b.done && (def.cap || b.want || b.ox || b.type === 'post' || !def.slots)) lit.push([sprite(b.type, rotOf(b)), p]);
    }
    drawPeople(list);
    list.sort((a, b) => a.y - b.y).forEach((o) => o.f());
    if (R.ghost && R.hover) {
      const t = R.hover, p = [t.x * K, t.y * K * SQ], ok = EH.canPlace(S, R.ghost, t.q, t.r).ok;
      if (R.ghost === 'gather' || R.ghost === 'post') reach(t, 2, 'rgba(255,190,110,.25)');
      hexPath(g, p[0], p[1], 0.97); g.strokeStyle = ok ? '#ffe2a8' : '#d8503c'; g.lineWidth = 2.6; g.stroke();
      g.globalAlpha = ok ? 0.85 : 0.4; put(g, sprite(R.ghost, 0.28), p[0], p[1]); g.globalAlpha = 1;
    }
    for (const q of puffs) if (!q.add) { const r = q.r * 1.5; g.globalAlpha = Math.max(0, q.life) * 0.5; g.drawImage(blob(q.c), q.x - r, q.y - r, r * 2, r * 2); }
    g.globalAlpha = 1;

    // light: multiply the scene by a small light map
    const dark = 1 - (amb[0] + amb[1] + amb[2]) / 690;
    lg.setTransform(1, 0, 0, 1, 0, 0); lg.globalCompositeOperation = 'source-over'; lg.fillStyle = css(amb); lg.fillRect(0, 0, light.width, light.height);
    lg.globalCompositeOperation = 'lighter'; lg.setTransform(z / 4, 0, 0, z / 4, (W / 2 - R.cam.x * z) / 4, (H / 2 - R.cam.y * z) / 4);
    const glow = (x, y, r, a, c = '255,150,80') => { const G = lg.createRadialGradient(x, y / 0.7, 0, x, y / 0.7, r); G.addColorStop(0, `rgba(${c},${a})`); G.addColorStop(0.5, `rgba(${c},${a * 0.4})`); G.addColorStop(1, `rgba(${c},0)`); lg.save(); lg.scale(1, 0.7); lg.fillStyle = G; lg.fillRect(x - r, y / 0.7 - r, r * 2, r * 2); lg.restore(); };
    const flick = R.motion ? 0.94 + 0.06 * Math.sin(clock * 5.3) * Math.sin(clock * 3.1) : 1, k = 0.25 + dark * 0.95;
    if (S.kiln.lit) glow(0, 0, D.KILN.radius[S.kiln.range] * 74, Math.min(1, k * (0.55 + EH.kilnPower(S) * 0.12 + (S.kiln.over ? 0.2 : 0)) * flick));
    for (const [sp, p] of lit) glow(p[0], p[1], 62, k * 0.42);
    for (const l of lamps) glow(l[0], l[1], l[2], l[3] * dark * 1.3, '255,190,110');
    g.setTransform(dpr, 0, 0, dpr, 0, 0); g.globalCompositeOperation = 'multiply'; g.imageSmoothingEnabled = true; g.drawImage(light, 0, 0, W, H);
    g.globalCompositeOperation = 'lighter'; g.setTransform(dpr * z, 0, 0, dpr * z, dpr * (W / 2 - R.cam.x * z), dpr * (H / 2 - R.cam.y * z));
    g.globalAlpha = Math.min(1, 0.25 + dark * 1.1); for (const [sp, p] of lit) put(g, sp, p[0], p[1], 'lit');
    if (S.kiln.lit) { g.globalAlpha = flick; put(g, sprite('kiln'), 0, 0, 'lit'); const G = g.createRadialGradient(0, -163, 0, 0, -163, 60); G.addColorStop(0, `rgba(255,140,70,${0.35 + EH.kilnPower(S) * 0.1})`); G.addColorStop(1, 'rgba(255,120,60,0)'); g.fillStyle = G; g.fillRect(-60, -223, 120, 120); }
    g.globalAlpha = 1; for (const q of puffs) if (q.add) { g.fillStyle = `rgba(${q.c},${q.life})`; g.beginPath(); g.arc(q.x, q.y, q.r, 0, TAU); g.fill(); }
    g.globalCompositeOperation = 'source-over';

    // weather, in screen space
    g.setTransform(dpr, 0, 0, dpr, 0, 0);
    if (storm > 0) for (let i = 0; i < 5; i++) { const x = ((noise(i, 3) + clock * (0.05 + i * 0.012)) % 1.4 - 0.2) * W, y = noise(i, 8) * H, r = W * 0.42, G = g.createRadialGradient(x, y, 0, x, y, r); G.addColorStop(0, `rgba(196,208,224,${0.2 * storm})`); G.addColorStop(1, 'rgba(196,208,224,0)'); g.fillStyle = G; g.fillRect(0, 0, W, H); }
    const n = (120 + cold * 260 + storm * 520) | 0; g.strokeStyle = g.fillStyle = `rgba(240,246,252,${0.55 + storm * 0.2})`; g.lineCap = 'round';
    for (let i = 0; i < n; i++) { const f = flakes[i], x = ((f.x + clock * (0.012 + R.wind * 0.12) * f.d) % 1) * (W + 40) - 20, y = ((f.y + clock * (0.05 + storm * 0.12) * f.d) % 1) * (H + 20) - 10; if (storm > 0.25) { g.lineWidth = f.d * 1.1; g.beginPath(); g.moveTo(x, y); g.lineTo(x - 16 * storm * f.d, y - 5 * f.d); g.stroke(); } else { g.beginPath(); g.arc(x, y, f.d * 1.25, 0, TAU); g.fill(); } }
    if (cold > 0.05) { const G = g.createRadialGradient(W / 2, H / 2, Math.min(W, H) * 0.48, W / 2, H / 2, Math.hypot(W, H) * 0.56); G.addColorStop(0, 'rgba(214,230,244,0)'); G.addColorStop(1, `rgba(214,230,244,${0.1 + cold * 0.5})`); g.fillStyle = G; g.fillRect(0, 0, W, H); }

    // labels stay sharp above the light
    for (const b of S.b) {
      const p = toScreen(...at(b)), y = p[1] - 52 * z;
      if (!b.done || b.upTo) { const f = Math.min(1, b.prog / b.need); g.fillStyle = 'rgba(18,23,29,.85)'; g.beginPath(); g.roundRect(p[0] - 21, y, 42, 8, 4); g.fill(); g.fillStyle = '#f2c14e'; g.beginPath(); g.roundRect(p[0] - 19, y + 2, Math.max(4, 38 * f), 4, 2); g.fill(); continue; }
      const def = D.B[b.type], bi = EH.band(EH.warmth(S, b));
      if (R.heat) continue;
      if ((def.cap || (def.slots && b.want)) && bi >= 2 && !def.noheat) badge(p[0], y, D.BANDS[bi].n, D.BANDS[bi].c, bi >= 3 ? '#fff' : '#12171d');
      else if (def.slots && !b.want && !b.ox) badge(p[0], y, 'No crew', '#e9dfc9');
    }
    if (R.heat) for (const o of [...S.b, ...S.nodes]) if (o.type || o.amt > 0) { const p = toScreen(...at(o)), v = EH.warmth(S, o); badge(p[0], p[1] + 4, `${v}°`, 'rgba(18,23,29,.85)', '#fff'); }
  };
})();
