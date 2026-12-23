# Skin weights, shading, animation and export. Runs inside people.py
def skirtw(a, w): # cloth below the belt swings with four panels instead of splitting between the legs
    t = limb(a); k = np.where(t > 0, 0, ss(Z(0.99), Z(0.80), a[:, 2])); x = ss(-0.11 * S, 0.11 * S, a[:, 0]); y = ss(-0.10 * S, 0.10 * S, a[:, 1] - J["pelvis"].y); out_ = w.copy(); low = a[:, 2] < Z(0.99)
    base = w.copy(); lg = [B[n] for n in ORDER[10:16]]; base[:, B["pelvis"]] += base[:, lg].sum(1) * low; base[np.ix_(low, lg)] = 0; out_ = base * (1 - k)[:, None]
    for n, v in (("sk.FL", x * (1 - y)), ("sk.FR", (1 - x) * (1 - y)), ("sk.BL", x * y), ("sk.BR", (1 - x) * y)): out_[:, B[n]] += k * v
    return out_ / out_.sum(1, keepdims=True)
def bind(p, a):
    b = p["bone"]
    if b in B: w = np.zeros((len(a), len(ORDER)), np.float32); w[:, B[b]] = 1; return w
    w = weigh(a); far = limb(a) < 0; arms_ = [B[n] for n in ORDER[4:10]]; k = (far * np.where(a[:, 2] < Z(1.24), 1.0, 0.0))[:, None]; w[:, arms_] *= 1 - k; w[:, arms_[1:3] + arms_[4:6]] *= (1 - far * 1.0)[:, None]; w[:, B["chest"]] += 1e-4; w /= w.sum(1, keepdims=True)
    if b == "head*": k = ss(NECK - 0.03 * S, NECK + 0.03 * S, a[:, 2]); w *= (1 - k)[:, None]; w[:, B["head"]] += k
    if b == "chest+": h = w[:, B["head"]].copy(); w[:] = w * 0.25; w[:, B["chest"]] += 0.60; w[:, B["head"]] += 0.15; w /= w.sum(1, keepdims=True)
    if p["o"].get("skirt"): w = skirtw(a, w)
    return w
bpy.context.view_layer.update(); solid = [p for p in parts if p["only"] in (0, 3, 4, 5)]; VS = []; FS = []; k = 0
for p in solid: a = co(p["o"]); VS += [tuple(v) for v in a]; FS += [tuple(k + i for i in f.vertices) for f in p["o"].data.polygons]; k += len(a)
bt = BVHTree.FromPolygons(VS, FS); rays = []
while len(rays) < 28:
    v = Vector(np.random.normal(size=3)); rays.append(v.normalized())
def ao(a, n):
    r = np.ones(len(a), np.float32)
    for i in range(len(a)):
        m = Vector(n[i]); q = Vector(a[i]) + m * 0.004; hit = tot = 0.0
        for d in rays:
            k = d.dot(m); d = d if k > 0 else -d; k = abs(k); h = bt.ray_cast(q, d, 0.22 * S); tot += k
            if h[0]: hit += k * (1 - h[3] / (0.22 * S)) ** 0.7
        r[i] = 1 - hit / max(tot, 1e-6)
    return r
TARGET = {"worker": 21000, "engineer": 19000, "child": 15000}[who]; tot = sum(tris(p["o"]) for p in parts)
for p in parts: # spend the budget where it shows: faces and the big garments first
    t = tris(p["o"]); r = TARGET / tot
    if r < 1 and t > 60 and not p["o"].get("paint") and not p["o"].get("vc"): dec(p["o"], max(40, int(t * r * (1.0 if t > 1500 else .92))))
def pack(lod):
    out_ = {k: [] for k in ("p", "n", "c", "m", "b", "w", "i")}; base = 0
    for p in parts:
        o = p["o"]; C = VC.get(o.name); a0 = co(o); w0 = None
        if lod:
            q = dup(o); t = tris(o); dec(q, max(10, int(t * 0.13)) if t > 40 else t); mp = KDTree(len(a0)); [mp.insert(v, i) for i, v in enumerate(a0)]; mp.balance(); ix = [mp.find(v)[1] for v in co(q)]; o = q
        a = co(o); n = normals(o); w = bind(p, a); idx = np.argsort(-w, 1)[:, :4]; ww = np.take_along_axis(w, idx, 1); ww /= ww.sum(1, keepdims=True)
        if C is not None: col = C[ix] if lod else C
        elif p["o"].get("paint"): col = np.array([paint(v) for v in a])
        elif p["mat"] == EYE and p["col"] is None:
            m = a.mean(0); r = np.linalg.norm(a - m, axis=1).max(); f = np.linalg.norm((a - m)[:, [0, 2]], axis=1) / r; front_ = a[:, 1] < m[1]; col = np.where((front_ & (f < .24))[:, None], [.01, .01, .012], np.where((front_ & (f < .52))[:, None], [.12, .17, .2], [.55, .52, .5]))
        else: col = np.array([[v * (1 + p["var"] * (noise.noise(Vector(q) * 6 / S) + .5 * noise.noise(Vector(q) * 25 / S))) for v in p["col"]] for q in a])
        occ = ao(a, n) if p["only"] not in (1, 2) else np.full(len(a), 0.9, np.float32); o.data.calc_loop_triangles(); tri = np.array([t.vertices[:] for t in o.data.loop_triangles], np.int32)
        G_ = lambda v: np.stack([v[:, 0], v[:, 2], -v[:, 1]], 1); out_["p"].append(G_(a)); out_["n"].append(G_(n)); out_["c"].append(np.concatenate([np.clip(col, 0, 1), occ[:, None]], 1)); out_["m"].append(np.tile([[p["mat"], p["only"]]], (len(a), 1))); out_["b"].append(idx); out_["w"].append(ww); out_["i"].append(tri + base); base += len(a)
        if lod: bpy.data.objects.remove(o)
    r = {k: np.concatenate(v) for k, v in out_.items()}; print("LOD", lod, "verts", len(r["p"]), "tris", len(r["i"])); return r
# ---- animation: 22 bones, world rotation plus joint position per frame
eye3 = np.eye(3); A3 = lambda v: np.array(v, float)
def RX(a): c_, s_ = math.cos(a), math.sin(a); return np.array([[1, 0, 0], [0, c_, -s_], [0, s_, c_]])
def RY(a): c_, s_ = math.cos(a), math.sin(a); return np.array([[c_, 0, s_], [0, 1, 0], [-s_, 0, c_]])
def RZ(a): c_, s_ = math.cos(a), math.sin(a); return np.array([[c_, -s_, 0], [s_, c_, 0], [0, 0, 1]])
rest = {n: A3(R0[n]) for n in ORDER}; unit = lambda v: v / max(1e-9, np.linalg.norm(v))
def frame(d, pole): d = unit(d); s_ = unit(np.cross(d, pole)); return np.stack([d, s_, np.cross(d, s_)], 1)
def aim(d0, p0, d1, p1): return frame(d1, p1) @ frame(d0, p0).T
def ik(a, t, l1, l2, pole): # -> mid joint, reached end
    d = t - a; n = np.linalg.norm(d); n = min(max(n, abs(l1 - l2) + .01), l1 + l2 - .002); u = unit(d); c_ = (l1 * l1 + n * n - l2 * l2) / (2 * l1 * n); q = unit(pole - u * pole.dot(u)); return a + u * l1 * c_ + q * l1 * math.sqrt(max(0, 1 - c_ * c_)), a + u * n
ankle = rest["foot.L"][2]; LEG = rest["thigh.L"][2] - ankle; PALM = A3(palm) - rest["hand.L"]
class Pose:
    def __init__(s, dz=0.0, dx=0.0, dy=0.0, lean=0.0, hip=0.0, twist=0.0, roll=0.0, nod=0.0, look=0.0):
        s.R = {}; s.P = {}; s.R["pelvis"] = RZ(hip) @ RY(roll) @ RX(lean * .35); s.P["pelvis"] = rest["pelvis"] + A3([dx, dy, dz]); s.R["spine"] = RZ((hip + twist) * .4) @ RY(-roll * .3) @ RX(lean * .75); s.kid("spine", "pelvis"); s.R["chest"] = RZ(twist) @ RY(-roll * .4) @ RX(lean * 1.1); s.kid("chest", "spine"); s.R["head"] = RZ(twist * .25 + look) @ RX(lean * .30 + nod); s.kid("head", "chest")
        for e in "LR": s.kid("arm." + e, "chest"); s.kid("thigh." + e, "pelvis")
    def kid(s, n, p): s.P[n] = s.P[p] + s.R[p] @ (rest[n] - rest[p])
    def leg(s, e, f, pitch, out_=0.12): # f: ankle target
        x = 1 if e == "L" else -1; a = s.P["thigh." + e]; l1 = np.linalg.norm(rest["shin." + e] - rest["thigh." + e]); l2 = np.linalg.norm(rest["foot." + e] - rest["shin." + e]); pole = A3([x * out_, -1, 0.0]); m, t = ik(a, f, l1, l2, pole); p0 = A3([0, -1, 0.0])
        s.R["thigh." + e] = aim(rest["shin." + e] - rest["thigh." + e], p0, m - a, pole); s.P["shin." + e] = m; s.R["shin." + e] = aim(rest["foot." + e] - rest["shin." + e], p0, t - m, pole); s.P["foot." + e] = t; s.R["foot." + e] = RZ(x * out_ * .8) @ RX(pitch)
    def armfk(s, e, swing, out_, bend, turn=0.0): # swing forward, out from the side, elbow bend
        x = 1 if e == "L" else -1; r = s.R["chest"] @ RX(-swing) @ RY(-x * out_); s.R["arm." + e] = r; s.kid("fore." + e, "arm." + e); s.R["fore." + e] = r @ RZ(-x * turn) @ RX(-bend); s.kid("hand." + e, "fore." + e); s.R["hand." + e] = s.R["fore." + e] @ RX(-bend * .12)
    def armik(s, e, palm_, pole, grip=None):
        x = 1 if e == "L" else -1; a = s.P["arm." + e]; fl = A3([x, 1, 1]) if False else A3([x, 1, 1]); q = lambda n: rest[n + "." + e]; l1 = np.linalg.norm(q("fore") - q("arm")); l2 = np.linalg.norm(q("hand") - q("fore")) + np.linalg.norm(PALM); m, t = ik(a, palm_, l1, l2, unit(A3(pole))); p0 = A3([x * .25, 1, -.1]); s.R["arm." + e] = aim(q("fore") - q("arm"), p0, m - a, A3(pole)); s.P["fore." + e] = m; s.R["fore." + e] = aim(q("hand") - q("fore"), p0, t - m, A3(pole)); s.kid("hand." + e, "fore." + e); s.R["hand." + e] = s.R["fore." + e]
    def done(s, item=(0, 0)):
        for e in "LR":
            d = s.R["thigh." + e] @ A3([0, 0, -1]); fw = math.atan2(-d[1], -d[2]); s.R["sk.F" + e] = s.R["pelvis"] @ RX(-max(0.02, fw * 1.06)); s.R["sk.B" + e] = s.R["pelvis"] @ RX(max(0.02, -fw * .92)); s.kid("sk.F" + e, "pelvis"); s.kid("sk.B" + e, "pelvis")
        pm = s.P["hand.L"] + s.R["hand.L"] @ PALM; s.R["item"] = RY(item[0]) @ RX(item[1]); s.P["item"] = pm - s.R["item"] @ PALM
        if "tool" not in s.R: s.R["tool"] = eye3; s.P["tool"] = A3([0, 0, -5])
        return s
STR = 1.36 * {"worker": 1.0, "engineer": .95, "child": .70}[who]
def foot(p, A, lift): # one leg over one stride. returns forward, height of the ankle, pitch. The sole never slides.
    p %= 1.0; b_f, b_z = 0.115 * S, ankle * .82; g = lambda q: A * (0.29 - q)
    def st(q):
        e = 0.95 * ss(.36, .62, q); up = -0.32 * (1 - ss(0.0, .09, q)); f = g(q) + b_f; return f - b_f * math.cos(e) + b_z * math.sin(e), ankle + b_f * math.sin(e) - b_z * (1 - math.cos(e)) + 0.03 * S * (up / -.32) * .6, e + up
    if p < .62: return st(p)
    q = (p - .62) / .38; a, b = st(.62), st(0.0); s_ = q * q * (3 - 2 * q); return a[0] + (b[0] - a[0]) * (s_ * .75 + q * .25), a[1] + (b[1] - a[1]) * q + lift * math.sin(math.pi * q ** .8), a[2] + (b[2] - a[2]) * ss(0, .75, q)
def walk(p, storm=0.0, haul=0.0):
    A = STR; w = TAU * p; cs, sn = math.cos(w), math.sin(w); lean = .07 + .26 * storm + .34 * haul; P_ = Pose(dz=-.030 * S - .030 * S * (storm + haul) - .017 * S * math.cos(2 * w + .3), dx=.020 * S * sn, lean=lean, hip=-.11 * cs, twist=.10 * cs, roll=.045 * sn, nod=.02 * math.cos(2 * w) - .12 * haul + .16 * storm, look=.05 * sn)
    for e, q in (("L", p), ("R", p + .5)): f, z, r = foot(q, A, (.055 + .03 * storm) * S); P_.leg(e, A3([(1 if e == "L" else -1) * (abs(rest["foot.L"][0]) * .62 + .02 * S * (storm + haul)), J["pelvis"].y - f, z]), r)
    if haul: [P_.armik(e, P_.P["chest"] + P_.R["chest"] @ A3([x * .07, -.24 - .02 * cs * x, .06]), (x * .9, .5, -.8)) for e, x in (("L", 1), ("R", -1))]
    else:
        P_.armfk("L", -.40 * cs * (1 - .55 * storm) + .06, -.17 + .05 * storm, .32 + .16 * max(0, -cs)); P_.armfk("R", .40 * cs * (1 - .55 * storm) + .06, -.17, .32 + .16 * max(0, cs))
        if storm: hd_ = P_.P["head"] + P_.R["head"] @ A3([-.05, -.20, .12]) * S; P_.armik("R", hd_, (-1, .1, -.45))
    return P_.done((.05 * sn, .12 * cs))
def cat(K, p): # periodic Catmull-Rom through (time, vector) keys
    n = len(K); i = max(j for j in range(n) if K[j][0] <= p % 1.0 + 1e-9); t0 = K[i][0]; t1 = K[(i + 1) % n][0] + (1 if i == n - 1 else 0); f = (p % 1.0 - t0) / (t1 - t0); a, b, c_, d = [A3(K[(i + j) % n][1]) for j in (-1, 0, 1, 2)]; f = f * f * (3 - 2 * f) * .6 + f * .4; return b + .5 * f * (c_ - a + f * (2 * a - 5 * b + 4 * c_ - d + f * (3 * (b - c_) + d - a)))
def shovel(p):
    tip = cat([(0, (.02, .78, .16)), (.16, (.0, .98, .03)), (.28, (0, 1.06, .06)), (.45, (.02, .86, .46)), (.60, (.50, .80, .98)), (.70, (.62, .72, .92)), (.86, (.22, .74, .50))], p); topk = cat([(0, (-.13, .06, .92)), (.16, (-.12, .28, .70)), (.28, (-.12, .30, .58)), (.45, (-.14, .02, .74)), (.60, (-.16, .10, .86)), (.70, (-.12, .06, .90)), (.86, (-.14, .0, .96))], p); b = cat([(0, (.34, -.10, .05)), (.16, (.58, -.12, .14)), (.28, (.62, -.10, .16)), (.45, (.40, .0, .09)), (.60, (.16, .50, .04)), (.70, (.15, .60, .04)), (.86, (.24, .18, .04))], p)
    P_ = Pose(dz=-(.05 + b[2]), dy=-.05, dx=-.02 + .05 * b[1], lean=b[0], hip=b[1] * .35, twist=b[1], nod=-.05); P_.leg("L", A3([.15, J["pelvis"].y - .24, ankle]), 0, .25); P_.leg("R", A3([-.17, J["pelvis"].y + .22, ankle + .02]), .22, .35); y0 = J["pelvis"].y; t = A3([tip[0], y0 - tip[1], tip[2]]); h = A3([topk[0], y0 - topk[1], topk[2]]); d = unit(h - t); h = t + d * 1.06; P_.R["tool"] = frame(d, A3([.15, -1, 0])) @ frame(A3([0, 0, 1]), A3([0, -1, 0])).T; P_.P["tool"] = t
    P_.armik("R", h, (-.8, .7, -.2)); P_.armik("L", t + d * .56, (.9, .5, -.5)); return P_.done()
def warm(p):
    w = TAU * p; sh_ = .004 * math.sin(w * 24) * max(0, math.sin(w * 2)); P_ = Pose(dz=-.022 * S, dx=.022 * S * math.sin(w), lean=.10 + .03 * math.sin(w * 2), hip=.05 * math.sin(w), twist=.05 * math.sin(w + 1), roll=.03 * math.sin(w), nod=.10 + .06 * math.sin(w * 2 + 1), look=.12 * math.sin(w + 2)); y0 = J["pelvis"].y
    st = max(0, math.sin(w * 2 + .5)) ** 3 * .05 * S; P_.leg("L", A3([.115 * S, y0 - .03 * S, ankle + st]), st * 2, .2); P_.leg("R", A3([-.12 * S, y0 + .04 * S, ankle]), 0, .25); rub = ss(.55, .62, p) * (1 - ss(.86, .94, p))
    for e, x in (("L", 1), ("R", -1)): o = A3([x * (.13 - .095 * rub), -.42 - .02 * math.sin(w * 3 + x), -.10 + .02 * math.sin(w * 2 + x * 1.3) + rub * (.02 * math.sin(w * 14) * x + .03)]) * S; o[0] += sh_; P_.armik(e, P_.P["chest"] + o, (x * .8, .6, -.9))
    return P_.done()
def stand(p):
    w = TAU * p; ch = ss(.18, .26, p) * (1 - ss(.44, .52, p)); lk = .55 * (ss(.05, .12, p) - ss(.30, .38, p)) - .5 * (ss(.58, .66, p) - ss(.84, .92, p)); P_ = Pose(dz=-.012 * S, dx=.028 * S * math.sin(w), lean=.03 + .012 * math.sin(w * 6), hip=.06 * math.sin(w), twist=lk * .22, roll=.035 * math.sin(w), nod=.04 + .05 * math.sin(w * 3), look=lk); y0 = J["pelvis"].y; P_.leg("L", A3([.105 * S, y0 - .05 * S, ankle]), 0, .3); P_.leg("R", A3([-.11 * S, y0 + .02 * S, ankle]), 0, .35)
    P_.armfk("L", .10 + .02 * math.sin(w * 6), -.16, .42); P_.armfk("R", .04 + .02 * math.sin(w * 6), -.15, .30); a_ = P_.P["hand.R"] + P_.R["hand.R"] @ (PALM * [-1, 1, 1]); q = P_.P["chest"] + P_.R["chest"] @ (A3([-.06, -.24, -.02]) * S)
    if ch > 0: P_.armik("R", a_ * (1 - ch) + q * ch + A3([0, -.05 * math.sin(math.pi * ch), 0]), (-.8, .8, -.7))
    return P_.done((.02 * math.sin(w * 3), .02))
CLIPS = [("walk", 32, lambda p: walk(p)), ("shovel", 48, shovel), ("warm", 128, warm), ("haul", 32, lambda p: walk(p, 0, 1)), ("stand", 160, stand), ("storm", 32, lambda p: walk(p, 1))]; CV = np.array([[1, 0, 0], [0, 0, 1], [0, -1, 0]], float)
rows = []; clips = {}
for n, f, fn in CLIPS:
    clips[n] = [len(rows), f]
    for i in range(f):
        P_ = fn(i / f); r = np.zeros((len(ORDER) * 3, 4), np.float32)
        for b_, j in B.items(): M = CV @ P_.R[b_] @ CV.T; t = CV @ (P_.P[b_] - P_.R[b_] @ rest[b_]); r[j * 3:j * 3 + 3, :3] = M; r[j * 3:j * 3 + 3, 3] = t
        rows.append(r)
AN = np.stack(rows); slip = []
for p in np.linspace(0.1, .34, 7): a_, b_ = foot(p, STR, .05), foot(p + .01, STR, .05); slip.append(abs((a_[0] - b_[0]) / .01 - STR))
print("ANIM frames", len(AN), clips, "sole slip per stride %.4f m" % max(slip))
def skin(r, f): Q = np.concatenate([r["p"], np.ones((len(r["p"]), 1))], 1); M = AN[f].reshape(len(ORDER), 3, 4); return np.einsum("vk,vkij,vj->vi", r["w"], M[r["b"]], Q)
hi = pack(0); lo = pack(1); os.makedirs(out, exist_ok=True); H_ = {"clips": clips, "bones": len(ORDER), "frames": len(AN), "eye": [float(eye[0]), float(eye[2]), float(-eye[1])], "mouth": [0.0, float(ez + lipz * hs), float(-hyf)]}
with open(out + "/" + who + ".bin", "wb") as f:
    for nm, r in (("hi", hi), ("lo", lo)):
        H_[nm] = {"v": len(r["p"]), "i": len(r["i"]) * 3}
        for k_, t in (("p", "f4"), ("n", "f4"), ("c", "f4"), ("m", "f4"), ("b", "u1"), ("w", "f4"), ("i", "i4")): f.write(r[k_].astype("<" + t).tobytes())
    f.write(AN.astype("<f4").tobytes())
json.dump(H_, open(out + "/" + who + ".json", "w"))
if prev: # contact sheet: rest views plus key poses
    for o in list(scn.collection.objects): bpy.data.objects.remove(o)
    GB = lambda v: np.stack([v[:, 0], -v[:, 2], v[:, 1]], 1); m_ = bpy.data.materials.new("m"); m_.use_nodes = True; nt = m_.node_tree; at = nt.nodes.new("ShaderNodeVertexColor"); at.layer_name = "Col"; nt.links.new(at.outputs[0], nt.nodes["Principled BSDF"].inputs["Base Color"]); nt.nodes["Principled BSDF"].inputs["Roughness"].default_value = .8
    show = [(None, 0), (None, .8), (None, math.pi), (clips["walk"][0] + 0, .9), (clips["walk"][0] + 9, 1.3), (clips["shovel"][0] + 12, 1.0), (clips["shovel"][0] + 29, .5), (clips["warm"][0] + 10, .7), (clips["stand"][0] + 56, .4), (clips["storm"][0] + 4, .9)]
    for i, (f, yaw) in enumerate(show):
        v = GB(hi["p"] if f is None else skin(hi, f)); keep_ = np.array([(o == 0 or o >= 3 or (o == 1 and f is None) or (o == 2 and f is not None and clips["shovel"][0] <= f < clips["warm"][0])) for o in hi["m"][:, 1]]); o = new("s%d" % i, v, [tuple(map(int, t)) for t in hi["i"] if keep_[t[0]]]); L_ = o.data.color_attributes.new("Col", "FLOAT_COLOR", "POINT"); q = np.ones((len(v), 4), np.float32); q[:, :3] = hi["c"][:, :3] * (.25 + .75 * hi["c"][:, 3:]) * 1.7; L_.data.foreach_set("color", q.ravel()); o.data.materials.append(m_); o.data.polygons.foreach_set("use_smooth", [True] * len(o.data.polygons)); o.rotation_euler.z = -yaw; o.location = ((i % 5) * 1.35 * max(S, .75), 0, -(i // 5) * 2.0 * max(S, .75))
    cd = bpy.data.cameras.new("c"); cam = bpy.data.objects.new("c", cd); scn.collection.objects.link(cam); cd.type = "ORTHO"; kS = max(S, .75); cd.ortho_scale = 6.9 * kS; cam.location = (2.7 * kS, -12, -.10 * kS); cam.rotation_euler = (math.pi / 2, 0, 0); scn.camera = cam
    for loc, e_, cl in (((4, -8, 6), 900, (1, .95, .88)), ((-6, -5, 3), 350, (.7, .82, 1)), ((3, 6, 5), 700, (.75, .85, 1))): l = bpy.data.lights.new("l", "AREA"); l.energy = e_; l.size = 3; l.color = cl; lo_ = bpy.data.objects.new("l", l); lo_.location = loc; lo_.rotation_euler = (V(2.7, 0, 0) - V(*loc)).to_track_quat("-Z", "Y").to_euler(); scn.collection.objects.link(lo_)
    w_ = bpy.data.worlds.new("w"); scn.world = w_; w_.use_nodes = True; w_.node_tree.nodes["Background"].inputs[0].default_value = (.16, .2, .26, 1); w_.node_tree.nodes["Background"].inputs[1].default_value = 1.0; scn.render.resolution_x = 1800; scn.render.resolution_y = 1040; scn.view_settings.view_transform = "Standard"; scn.render.filepath = prev
    for en in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
        try: scn.render.engine = en; break
        except TypeError: pass
    bpy.ops.render.render(write_still=True)
print("DONE", who)
