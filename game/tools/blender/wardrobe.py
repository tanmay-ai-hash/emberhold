# Clothing for refs 4 (worker), 5 (engineer) and 6 (child). Runs inside people.py
head = c[c[:, 2] > eye[2] + 0.02 * hs]; hx = head[:, 0].max(); hyf = head[:, 1].min(); hyb = head[:, 1].max(); hyc = (hyf + hyb) / 2; hr = (hyb - hyf) / 2; top = c[:, 2].max(); ez = eye[2]
dep = lambda: bpy.context.evaluated_depsgraph_get()
def bvh(o): bpy.context.view_layer.update(); return BVHTree.FromObject(o, dep())
def snap(t, p, off): q = t.find_nearest(Vector(p)); return q[0] + q[1] * off, q[1]
# ---- head, painted skin
hd = cut(dup(body), lambda a: (a[:, 2] > NECK - 0.045 * S) & (np.abs(a[:, 0]) < 0.12 * S)); a = co(hd); n = normals(hd); col = np.tile(np.array([[0.50, 0.33, 0.255], [0.55, 0.385, 0.31], [0.60, 0.42, 0.34]][1 if FEM else 2 if KID else 0], np.float32), (len(a), 1))
rx = np.abs(a[:, 0]); dz = (a[:, 2] - ez) / hs; dx = (rx - ex) / hs; fr = n[:, 1] < 0.1; nz = np.array([noise.noise(Vector(p) * 90) for p in a])
def tint(m, q, k): m = np.clip(m * k, 0, 1)[:, None]; col[:] = col * (1 - m) + np.array(q) * m
G = lambda x, s: np.exp(-(x / s) ** 2)
tint(G(rx - 0.045 * hs, 0.022 * hs) * G(dz + 0.038, 0.022) * fr, (0.60, 0.25, 0.20), 0.65); tint(G(rx, 0.016 * hs) * G(dz + 0.037, 0.018) * fr, (0.62, 0.24, 0.19), 0.75) # wind-burnt cheeks and nose
tint(G(rx - hx, 0.02) * G(dz + 0.02, 0.03), (0.58, 0.24, 0.2), 0.6); tint(G(dx, 0.018) * G(dz + 0.004, 0.011) * fr, (0.26, 0.15, 0.13), 0.55)
tint((np.abs(dx) < 0.021) * G(dz - 0.0185 - 0.10 * np.clip(dx + 0.005, -1, 0.004), 0.0048) * fr, (0.07, 0.05, 0.04) if not KID else (0.2, 0.12, 0.07), 1.1); lipz = -0.0665 if not KID else -0.063
tint((rx < 0.024 * hs) * G(dz - lipz, 0.0065) * fr, (0.40, 0.15, 0.135), 0.85); col *= (1 + 0.10 * nz)[:, None]
if not FEM and not KID: tint(ss(-0.028, -0.05, dz) * (a[:, 1] < hyc + 0.03) * (0.6 + nz), (0.13, 0.11, 0.10), 0.7)
put(hd, a); hd["col"] = 1; hcol = KDTree(len(a)); [hcol.insert(p, i) for i, p in enumerate(a)]; hcol.balance(); hd0 = col.copy()
dec(hd, 5200); add(hd, SKIN, None, bone="head*"); hd["paint"] = 1; paint = lambda p: hd0[hcol.find(p)[1]]
for e, x in ((eL, 1), (eR, -1)): add(e, EYE, None, bone="head", n=260)
if not FEM and not KID: # full beard, grown from the jaw, plus moustache
    b_ = cut(dup(body), lambda a: (a[:, 2] < ez - 0.046) & (a[:, 2] > NECK - 0.01) & (a[:, 1] < hyc + 0.022) & ~((np.abs(a[:, 0]) < 0.026) & (np.abs(a[:, 2] - ez - lipz) < 0.0085))); fat(b_, lambda a, n: 0.007 + 0.013 * ss(-0.062, -0.10, a[:, 2] - ez) + 0.004 * np.array([noise.noise(Vector((p[0] * 150, p[1] * 60, p[2] * 35))) for p in a])); add(b_, HAIR, (0.115, 0.098, 0.085), 0.35, only=3, bone="head*", n=1700)
if KID: h_ = cut(dup(body), lambda a: (a[:, 2] > ez - 0.045) & (a[:, 2] < ez + 0.06) & (a[:, 1] > hyc - .012) & ~((np.abs(a[:, 0]) > hx - .012) & (a[:, 2] < ez + .012) & (a[:, 1] < hyc + .022))); fat(h_, lambda a, n: 0.007 + 0.002 * np.array([noise.noise(Vector((p[0] * 60, p[1] * 60, p[2] * 160))) for p in a])); add(h_, HAIR, (0.16, 0.095, 0.05), 0.3, bone="head*", n=800)
if FEM: # hair drawn back under the cap
    h_ = cut(dup(body), lambda a: (a[:, 2] > ez - 0.06) & (a[:, 2] < ez + 0.075) & (a[:, 1] > hyf + 0.075)); fat(h_, lambda a, n: 0.012 + 0.003 * np.array([noise.noise(Vector((p[0] * 40, p[1] * 40, p[2] * 160))) for p in a])); add(h_, HAIR, (0.075, 0.045, 0.028), 0.3, bone="head*", n=1100)
    add(pad((0, hyb + 0.03, ez - 0.055), (0.085, 0.06, 0.07), (0, 1, 0), 0.8), HAIR, (0.07, 0.042, 0.026), 0.3, bone="head", n=260)
# ---- coat
off_arm, off_body, hem, flare = (0.021, 0.036, Z(0.60), (0.255, 0.215)) if who == "worker" else (0.017, 0.026, Z(0.30), (0.275, 0.25)) if FEM else (0.026, 0.044, Z(0.55), (0.29, 0.27))
def swell(a, n):
    t = limb(a); d = np.where(t > 0, off_arm + 0.012 * ss(0.55, 0.8, t) + 0.010 * ss(0.35, 0.05, t), off_body); z = a[:, 2]; d = np.where(t > 0, d, d * (0.72 + 0.28 * ss(Z(1.5), Z(1.3), z)) + 0.010 * G(z - Z(1.12), 0.12 * S)); return d * S
coat = smooth(dup(body), 6); fat(coat, swell); by = J["pelvis"].y; w0 = [0.178 if not FEM else 0.158, 0.142 if not FEM else 0.135]
if KID: w0 = [0.20, 0.175]
rings = []
for i in range(9): f = i / 8; z = Z(1.10) + (hem - 0.05 * S - Z(1.10)) * f; g = f ** (0.8 if not FEM else 0.95); rings.append([z, 0, by + 0.004, (w0[0] + (flare[0] - w0[0]) * g) * S, (w0[1] + (flare[1] - w0[1]) * g) * S])
rings = [[Z(1.13), 0, by, w0[0] * .8 * S, w0[1] * .8 * S]] + rings; coat = join(coat, loft(rings)); coat = remesh(coat, 0.0085 * max(S, 0.75)); smooth(coat, 8); folds(coat, 0.0082, (Z(1.0), hem)); smooth(coat, 2, 0.35)
hemcut(coat, hem, lambda a: np.where(limb(a) > 0, limb(a) < 0.80, (a[:, 2] > hem) & (a[:, 2] < NECK + 0.012 * S))); tc = bvh(dup(coat)); 
if FEM: cut(coat, lambda a: np.where(limb(a) > 0, limb(a) > 0.52, a[:, 2] < Z(0.86)))
dec(coat, 4600 if who == 'worker' else 3000 if FEM else 3900); mod(coat, "SOLIDIFY", thickness=0.012 * S, offset=-1.0); apply(coat)
CC = (0.155, 0.112, 0.075) if who == "worker" else (0.040, 0.045, 0.062) if FEM else (0.135, 0.105, 0.072); add(coat, LINEN if who == "worker" else WOOL, CC, 0.16).__setitem__("skirt", 1)
def sk(o): o["skirt"] = 1; return o
def front(x, z0, z1, off, n_=16): # line down the front of the coat
    P = []; N = []
    for i in range(n_):
        z = z0 + (z1 - z0) * i / (n_ - 1); h = tc.ray_cast(V(x * S, -1, z), V(0, 1, 0)); 
        if not h[0]: continue
        P.append(h[0] + h[1] * off); N.append(V(h[1].x * .5, h[1].y, h[1].z * .3).normalized())
    for _ in range(3): P = [P[0]] + [(P[i - 1] + P[i] * 2 + P[i + 1]) / 4 for i in range(1, len(P) - 1)] + [P[-1]]
    return P, N
def buttons(x, zs, r=0.0085, col=(0.32, 0.2, 0.08)):
    for z in zs: h = tc.ray_cast(V(x * S, -1, z), V(0, 1, 0)); add(sk(cyl(h[0] + h[1] * 0.004, h[0] + h[1] * 0.011, r * max(S, .8), 8)), METAL, col, bone=None)
def belt(z, w, col, mat=HIDE, off=0.006, tilt_=0.0, buckle=True):
    P, N = around(tc, z, off * S, tiltz=tilt_); add(sk(ribbon(P, N, w * S, 0.006 * S, True)), mat, col)
    if buckle: q = P[0]; add(sk(pad(q + V(0, -0.008, 0), (w * 1.25 * S, 0.008, w * 1.2 * S), (0, -1, 0), 0.3, lv=1)), METAL, (0.40, 0.26, 0.10)); add(sk(pad(q + V(0, -0.0105, 0), (w * .75 * S, 0.008, w * .7 * S), (0, -1, 0), 0.3, lv=0)), mat, col)
    return P, N
def pouch(P, N, i, size, col, drop=0.0, flap=True, mat=HIDE):
    n_ = N[i % len(N)]; p = P[i % len(P)] + n_ * size[1] * 0.46 * S + V(0, 0, -drop); s_ = [v * S for v in size]; add(sk(pad(p, s_, n_, 0.4, 0.4)), mat, col, n=230)
    if flap: add(sk(pad(p + V(0, 0, s_[2] * .27) + n_ * s_[1] * .2, (s_[0] * 1.06, s_[1] * .85, s_[2] * .5), n_, 0.4)), mat, tuple(v * .8 for v in col), n=150); add(sk(cyl(p + n_ * s_[1] * .6 + V(0, 0, s_[2] * .08), p + n_ * s_[1] * .72 + V(0, 0, s_[2] * .08), 0.007 * S, 6)), METAL, (0.35, 0.23, 0.09))
def wrist(r, fat_, mat, col, t=0.79, fur=0.0): # cuff ring on both arms
    for x in (1, -1):
        d = V(ax.x * x, ax.y, ax.z).normalized(); m = V(sh.x * x, sh.y, sh.z) + V(ax.x * x, ax.y, ax.z) * t; s_ = d.cross(V(0, 1, 0)).normalized(); u = s_.cross(d); add(tube([m + (s_ * math.cos(TAU * i / 18) + u * math.sin(TAU * i / 18)) * r * S for i in range(18)], fat_ * S, 0.9, 8, True, d), mat, col, 0.2, fur=fur)
def scarf(loops, r, R, mat, col, tail):
    for i, (z, tw) in enumerate(loops): add(tube([V(math.sin(TAU * j / 30) * R[0] * (1 + .06 * math.sin(j * 1.3 + i)), -0.014 * S - math.cos(TAU * j / 30) * (R[1] + .010) * (1 + .05 * math.cos(j * 1.9 + i)), z + 0.022 * S * math.sin(TAU * j / 30 + tw) + 0.010 * S * math.cos(TAU * j / 30)) for j in range(30)], lambda j: r * (1 + .16 * math.sin(j * 2.3 + i * 2)), 0.78, 9), mat, col, 0.2, bone="chest+", n=520)
    for x, l in tail: P, N = front(x, NECK - 0.055 * S, NECK - l * S, 0.016 * S, 10); N = [q.normalized() for q in N]; add(ribbon(P, N, 0.075 * S, 0.017 * S), mat, col, 0.2, bone="chest+")
def boots(h, o_, mat, col, straps):
    b_ = smooth(cut(dup(body), lambda a: (limb(a) < 0) & (a[:, 2] < Z(h))), 4); fat(b_, lambda a, n: (o_ + 0.010 * ss(Z(h) - .06, Z(h), a[:, 2])) * S * np.ones(len(a))); mod(b_, "SOLIDIFY", thickness=0.03 * S, offset=-1); apply(b_); b_ = remesh(b_, 0.009 * max(S, .75)); smooth(b_, 14)
    a = co(b_); a[:, 2] = np.maximum(a[:, 2], 0.012 * S); z = a[:, 2:3]; cr = np.array([[0.006 * S * ridge(V(p[0], p[1], p[2] * 2.2), 14 / S) * (1 if p[2] > .05 * S else 0)] for p in a]); put(b_, a + normals(b_) * cr); add(b_, mat, col, 0.2, n=1700)
    for x in (1, -1):
        f_ = c[(c[:, 2] < 0.05 * S) & (c[:, 0] * x > 0)]; m = (f_.min(0) + f_.max(0)) / 2; d = f_.max(0) - f_.min(0); add(pad((m[0], m[1] - .002, 0.012 * S), (d[0] + .018 * S, d[1] + .034 * S, 0.026 * S), (0, -1, 0), 0.35, lv=1), HIDE, (0.022, 0.019, 0.017), bone="foot.L" if x > 0 else "foot.R"); tb = bvh(b_)
        for z_ in straps:
            m = ring(Z(z_), (lambda a: a[:, 0] > 0.01) if x > 0 else (lambda a: a[:, 0] < -0.01)); P = []; N = []
            for i in range(16): d_ = V(math.sin(TAU * i / 16), -math.cos(TAU * i / 16), 0); h_ = tb.ray_cast(V(m[0], m[1], Z(z_)) + d_ * 0.2 * S, -d_); P.append((h_[0] or V(m[0], m[1], Z(z_)) + d_ * 0.07 * S) + d_ * 0.003 + V(0, 0, 0.006 * math.sin(i * .8))); N.append(d_)
            add(ribbon(P, N, 0.020 * S, 0.005 * S, True), HIDE, (0.07, 0.045, 0.028))
def trousers(o_, mat, col, lo=0.27, n_=2300):
    t_ = smooth(cut(dup(body), lambda a: (limb(a) < 0) & (a[:, 2] < hem + 0.10 * S) & (a[:, 2] > Z(lo))), 6); fat(t_, lambda a, n: (o_ + 0.016 * G(a[:, 2] - Z(0.36), 0.06 * S) + 0.008 * G(a[:, 2] - Z(0.50), 0.05 * S)) * S); a = co(t_); d = np.array([0.012 * S * (ridge(V(p[0] * 1.2, p[1] * 1.2, p[2] * 2.6), 7 / S) - .5) for p in a]); put(t_, a + normals(t_) * d[:, None]); smooth(t_, 1, .3); add(t_, mat, col, 0.18, n=n_)
def gloves(o_, mat, col): g = cut(dup(body), lambda a: limb(a) > 0.775); fat(g, lambda a, n: o_ * S * np.ones(len(a))); g = smooth(g, 3, .4); add(g, mat, col, 0.2, n=1900)
def crown(z0, up_, pad_, mat, col, bumps=0.004, n_=900, squash=1.0): # cap that follows the skull
    r_ = []
    for i in range(12): f = i / 11; z = z0 + (top + up_ - z0) * math.sin(f * math.pi / 2); k = math.sqrt(max(0.0008, 1 - f ** (2.1 if KID else 2.7))); r_.append([z, 0, hyc + 0.004, (hx + pad_) * k * squash, (hr + pad_) * k])
    o = loft(r_, 34); mod(o, "SUBSURF", levels=1); apply(o); a = co(o); put(o, a + normals(o) * np.array([[bumps * noise.noise(Vector(p) * 24 / hs) + bumps * .6 * ridge(p, 13 / hs)] for p in a])); return add(o, mat, col, 0.2, bone="head", n=n_)
def goggles(z, y, col=(0.34, 0.215, 0.085), only=4, off=0.012):
    for x in (1, -1):
        p = V(x * 0.036 * hs, y, z); d = V(x * 0.22, -1, 0.22).normalized(); add(cyl(p, p + d * 0.027 * hs, 0.0285 * hs, 18, 0.0265 * hs), METAL, col, only=only, bone="head"); add(cyl(p + d * 0.024 * hs, p + d * 0.0285 * hs, 0.021 * hs, 16), EYE, (0.05, 0.075, 0.085), only=only, bone="head"); add(tube([p + d * 0.004 + (d.cross(V(0, 0, 1)).normalized() * math.cos(TAU * i / 16) + V(0, 0, 1) * math.sin(TAU * i / 16)) * 0.029 * hs for i in range(16)], 0.0058 * hs, up=d), HIDE, (0.05, 0.034, 0.024), only=only, bone="head")
    add(cyl((-0.012 * hs, y - .012, z), (0.012 * hs, y - .012, z), 0.0055 * hs, 8), METAL, col, only=only, bone="head"); P = [V(math.sin(TAU * i / 32) * (hx + off + .012), hyc - math.cos(TAU * i / 32) * (hr + off + .012), z - 0.012 * (1 - math.cos(TAU * i / 32))) for i in range(32)]; add(ribbon(P, [V(p.x, p.y - hyc, 0).normalized() for p in P], 0.024 * hs, 0.004, True), HIDE, (0.055, 0.037, 0.026), only=only, bone="head")
def imported(slug, n_): # a scanned prop with its photo colours carried on the vertices
    old = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=PH + slug + "/" + slug + ".gltf"); got = [o for o in bpy.data.objects if o not in old]; M = [o for o in got if o.type == "MESH"]; res = []
    for o in M:
        o.data.transform(o.matrix_world); o.matrix_world = Matrix(); o.parent = None; im = None
        for m in o.data.materials:
            for nd in (m.node_tree.nodes if m and m.node_tree else []):
                if nd.type == "BSDF_PRINCIPLED" and nd.inputs["Base Color"].links:
                    q = nd.inputs["Base Color"].links[0].from_node
                    while q.type != "TEX_IMAGE" and any(i.links for i in q.inputs): q = [i for i in q.inputs if i.links][0].links[0].from_node
                    im = q.image if q.type == "TEX_IMAGE" else None
        dec(o, max(60, int(n_ * tris(o) / max(1, sum(tris(q) for q in M))))); C = np.full((len(o.data.vertices), 3), 0.2, np.float32)
        if im:
            w, h = im.size; px = np.empty(w * h * 4, np.float32); im.pixels.foreach_get(px); px = px.reshape(h, w, 4); uv = o.data.uv_layers[0].data
            for l in o.data.loops: u_ = uv[l.index].uv; C[l.vertex_index] = px[int(u_.y % 1 * h) % h, int(u_.x % 1 * w) % w, :3] ** 2.2
        o["vc"] = 1; res.append((o, C))
    return res
VC = {}
def prop(slug, n_, mat, only, bone, place, bright=1.0):
    L = imported(slug, n_); allv = np.concatenate([co(o) for o, _ in L]); lo, hi = allv.min(0), allv.max(0); print("PROP", slug, lo.round(3), hi.round(3), [o.name for o, _ in L])
    for o, C in L:
        put(o, place(co(o), lo, hi)); gl = any(s in (o.name + "".join(m.name for m in o.data.materials if m)).lower() for s in ("glass", "flame", "candle")); add(o, GLOW if gl else mat, (1.0, 0.52, 0.18) if gl else None, only=only, bone=bone); VC[o.name] = C * bright
palm = Vector(armc(0.93)); palmL = np.array(palm)
if who == "worker":
    trousers(0.022, LINEN, (0.095, 0.083, 0.070)); boots(0.33, 0.017, HIDE, (0.060, 0.040, 0.027), (0.13, 0.21, 0.285)); gloves(0.0065, HIDE, (0.105, 0.066, 0.040)); wrist(0.052, 0.019, FLEECE, (0.29, 0.235, 0.17), fur=0.006)
    P, N = front(0.052, Z(1.34), hem + .006, 0.004, 18); add(sk(ribbon(P, N, 0.085, 0.007)), LINEN, tuple(v * .92 for v in CC), 0.16); buttons(0.078, [Z(z) for z in (1.30, 1.21, 1.12)]); buttons(-0.055, [Z(z) for z in (1.30, 1.21, 1.12)])
    pts = [(-.045, -.16, -.17), (-.085, -.12, -.10), (-.115, -.05, -.035), (-.10, .035, .01), (-.055, .085, .03), (0, .10, .035), (.055, .085, .03), (.10, .035, .01), (.115, -.05, -.035), (.085, -.12, -.10), (.045, -.16, -.17)]; Q = []
    for i in range(len(pts) - 1):
        for f in (0, .5): Q.append(V(*pts[i]).lerp(V(*pts[i + 1]), f))
    Q.append(V(*pts[-1])); Q = [snap(tc, q + V(0, 0, NECK), 0.013)[0] for q in Q]; add(tube(Q, lambda i: 0.030 * (0.55 + 0.5 * math.sin(math.pi * i / (len(Q) - 1)) ** .5), 1.75, 12, False), FLEECE, (0.30, 0.245, 0.18), 0.2, bone="chest+", fur=0.008)
    scarf([(NECK + 0.004, 0.0), (NECK + 0.036, 2.2)], 0.027, (0.077, 0.083), KNIT, (0.115, 0.095, 0.072), [])
    BP, BN = belt(Z(1.005), 0.046, (0.075, 0.042, 0.024)); pouch(BP, BN, 7, (0.095, 0.045, 0.115), (0.11, 0.068, 0.038), 0.05); pouch(BP, BN, 37, (0.105, 0.05, 0.10), (0.095, 0.06, 0.036), 0.045); pouch(BP, BN, 31, (0.08, 0.045, 0.13), (0.10, 0.085, 0.055), 0.055, mat=LINEN)
    add(sk(cyl(BP[11] + BN[11] * .02 + V(0, 0, -.20), BP[11] + BN[11] * .02 + V(0, 0, .015), 0.011, 8)), WOOD, (0.20, 0.13, 0.075)); add(sk(pad(BP[11] + BN[11] * .02 + V(0, 0, .02), (0.095, 0.026, 0.03), (1, 0, 0), .2, lv=0)), METAL, (0.10, 0.10, 0.105))
    crown(ez + 0.030, 0.030, 0.017, HIDE, (0.085, 0.055, 0.035)); add(pad((0, hyf - 0.012, ez + 0.066), (0.150, 0.034, 0.060), (0, -1, 0.18), 0.6), FLEECE, (0.27, 0.215, 0.155), 0.2, bone="head", fur=0.007)
    for x in (1, -1): add(pad((x * (hx + 0.013), hyc - 0.004, ez - 0.012), (0.105, 0.030, 0.155), (x, -0.12, 0), 0.6), FLEECE, (0.26, 0.205, 0.15), 0.2, bone="head", fur=0.007); add(cyl((x * (hx + .012), hyc - .03, ez - .085), (x * (hx - .004), hyc - .04, ez - .15), 0.0035, 6), HIDE, (0.05, 0.035, 0.025), bone="head")
    add(tube([V(math.sin(a_) * (hx + .012), hyc - math.cos(a_) * (hr + .010), ez + .045) for a_ in [math.pi * (.42 + 1.16 * i / 14) for i in range(15)]], 0.024, .8, 10, False), FLEECE, (0.26, 0.205, 0.15), 0.2, bone="head", fur=0.007); add(pad((0, hyb + 0.010, ez - 0.005), (0.128, 0.032, 0.125), (0, 1, 0.1), 0.6), FLEECE, (0.26, 0.205, 0.15), 0.2, bone="head", fur=0.007); goggles(ez + 0.098, hyf + 0.006)
    yb = tc.ray_cast(V(0, 1, Z(1.22)), V(0, -1, 0))[0].y; m = V(0, yb + 0.080, Z(1.225)); PC = (0.105, 0.092, 0.058)
    add(pad(m, (0.300, 0.165, 0.375), (0, 1, 0), 0.5, 0.5), LINEN, PC, 0.18, 5, "chest", n=700); add(pad(m + V(0, 0.030, 0.150), (0.312, 0.175, 0.14), (0, 1, 0), 0.55), LINEN, tuple(v * .82 for v in PC), 0.18, 5, "chest", n=420); add(pad(m + V(0, 0.095, -0.085), (0.185, 0.07, 0.165), (0, 1, 0), 0.5, .6), LINEN, PC, 0.18, 5, "chest", n=320)
    for x in (1, -1): add(pad(m + V(x * .165, 0.0, -0.07), (0.115, 0.065, 0.175), (x, 0, 0), 0.5, .6), LINEN, tuple(v * .9 for v in PC), 0.18, 5, "chest", n=260); add(pad(m + V(x * .07, 0.122, 0.055), (0.022, 0.012, 0.22), (0, 1, 0), .3, lv=1), HIDE, (0.07, 0.042, 0.024), only=5, bone="chest"); add(pad(m + V(x * .07, 0.130, 0.02), (0.032, 0.010, 0.032), (0, 1, 0), .3, lv=0), METAL, (0.36, 0.24, 0.1), only=5, bone="chest")
    add(cyl(m + V(-.175, .005, .235), m + V(.175, .005, .235), 0.058, 18), WOOL, (0.12, 0.115, 0.115), 0.2, 5, "chest"); [add(tube([m + V(x, .005 + math.cos(TAU * i / 14) * .061, .235 + math.sin(TAU * i / 14) * .061) for i in range(14)], .006, 1.6, 6, up=V(1, 0, 0)), HIDE, (0.06, 0.038, 0.024), only=5, bone="chest") for x in (-.10, .10)]
    for x in (1, -1): P, N = over(tc, x * .115, x * .10, Z(1.08), Z(1.10), 0.006); add(ribbon(P, N, 0.042, 0.007), HIDE, (0.075, 0.045, 0.027), only=5)
    prop("Lantern_01", 1500, METAL, 1, "item", lambda a, lo, hi: (a - np.array([(lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, hi[2]])) * 0.92 + palmL - [0, 0, 0.0], 1.5)
    prop("rusted_spade_01", 1100, METAL, 2, "tool", lambda a, lo, hi: (a - np.array([(lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, lo[2]])), 1.2)
elif FEM:
    boots(0.31, 0.014, HIDE, (0.045, 0.029, 0.021), (0.14, 0.22)); gloves(0.0055, HIDE, (0.070, 0.040, 0.026)); wrist(0.045, 0.014, HIDE, (0.09, 0.052, 0.032))
    j_ = smooth(dup(body), 6); fat(j_, lambda a, n: swell(a, n) + 0.009); r2 = []
    for i in range(6): f = i / 5; z = Z(1.10) + (Z(0.66) - Z(1.10)) * f; r2.append([z, 0, by + .004, .176 + .062 * f, .152 + .058 * f])
    j_ = join(j_, loft([[Z(1.13), 0, by, .13, .11]] + r2)); j_ = remesh(j_, 0.0085); smooth(j_, 8); folds(j_, 0.0075, (Z(.98), Z(.6))); smooth(j_, 2, .35); hemcut(j_, Z(.70), lambda a: np.where(limb(a) > 0, limb(a) < 0.60, (a[:, 2] > Z(.70)) & (a[:, 2] < NECK + .006))); tc = bvh(dup(j_)); dec(j_, 3900); mod(j_, "SOLIDIFY", thickness=.011, offset=-1); apply(j_); JC = (0.125, 0.062, 0.034); add(sk(j_), HIDE, JC, 0.2)
    P, N = front(0.045, Z(1.36), Z(.705), 0.004, 18); add(sk(ribbon(P, N, 0.08, 0.007)), HIDE, tuple(v * .85 for v in JC), 0.18); buttons(0.070, [Z(z) for z in (1.29, 1.20, 1.11)]); buttons(-0.05, [Z(z) for z in (1.29, 1.20, 1.11)])
    pts = [(-.04, -.16, -.17), (-.085, -.12, -.09), (-.105, -.04, -.03), (-.09, .035, .01), (0, .09, .03), (.09, .035, .01), (.105, -.04, -.03), (.085, -.12, -.09), (.04, -.16, -.17)]; Q = [snap(tc, V(*pts[i]).lerp(V(*pts[i + 1]), f) + V(0, 0, NECK), .010)[0] for i in range(len(pts) - 1) for f in (0, .5)]; add(tube(Q, lambda i: 0.020 * (0.6 + 0.5 * math.sin(math.pi * i / (len(Q) - 1)) ** .5), 2.3, 12, False), HIDE, tuple(v * .75 for v in JC), 0.2, bone="chest+")
    scarf([(NECK + 0.002, 0.4), (NECK + 0.034, 2.4), (NECK - 0.026, 4.0)], 0.029, (0.080, 0.088), KNIT, (0.185, 0.150, 0.110), [])
    BP, BN = belt(Z(1.02), 0.042, (0.050, 0.028, 0.017)); pouch(BP, BN, 5, (0.07, 0.035, 0.09), (0.075, 0.042, 0.024), 0.045); pouch(BP, BN, 39, (0.08, 0.04, 0.10), (0.08, 0.046, 0.026), 0.045)
    for i, l in ((2, .15), (3, .12), (42, .17), (35, .19)): p = BP[i] + BN[i] * .016; add(sk(cyl(p + V(0, 0, .02), p + V(0, 0, -l), 0.0062, 8)), METAL, (0.48, 0.32, 0.12)); add(sk(pad(p + V(0, 0, -l), (0.030, 0.012, 0.028), BN[i], .3, lv=0)), METAL, (0.45, 0.30, 0.12))
    for x, z in ((.095, 1.235), (-.085, 1.06)): h = tc.ray_cast(V(x, -1, Z(z)), V(0, 1, 0)); add(sk(cyl(h[0] + h[1] * .002, h[0] + h[1] * .014, .029, 20)), METAL, (0.48, 0.32, 0.12)); add(sk(cyl(h[0] + h[1] * .012, h[0] + h[1] * .0155, .0235, 18)), SACK, (0.75, 0.72, 0.62))
    crown(ez + 0.040, 0.034, 0.015, KNIT, (0.135, 0.108, 0.080), 0.005, 1100); add(tube([V(math.sin(TAU * i / 34) * (hx + .013), hyc - math.cos(TAU * i / 34) * (hr + .012), ez + .056 - .012 * math.cos(TAU * i / 34 + math.pi)) for i in range(34)], .017, .8, 10), KNIT, (0.12, 0.095, 0.070), 0.2, bone="head"); goggles(ez + 0.090, hyf - 0.006, only=0, off=.016)
    P, N = over(tc, -.12, -.12, Z(1.03), Z(1.03), 0.008, xm=.105); add(ribbon(P, N, 0.034, 0.006), HIDE, (0.055, 0.031, 0.019), only=5); i = 33; p = BP[i] + BN[i] * .055 + V(0, 0.03, -.10); add(sk(pad(p, (0.225, 0.085, 0.185), BN[i], .35, .4)), HIDE, (0.095, 0.052, 0.029), 0.2, 5, n=520); add(sk(pad(p + BN[i] * .012 + V(0, 0, .045), (0.235, 0.092, 0.115), BN[i], .4)), HIDE, (0.075, 0.042, 0.024), 0.2, 5, n=360); add(sk(pad(p + BN[i] * .062 + V(0, 0, -.01), (0.03, 0.01, 0.034), BN[i], .3, lv=0)), METAL, (0.42, 0.28, 0.1), only=5)
    q = palm; add(cyl(q + V(0, .16, -.02), q + V(0, -.17, .03), .027, 16), SACK, (0.055, 0.105, 0.27), 0.1, 1, "item"); add(cyl(q + V(0, .165, -.0205), q + V(0, -.175, .0305), .012, 10), SACK, (0.5, 0.47, 0.4), 0.1, 1, "item"); add(tube([q + V(math.cos(TAU * i / 12) * .029, -.05, .012 + math.sin(TAU * i / 12) * .029) for i in range(12)], .004, 1.6, 6, up=V(0, 1, 0)), HIDE, (0.09, 0.05, 0.03), only=1, bone="item")
else:
    trousers(0.030, LINEN, (0.085, 0.074, 0.062), 0.25, 1900); boots(0.31, 0.024, HIDE, (0.070, 0.047, 0.032), (0.13, 0.21, 0.28)); gloves(0.010, KNIT, (0.10, 0.085, 0.066)); wrist(0.066, 0.020, WOOL, tuple(v * .9 for v in CC))
    P, N = front(0.06, Z(1.32), hem + .006, 0.004, 16); add(sk(ribbon(P, N, 0.055, 0.005)), WOOL, tuple(v * .85 for v in CC), 0.16); buttons(0.075, [Z(z) for z in (1.27, 1.15)], .011, (0.10, 0.065, 0.04))
    scarf([(NECK - 0.012, 0.3), (NECK + 0.012, 2.6)], 0.026, (0.070, 0.074), KNIT, (0.175, 0.140, 0.098), [(-.06, .19), (.02, .15)])
    P, N = around(tc, Z(0.99), 0.008); [add(sk(tube([p + V(0, 0, dz_) for p in P], .0062, 1, 7)), SACK, (0.24, 0.185, 0.115)) for dz_ in (0, .012)]; k_ = P[1]; add(sk(pad(k_ + V(0, -.012, .006), (.032, .024, .030), (0, -1, 0), .7)), SACK, (0.24, 0.185, 0.115)); [add(sk(cyl(k_ + V(0, -.012, 0), k_ + V(x, -.020, -l), .0055, 7)), SACK, (0.23, 0.175, 0.11)) for x, l in ((.018, .105), (-.014, .085))]
    crown(ez + 0.020, 0.040, 0.014, KNIT, (0.150, 0.118, 0.082), 0.005, 1000); add(tube([V(math.sin(TAU * i / 32) * (hx + .012), hyc - math.cos(TAU * i / 32) * (hr + .011), ez + .034 - .008 * math.cos(TAU * i / 32 + math.pi)) for i in range(32)], .0175, .75, 10), KNIT, (0.13, 0.10, 0.070), 0.2, bone="head"); add(pad((0, hyc, top + .058), (.060, .060, .058), (0, -1, 0), 1.0), FLEECE, (0.185, 0.148, 0.105), 0.2, bone="head", fur=.005)
    P, N = over(tc, .085, -.06, Z(1.0), Z(0.98), 0.006, xm=-.062); add(ribbon(P, N, 0.024, 0.005), LINEN, (0.10, 0.082, 0.055), only=5); h = tc.ray_cast(V(-.03, 1, Z(.92)), V(0, -1, 0))[0]; add(sk(pad(h + V(-.02, .030, 0), (.155, .062, .150), (0, 1, 0), .5, .5)), LINEN, (0.105, 0.085, 0.056), 0.2, 5, n=420); add(sk(pad(h + V(-.02, .042, .035), (.160, .062, .085), (0, 1, 0), .5)), LINEN, (0.09, 0.072, 0.048), 0.2, 5, n=260)
    prop("wooden_bucket_01", 1200, METAL, 1, "item", lambda a, lo, hi: (a - np.array([(lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, hi[2]])) * 0.52 + palmL, 0.9)
