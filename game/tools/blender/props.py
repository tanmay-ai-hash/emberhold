# Reduces CC0 scans to game weight, keeping their unwrap.  blender -b --factory-startup -P props.py -- outdir slug:tris ...
import bpy, sys, os, numpy as np, json
from mathutils import Matrix
a = sys.argv[sys.argv.index("--") + 1:]; out = a[0]; PH = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "tools").replace("\\", "/") + "/polyhaven_download/models/"; os.makedirs(out, exist_ok=True)
for it in a[1:]:
    slug, n = it.split(":"); n = int(n); bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=PH + slug + "/" + slug + ".gltf"); M = [o for o in bpy.data.objects if o.type == "MESH"]; tot = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in M); P = []; base = 0; info = []
    for o in M:
        gl = any(s in (o.name + "".join(m.name for m in o.data.materials if m)).lower() for s in ("glass", "flame")); o.data.transform(o.matrix_world); o.matrix_world = Matrix(); o.parent = None; t = sum(len(p.vertices) - 2 for p in o.data.polygons)
        w = o.modifiers.new("w", "WELD"); w.merge_threshold = 1e-5; m = o.modifiers.new("d", "DECIMATE"); m.ratio = min(1.0, max(n / tot, 24 / t)); dg = bpy.context.evaluated_depsgraph_get(); me = bpy.data.meshes.new_from_object(o.evaluated_get(dg)); me.calc_loop_triangles(); L = len(me.loops); vi = np.empty(L, np.int32); me.loops.foreach_get("vertex_index", vi); co = np.empty(len(me.vertices) * 3, np.float32); me.vertices.foreach_get("co", co); co = co.reshape(-1, 3)
        nn = np.array([c.vector[:] for c in me.corner_normals], np.float32); uv = np.zeros(L * 2, np.float32)
        if me.uv_layers: me.uv_layers[0].data.foreach_get("uv", uv)
        uv = uv.reshape(-1, 2); uv[:, 1] = 1 - uv[:, 1]; lt = np.empty(len(me.loop_triangles) * 3, np.int32); me.loop_triangles.foreach_get("loops", lt); p = co[vi]; v = np.concatenate([p[:, [0]], p[:, [2]], -p[:, [1]], nn[:, [0]], nn[:, [2]], -nn[:, [1]], uv, np.full((L, 1), 1.0 if gl else 0.0, np.float32)], 1).astype(np.float32)
        q, inv = np.unique(np.round(v, 5), axis=0, return_inverse=True); P.append((q.astype("<f4"), inv.reshape(-1)[lt].astype("<i4") + base)); base += len(q); info.append(o.name + ("*" if gl else ""))
    V = np.concatenate([x for x, _ in P]); I = np.concatenate([x for _, x in P]); f = open(out + "/" + slug + ".bin", "wb"); f.write(np.array([len(V), len(I)], "<i4").tobytes()); f.write(V.tobytes()); f.write(I.tobytes()); f.close()
    print("PROPS", slug, tot, "->", len(I) // 3, "size", (V[:, :3].max(0) - V[:, :3].min(0)).round(2), "low", V[:, 1].min().round(2), info[:6])
