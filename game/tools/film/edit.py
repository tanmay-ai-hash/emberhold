"""Cuts the filmed shots into a loop that has no visible start or end.
blender.exe -b --factory-startup -P tools/film/edit.py -- <frames folder> <out file without extension> <mp4|webm|check|poster|preview> <readout|clean> [height, 1080 if left out] [quality, lower is better]"""
import bpy, os, sys
A = sys.argv[sys.argv.index("--") + 1:]; SRC, OUT, KIND, STYLE = A[:4]; HIGH = int(A[4]) if len(A) > 4 else 1080; CRF = int(A[5]) if len(A) > 5 else 0
SHOTS = [("a_noon", "DAY 16", "13:00", "-40"), ("b_march", "DAY 16", "17:00", "-40"), ("c_fire", "DAY 16", "20:00", "-40"), ("d_mouth", "DAY 16", "20:00", "-40"), ("e_crown", "DAY 16", "20:00", "-40"), ("f_gale", "DAY 18", "17:00", "-69")]
FADE = 20  # frames each dissolve lasts
sc = bpy.context.scene; r = sc.render; r.fps = 30; r.resolution_x = HIGH * 16 // 9; r.resolution_y = HIGH; r.resolution_percentage = 100
sc.view_settings.view_transform = "Standard"; sc.view_settings.look = "None"; r.use_sequencer = True; r.dither_intensity = 1.0
S = sc.sequence_editor_create().strips

def clip(name, start, channel):
    d = os.path.join(SRC, name); files = sorted(os.listdir(d)); s = S.new_image(name, os.path.join(d, files[0]), channel, start, fit_method="FIT")
    for f in files[1:]: s.elements.append(f)
    s.transform.filter = "BOX"; s.blend_type = "ALPHA_OVER"; return s, len(files)

# Each shot starts while the one before it is still dissolving. The first shot is laid down again at the end,
# and rendering begins once its opening dissolve is over, so the last frame leads straight into the first.
at = 1; prev = None; marks = []
for i, q in enumerate(SHOTS + SHOTS[:1]):
    s, n = clip(q[0], at, 1 + i % 2)
    if prev: x = S.new_effect("x%d" % i, "GAMMA_CROSS", 3 + i % 2, at, length=FADE, input1=prev, input2=s); x.blend_type = "ALPHA_OVER"
    marks.append((at, n, q)); prev = s; at += n - FADE
sc.frame_start = 1 + FADE; sc.frame_end = marks[-1][0] + FADE - 1

grade = S.new_effect("grade", "ADJUSTMENT", 5, 1, length=at + 200); m = grade.modifiers.new("tone", "COLOR_BALANCE"); b = m.color_balance  # cool shadows, warm lights, a little more bite
b.correction_method = "LIFT_GAMMA_GAIN"; b.lift = (0.982, 0.985, 0.994); b.gamma = (1.0, 1.0, 1.01); b.gain = (1.075, 1.06, 1.04)

if STYLE == "readout":
    big = bpy.data.fonts.load("C:/Windows/Fonts/georgia.ttf"); small = bpy.data.fonts.load("C:/Windows/Fonts/segoeui.ttf"); groups = []
    for a, n, q in marks:  # one readout for each stretch with the same words
        if groups and groups[-1][2][1:] == q[1:]: groups[-1][1] = a + n - groups[-1][0]
        else: groups.append([a, n, q])
    for i, (a, n, q) in enumerate(groups):
        for k, (txt, font, size, y, col) in enumerate([(q[1], big, 34, 0.098, (0.96, 0.92, 0.84, 1)), ("%s    %s°" % (q[2], q[3].replace("-", "\u2212")), small, 23, 0.062, (0.72, 0.86, 0.94, 1))]):
            t = S.new_effect("t%d%d" % (i, k), "TEXT", 6 + k + 2 * (i % 2), a, length=n); t.text = txt; t.font = font; t.font_size = size * HIGH / 1080; t.color = col; t.location = (0.042, y); t.anchor_x = "LEFT"; t.anchor_y = "BOTTOM"; t.alignment_x = "LEFT"
            t.use_shadow = True; t.shadow_color = (0.01, 0.02, 0.04, 0.75); t.shadow_blur = 0.35; t.shadow_offset = 0.03; t.blend_type = "ALPHA_OVER"
            for f, v in [(a, 0), (a + FADE, 0.92), (a + n - FADE, 0.92), (a + n, 0)]: t.blend_alpha = v; t.keyframe_insert("blend_alpha", frame=f)

print("EDIT frames", sc.frame_start, sc.frame_end, "seconds", (sc.frame_end - sc.frame_start + 1) / 30, "cuts", [m[0] - sc.frame_start for m in marks])
if KIND == "check":  # small pictures: the middle of each shot and each dissolve, then the last and first frame
    r.image_settings.file_format = "PNG"; r.resolution_percentage = 50
    want = [f for a, n, q in marks[:-1] for f in (a + n // 2, a + n - FADE // 2)] + [sc.frame_end, sc.frame_start]
    for i, f in enumerate(want): sc.frame_set(f); r.filepath = "%s_%02d.png" % (OUT, i); bpy.ops.render.render(write_still=True)
elif KIND == "preview":  # numbered pictures at half the frame rate, for preview.py
    r.image_settings.file_format = "WEBP"; r.image_settings.quality = CRF or 70; os.makedirs(OUT, exist_ok=True)
    for i, f in enumerate(range(sc.frame_start, sc.frame_end + 1, 2)): sc.frame_set(f); r.filepath = "%s/%04d.webp" % (OUT, i); bpy.ops.render.render(write_still=True)
elif KIND == "poster":  # the first frame, to show while the video loads
    r.image_settings.file_format = "JPEG"; r.image_settings.quality = 90; r.filepath = OUT + ".jpg"; sc.frame_set(sc.frame_start); bpy.ops.render.render(write_still=True)
else:
    r.image_settings.media_type = "VIDEO"; r.image_settings.file_format = "FFMPEG"; r.use_file_extension = False; r.filepath = OUT + "." + KIND; f = r.ffmpeg; f.audio_codec = "NONE"; f.gopsize = 60; f.ffmpeg_preset = "BEST" if KIND == "mp4" else "GOOD"
    f.format = "MPEG4" if KIND == "mp4" else "WEBM"; f.codec = "H264" if KIND == "mp4" else "WEBM"; f.constant_rate_factor = "CUSTOM"; f.custom_constant_rate_factor = CRF or (18 if KIND == "mp4" else 26)
    bpy.ops.render.render(animation=True)
    if KIND == "mp4":  # put the index at the front, so a browser can start before the whole file has arrived
        sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from faststart import fix; fix(r.filepath)

