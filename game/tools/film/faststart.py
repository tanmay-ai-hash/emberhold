"""Moves an MP4's index to the front, so a browser can start before the whole file has arrived."""

def fix(path):
    import struct
    d = open(path, "rb").read(); boxes = []; p = 0
    while p < len(d):
        size, kind = struct.unpack(">I4s", d[p:p + 8]); size = struct.unpack(">Q", d[p + 8:p + 16])[0] if size == 1 else (size or len(d) - p); boxes.append((kind, d[p:p + size])); p += size
    names = [k for k, _ in boxes]
    if names.index(b"moov") > names.index(b"mdat"):
        moov = bytearray(dict(boxes)[b"moov"]); shift = len(moov)
        for tag, width in ((b"stco", ">I"), (b"co64", ">Q")):
            i = moov.find(tag)
            while i >= 0:
                n = struct.unpack(">I", moov[i + 8:i + 12])[0]; w = struct.calcsize(width)
                for k in range(n): o = i + 12 + k * w; moov[o:o + w] = struct.pack(width, struct.unpack(width, moov[o:o + w])[0] + shift)
                i = moov.find(tag, i + 4)
        out = b"".join(b for k, b in boxes if k == b"ftyp") + bytes(moov) + b"".join(b for k, b in boxes if k not in (b"ftyp", b"moov")); open(path, "wb").write(out)
