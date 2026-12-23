# Builds one person from a CC0 anatomical body plus separately modelled winter clothing, skins it, animates it and writes it for the game.
# blender -b --factory-startup -P people.py -- worker|engineer|child outdir [preview.png]
import bpy, bmesh, sys, json, math, os, random
import numpy as np
from mathutils import Vector, Matrix, noise
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree
who, out = sys.argv[sys.argv.index("--") + 1:][:2]; prev = (sys.argv[sys.argv.index("--") + 3:] + [None])[0]
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "tools").replace("\\", "/") + "/"; BLEND = ROOT + "body_models/human-base-meshes-bundle-v1.4.1/human_base_meshes_bundle.blend"; PH = ROOT + "polyhaven_download/models/"
FEM = who == "engineer"; KID = who == "child"; random.seed(5); np.random.seed(5)
WOOL, LINEN, HIDE, FLEECE, KNIT, SACK, WOOD, SKIN, METAL, GLOW, HAIR, EYE = range(12)
bpy.ops.wm.read_factory_settings(use_empty=True); scn = bpy.context.scene
sx = "female" if FEM else "male"; names = ["GEO-body_%s_realistic" % sx + e for e in ("", ".eye.L", ".eye.R")]
with bpy.data.libraries.load(BLEND) as (a, b): b.objects = [n for n in a.objects if n in names]
body, eL, eR = [bpy.data.objects[n] for n in names]
for o in (body, eL, eR): scn.collection.objects.link(o); print('OBJ', o.name, o.parent, [round(v, 3) for v in o.location], [round(v, 3) for v in o.matrix_parent_inverse.translation], [round(v,3) for v in o.matrix_basis.translation], [round(sum(q[i] for q in o.bound_box) / 8, 3) for i in range(3)])
bpy.context.view_layer.update()
V = lambda *a: Vector(a)
def co(o): n = len(o.data.vertices); a = np.empty(n * 3, np.float32); o.data.vertices.foreach_get("co", a); return a.reshape(n, 3)
def put(o, a): o.data.vertices.foreach_set("co", np.asarray(a, np.float32).ravel()); o.data.update()
def normals(o): n = len(o.data.vertices); a = np.empty(n * 3, np.float32); o.data.vertices.foreach_get("normal", a); return a.reshape(n, 3)
def new(name, vs, fs):
    m = bpy.data.meshes.new(name); m.from_pydata([tuple(v) for v in vs], [], fs); m.update(); o = bpy.data.objects.new(name, m); scn.collection.objects.link(o); return o
def act(o):
    for q in bpy.context.selected_objects: q.select_set(False)
    o.select_set(True); bpy.context.view_layer.objects.active = o
def apply(o):
    dg = bpy.context.evaluated_depsgraph_get(); m = bpy.data.meshes.new_from_object(o.evaluated_get(dg)); o.modifiers.clear(); o.data = m; return o
def mod(o, t, **k):
    m = o.modifiers.new(t, t)
    for a, v in k.items(): setattr(m, a, v)
    return o
def remesh(o, s): return apply(mod(o, "REMESH", mode="VOXEL", voxel_size=s))
def smooth(o, n, f=0.5): return apply(mod(o, "SMOOTH", iterations=n, factor=f))
def dup(o): q = o.copy(); q.data = o.data.copy(); scn.collection.objects.link(q); return q
def join(*os):
    act(os[0]); [o.select_set(True) for o in os]; bpy.ops.object.join(); return os[0]
def cut(o, keep): # keep(co array) -> mask of vertices that stay
    k = keep(co(o)); b = bmesh.new(); b.from_mesh(o.data); b.verts.ensure_lookup_table(); bmesh.ops.delete(b, geom=[v for v in b.verts if not k[v.index]], context="VERTS"); b.to_mesh(o.data); b.free(); return o
def hemcut(o, z, keep): # level the hem before cutting so it does not fray
    a = co(o); m = (np.abs(a[:, 2] - z) < 0.0085) & (limb(a) < 0); a[m, 2] = z + 1e-4; put(o, a); return cut(o, keep)
def tris(o): return sum(len(p.vertices) - 2 for p in o.data.polygons)
def dec(o, n): t = tris(o); return apply(mod(o, "DECIMATE", ratio=min(1.0, n / max(1, t)))) if t > n else o
def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
# ---- the body, standing on the floor, centred, face towards -Y
mw = body.matrix_world.copy(); EM = [mw @ Matrix.Translation(e.matrix_parent_inverse.translation + e.location) for e in (eL, eR)]; mods = [m for m in body.modifiers if m.type == "MULTIRES"]
for m in mods: m.levels = min(1, m.total_levels)
apply(body); body.data.transform(mw); body.matrix_world = Matrix()
for e, m in zip((eL, eR), EM): e.parent = None; e.data.transform(m); e.matrix_world = Matrix()
c = co(body); shift = np.array([(c[:, 0].min() + c[:, 0].max()) / 2, 0.02, c[:, 2].min()]); T = 1.74 if not FEM else 1.66; k = T / (c[:, 2].max() - c[:, 2].min())
for o in (body, eL, eR): put(o, (co(o) - shift) * k)
c = co(body); H = T
if KID: # a child's proportions, not a small adult's: big head, narrow frame, short limbs
    zneck = 1.47 / 1.74 * T
    def kid(a):
        z = a[:, 2]; h = ss(zneck - 0.05, zneck + 0.03, z)[:, None]; low = a * [0.56, 0.66, 0.60]; hd = (a - [0, 0, zneck]) * [0.86, 0.86, 0.84] + [0, 0, zneck * 0.60 + 0.012]; return low * (1 - h) + hd * h
    for o in (body, eL, eR): put(o, kid(co(o)))
    c = co(body); H = c[:, 2].max(); ez_ = co(eL).mean(0)[2]; xe = abs(co(eL).mean(0)[0]) # soften the features: short round face, small nose, full cheeks
    s_ = smooth(dup(body), 10); soft = co(s_); fz = ss(NK := zneck * 0.60 + 0.03, NK + 0.03, c[:, 2])[:, None]; keep_ = np.exp(-(((np.abs(c[:, 0]) - xe) / 0.022) ** 2 + ((c[:, 2] - ez_) / 0.014) ** 2))[:, None]; q = c * (1 - .72 * fz * (1 - keep_)) + soft * .72 * fz * (1 - keep_)
    dn = np.clip(ez_ - q[:, 2], 0, .2); q[:, 2] += dn * .16 * fz[:, 0]; ck = np.exp(-(((np.abs(q[:, 0]) - .042) / .024) ** 2 + ((q[:, 2] - ez_ + .042) / .024) ** 2)) * (q[:, 1] < -.03); q[:, 1] -= ck * .005; q[:, 0] += np.sign(q[:, 0]) * ck * .004; put(body, q); bpy.data.objects.remove(s_); c = co(body); H = c[:, 2].max()
S = 0.62 if KID else 1.0; Z = (lambda z: z / 1.74 * T * (0.60 if KID else 1.0)) # Z: heights quoted for a 1.74 m adult
NECK = Z(1.475); eye = (co(eL).mean(0) + co(eR).mean(0)) / 2; ex = abs(co(eL).mean(0)[0]); hs = 0.86 if KID else (0.96 if FEM else 1.0) # head scale
def ring(z, m=None): s = c[(abs(c[:, 2] - z) < 0.02 * max(S, .7)) & (m(c) if m else True)]; return (s.min(0) + s.max(0)) / 2
leg = lambda a: a[:, 0] > 0.004; armx = lambda a: a[:, 0] > 0.2 * S
hipc = ring(Z(0.80), lambda a: (a[:, 0] > 0.01) & (a[:, 0] < 0.24 * S)); J = {}
J["pelvis"] = V(0, ring(Z(0.98), lambda a: abs(a[:, 0]) < .2 * S)[1], Z(0.98)); J["spine"] = V(0, J["pelvis"].y, Z(1.10)); J["chest"] = V(0, J["pelvis"].y, Z(1.26)); J["head"] = V(0, 0.02 * S, NECK + 0.03 * S)
J["thigh"] = V(hipc[0] * .92, J["pelvis"].y, Z(0.93)); kn = ring(Z(0.50), leg); J["shin"] = V(kn[0], kn[1] + .005, Z(0.50)); an = ring(Z(0.10), leg); J["foot"] = V(an[0], an[1], Z(0.09))
hand = c[(c[:, 0] > c[:, 0].max() - 0.07 * S)].mean(0); sh = V(0.178 * S * (0.92 if FEM else 1.0), 0.03 * S, Z(1.405)); J["arm"] = sh
ax = Vector(hand) - sh; tt = (c - np.array(sh)) @ np.array(ax) / ax.length_squared; armv = (c[:, 0] > 0.17 * S) & (tt > 0.12) & (np.linalg.norm(c - np.array(sh) - tt[:, None] * np.array(ax), axis=1) < 0.10 * S)
def armc(t): s = c[armv & (abs(tt - t) < 0.03)]; return Vector(((s.min(0) + s.max(0)) / 2).tolist())
J["fore"] = armc(0.46); J["hand"] = armc(0.85); print("EYES", co(eL).mean(0).round(3), co(eR).mean(0).round(3)); print("JOINTS", {k: tuple(round(x, 3) for x in v) for k, v in J.items()}, "H", round(H, 3))
ORDER = ["pelvis", "spine", "chest", "head", "arm.L", "fore.L", "hand.L", "arm.R", "fore.R", "hand.R", "thigh.L", "shin.L", "foot.L", "thigh.R", "shin.R", "foot.R", "sk.FL", "sk.FR", "sk.BL", "sk.BR", "item", "tool"]; B = {n: i for i, n in enumerate(ORDER)}
def mir(v): return V(-v.x, v.y, v.z)
R0 = {n: J[n] for n in ("pelvis", "spine", "chest", "head")}
for n in ("arm", "fore", "hand", "thigh", "shin", "foot"): R0[n + ".L"] = J[n]; R0[n + ".R"] = mir(J[n])
for q, x, y in (("sk.FL", 1, -1), ("sk.FR", -1, -1), ("sk.BL", 1, 1), ("sk.BR", -1, 1)): R0[q] = V(x * J["thigh"].x, J["thigh"].y + y * 0.03, J["thigh"].z)
R0["item"] = J["hand"].copy(); R0["tool"] = V(0, 0, 0)
# ---- heat-diffused skin weights on the bare body; clothes borrow them
arm = bpy.data.objects.new("rig", bpy.data.armatures.new("rig")); scn.collection.objects.link(arm); act(arm); bpy.ops.object.mode_set(mode="EDIT"); eb = arm.data.edit_bones
TAIL = {"pelvis": "spine", "spine": "chest", "chest": "head", "arm": "fore", "fore": "hand", "thigh": "shin", "shin": "foot"}
for n in ORDER[:16]:
    b = eb.new(n); s = n.split("."); t = TAIL.get(s[0]); b.head = R0[n]
    b.tail = (R0[t + "." + s[1]] if len(s) > 1 else R0[t]) if t else (V(0, 0, H) if n == "head" else R0[n] + (V(0, -0.14 * S, -0.05 * S) if s[0] == "foot" else (R0["hand." + s[1]] - R0["fore." + s[1]]).normalized() * 0.12 * S))
bpy.ops.object.mode_set(mode="OBJECT"); bare = dup(body); apply(mod(bare, "DECIMATE", ratio=.3)); SC = 12.0; bare.data.transform(Matrix.Scale(SC, 4)); arm.data.transform(Matrix.Scale(SC, 4)); act(bare); arm.select_set(True); bpy.context.view_layer.objects.active = arm; bpy.ops.object.parent_set(type="ARMATURE_AUTO")
W = np.zeros((len(bare.data.vertices), len(ORDER)), np.float32); gi = {g.index: B[g.name] for g in bare.vertex_groups}
for v in bare.data.vertices:
    for g in v.groups: W[v.index, gi[g.group]] = g.weight
bad = W.sum(1) < 0.01; print("unweighted", int(bad.sum()), "of", len(bad)); bc = co(bare) / SC
if bad.mean() > .2: raise SystemExit("heat weights failed")
kd = KDTree(len(bc))
for i, p in enumerate(bc):
    if not bad[i]: kd.insert(p, i)
kd.balance(); W /= np.maximum(W.sum(1, keepdims=True), 1e-6)
def weigh(a, n=10):
    w = np.zeros((len(a), len(ORDER)), np.float32)
    for i, p in enumerate(a):
        for _, j, d in kd.find_n(p, n): w[i] += W[j] / (d + 0.012)
    return w / w.sum(1, keepdims=True)
bpy.data.objects.remove(bare); bpy.data.objects.remove(arm)
# ---- tailoring
def fbm(p, f, o=3): return noise.fractal(Vector(p) * f, 1.0, 2.0, o)
def ridge(p, f): return 1.0 - abs(noise.noise(Vector(p) * f)) * 2.0
def fat(o, fn): put(o, co(o) + normals(o) * fn(co(o), normals(o))[:, None]); return o # swell along the normals
APOLY = [np.array(v) for v in (sh, armc(0.25), J["fore"], armc(0.65), J["hand"], armc(0.93), hand)]
def limb(a): # distance along the arm: 0 shoulder, 1 fingertips; -1 off the arm. Follows the arm's own bend
    x = np.abs(a[:, 0]); q = np.stack([x, a[:, 1], a[:, 2]], 1); t = (q - np.array(sh)) @ np.array(ax) / ax.length_squared; d = np.full(len(a), 9.0)
    for u, v in zip(APOLY, APOLY[1:]): e = v - u; f = np.clip((q - u) @ e / (e @ e), 0, 1); d = np.minimum(d, np.linalg.norm(q - u - f[:, None] * e, axis=1))
    on = (x > 0.165 * S * (.92 if KID else 1)) & (t > 0.05) & (d < (0.150 - 0.040 * ss(.12, .38, t)) * S); ARM = W[:, [B[n] for n in ORDER[4:10]]].sum(1)
    for i in np.where(~on & (x > 0.2 * S))[0]: # fingers and loose cloth: ask the nearest point of the body
        _, j, e = kd.find(a[i]); on[i] = ARM[j] > 0.6 and e < 0.085 * S
    return np.where(on, np.maximum(t, .06), -1.0)
def folds(o, amp, skirt=None): # pulled cloth: rings of creases round elbows and shoulders, long drapes below the belt
    a = co(o); n = normals(o); t = limb(a); d = np.zeros(len(a))
    for i, p in enumerate(a):
        q = Vector(p) / S
        if t[i] > 0: s = t[i] * 26 + 2.2 * noise.noise(q * 7) + 1.6 * math.atan2(p[1] - 0.02, abs(p[0]) - 0.3 * S); bend = math.exp(-((t[i] - 0.46) / 0.13) ** 2) + 0.6 * math.exp(-((t[i] - 0.74) / 0.1) ** 2) + 0.35; d[i] = bend * (abs(math.sin(s)) ** 0.7 - 0.55) * 0.9
        else: d[i] = 0.7 * (ridge(V(q.x * 1.0, q.y, q.z * 2.3), 5.5) - 0.55) + 0.25 * noise.noise(q * 16)
        if skirt and p[2] < skirt[0]:
            k = min(1, (skirt[0] - p[2]) / (skirt[0] - skirt[1])); an_ = math.atan2(p[0], -p[1]); d[i] = d[i] * (1 - k) + k * (3.4 if FEM else 2.4) * (abs(math.sin(an_ * 4.5 + 1.5 * noise.noise(V(math.sin(an_), math.cos(an_), p[2] * 2) * 1.7))) ** 0.8 - 0.55)
    put(o, a + n * (d * amp * S)[:, None]); return o
def loft(rings, seg=40): # closed solid from [z, cx, cy, rx, ry]
    vs = []; fs = []
    for z, x, y, rx, ry in rings: vs += [(x + math.sin(TAU * i / seg) * rx, y - math.cos(TAU * i / seg) * ry, z) for i in range(seg)]
    for j in range(len(rings) - 1): fs += [(j * seg + i, j * seg + (i + 1) % seg, (j + 1) * seg + (i + 1) % seg, (j + 1) * seg + i) for i in range(seg)]
    fs += [tuple(range(seg))[::-1], tuple((len(rings) - 1) * seg + i for i in range(seg))]; o = new("loft", vs, fs); b = bmesh.new(); b.from_mesh(o.data); bmesh.ops.recalc_face_normals(b, faces=b.faces); b.to_mesh(o.data); b.free(); return o
TAU = math.tau
def tube(pts, rad, flat=1.0, seg=10, closed=True, up=V(0, 0, 1)): # sausage along a path; rad(i) -> radius
    vs = []; fs = []; n = len(pts)
    for i, p in enumerate(pts):
        d = (pts[(i + 1) % n if closed else min(i + 1, n - 1)] - pts[i - 1 if closed or i else 0]).normalized(); s = d.cross(up).normalized(); u = s.cross(d); r = rad(i) if callable(rad) else rad; vs += [p + s * math.cos(TAU * j / seg) * r * flat + u * math.sin(TAU * j / seg) * r for j in range(seg)]
    for i in range(n if closed else n - 1): fs += [(i * seg + j, i * seg + (j + 1) % seg, ((i + 1) % n) * seg + (j + 1) % seg, ((i + 1) % n) * seg + j) for j in range(seg)]
    if not closed: fs += [tuple(range(seg))[::-1], tuple((n - 1) * seg + j for j in range(seg))]
    o = new("tube", vs, fs); b = bmesh.new(); b.from_mesh(o.data); bmesh.ops.recalc_face_normals(b, faces=b.faces); b.to_mesh(o.data); b.free(); return o
def ribbon(pts, nrm, w, t, closed=False): # strap lying on a surface
    vs = []; fs = []; n = len(pts)
    for i, p in enumerate(pts):
        d = (pts[(i + 1) % n if closed else min(i + 1, n - 1)] - pts[i - 1 if closed or i else 0]).normalized(); m = nrm[i]; s = d.cross(m).normalized() * w / 2; e = s * 0.82; vs += [p - s, p - e + m * t, p + e + m * t, p + s, p + s * .8 - m * t, p - s * .8 - m * t]
    for i in range(n if closed else n - 1): fs += [(i * 6 + j, i * 6 + (j + 1) % 6, ((i + 1) % n) * 6 + (j + 1) % 6, ((i + 1) % n) * 6 + j) for j in range(6)]
    if not closed: fs += [(5, 4, 3, 2, 1, 0), tuple((n - 1) * 6 + j for j in range(6))]
    o = new("ribbon", vs, fs); b = bmesh.new(); b.from_mesh(o.data); bmesh.ops.recalc_face_normals(b, faces=b.faces); b.to_mesh(o.data); b.free(); return o
def pad(at, size, face, soft=0.35, sag=0.0, lv=2): # stuffed, stitched box: pouches, packs, flaps. face: outward direction
    b = bmesh.new(); bmesh.ops.create_cube(b, size=1.0); m = bpy.data.meshes.new("pad"); b.to_mesh(m); b.free(); o = bpy.data.objects.new("pad", m); scn.collection.objects.link(o)
    mod(o, "BEVEL", width=soft * 0.5, segments=2); apply(o); mod(o, "SUBSURF", levels=lv); apply(o); a = co(o); a[:, 0] *= 1 + sag * (0.5 - a[:, 2]) * 0.3; a[:, 1] *= 1 + sag * (0.5 - a[:, 2]) * 0.6; a *= np.array(size)
    f = Vector(face).normalized(); u = V(0, 0, 1); s = f.cross(u).normalized(); u = s.cross(f); R = np.array([s, -f, u]); a = a @ R + np.array(at)
    for i, p in enumerate(a): a[i] += np.array(noise.noise_vector(Vector(p) * 14 / S)) * 0.0035 * S
    put(o, a); b = bmesh.new(); b.from_mesh(o.data); bmesh.ops.recalc_face_normals(b, faces=b.faces); b.to_mesh(o.data); b.free(); return o
def cyl(a, b, r, seg=14, r2=None): return tube([Vector(a), Vector(a).lerp(Vector(b), .5), Vector(b)], (lambda i: r + ((r2 or r) - r) * i / 2), seg=seg, closed=False, up=V(0.3, 0.9, 0.31).normalized())
parts = []
def add(o, mat, col, var=0.10, only=0, bone=None, n=None, fur=0.0, keepw=None): # only: 1 carried item, 2 shovel, 3..6 optional extras
    if n: dec(o, n)
    if fur:
        a = co(o); m = normals(o)
        for i, p in enumerate(a): a[i] += m[i] * fur * S * (0.6 * noise.noise(Vector(p) * 60 / S) + 0.9 * abs(noise.noise(Vector(p) * 28 / S)))
        put(o, a)
    parts.append(dict(o=o, mat=mat, col=col, var=var, only=only, bone=bone, w=keepw)); return o
def hull(z0, z1, seg=36, src=None): # belt line: where a horizontal ray leaves the garment
    t = BVHTree.FromObject(src, bpy.context.evaluated_depsgraph_get()); return t
def around(t, z, off, seg=44, tiltz=0.0, cy=None):
    P = []; N = []; cy = J["pelvis"].y if cy is None else cy
    for i in range(seg):
        a = TAU * i / seg; d = V(math.sin(a), -math.cos(a), 0); h = t.ray_cast(V(0, cy, z + tiltz * d.y) + d * 0.27 * S, -d); q = h[0] if h[0] else V(0, cy, z) + d * 0.15; P.append(q + d * off); N.append(d)
    for _ in range(3): P = [(P[i - 1] + P[i] * 2 + P[(i + 1) % seg]) / 4 for i in range(seg)]
    return P, N
def over(t, x0, x1, z0, z1, off, seg=34, cz=None, xm=None): # strap from the front at (x0,z0) over the shoulder to the back at (x1,z1)
    P = []; N = []; C0 = V(0, J["chest"].y + 0.01, cz or Z(1.18))
    for i in range(seg):
        f = i / (seg - 1); p0 = V(x0, 0, z0); a = math.atan2(z0 - C0.z, 0.13 * S); b = math.pi - math.atan2(z1 - C0.z, 0.13 * S); g = a + (b - a) * f; d = V(0, -math.cos(g), math.sin(g)); xs = x0 + (x1 - x0) * f if xm is None else (x0 + (xm - x0) * min(1, f / .42) if f < .5 else xm + (x1 - xm) * max(0, (f - .58) / .42)); o_ = V(xs, C0.y, C0.z); h = t.ray_cast(o_ + d * 0.9, -d)
        if h[0]: P.append(h[0] + h[1] * off); N.append(h[1])
    for _ in range(4): P = [P[0]] + [(P[i - 1] + P[i] * 2 + P[i + 1]) / 4 for i in range(1, len(P) - 1)] + [P[-1]]; N = [N[0]] + [((N[i - 1] + N[i] * 2 + N[i + 1]) / 4).normalized() for i in range(1, len(N) - 1)] + [N[-1]]
    return P, N
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "wardrobe.py"), encoding="utf8").read())
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "motion.py"), encoding="utf8").read())
