"""Joins numbered WebP pictures into one moving WebP that loops, for the README.  python preview.py <folder of .webp> <out.webp> <milliseconds a frame>"""
import os, struct, sys

def chunk(tag, body): return tag + struct.pack("<I", len(body)) + body + b"\0" * (len(body) & 1)
def u24(n): return struct.pack("<I", n)[:3]

def picture(path):  # the compressed picture itself, without its file header
    d = open(path, "rb").read(); assert d[:4] == b"RIFF" and d[8:12] == b"WEBP", path; p = 12
    while p < len(d):
        tag, n = d[p:p + 4], struct.unpack("<I", d[p + 4:p + 8])[0]
        if tag == b"VP8 ": w, h = struct.unpack("<HH", d[p + 14:p + 18]); return chunk(tag, d[p + 8:p + 8 + n]), w & 0x3FFF, h & 0x3FFF
        p += 8 + n + (n & 1)
    raise SystemExit("no plain picture in " + path)

src, out, ms = sys.argv[1], sys.argv[2], int(sys.argv[3]); frames = []
for f in sorted(os.listdir(src)):
    if f.endswith(".webp"): body, w, h = picture(os.path.join(src, f)); frames.append(chunk(b"ANMF", u24(0) + u24(0) + u24(w - 1) + u24(h - 1) + u24(ms) + b"\x02" + body))
data = b"WEBP" + chunk(b"VP8X", b"\x02\0\0\0" + u24(w - 1) + u24(h - 1)) + chunk(b"ANIM", b"\0\0\0\xff" + struct.pack("<H", 0)) + b"".join(frames)
open(out, "wb").write(b"RIFF" + struct.pack("<I", len(data)) + data); print("PREVIEW", len(frames), "frames", w, "x", h, round(os.path.getsize(out) / 1e6, 1), "MB")
