"""Resizes a picture. blender.exe -b --factory-startup -P tools/film/web.py -- <width> <height> <in> <out.webp|out.jpg> [<in> <out> ...]   crops to fill"""
import bpy, sys, numpy as np
a = sys.argv[sys.argv.index("--") + 1:]; w, h = int(a[0]), int(a[1])
for src, out in zip(a[2::2], a[3::2]):
    im = bpy.data.images.load(src); W, H = im.size; im.pixels[0]; k = max(w / W, h / H); nw, nh = round(W * k), round(H * k); im.scale(nw, nh); p = np.empty(nw * nh * 4, np.float32); im.pixels.foreach_get(p); p = p.reshape(nh, nw, 4)
    x = (nw - w) // 2; y = (nh - h) // 2; o = bpy.data.images.new("o", w, h); o.pixels.foreach_set(p[y:y + h, x:x + w].ravel()); o.file_format = "WEBP" if out.endswith("webp") else "JPEG"; o.filepath_raw = out; o.save(quality=84); print("WEB", out.split("/")[-1])
