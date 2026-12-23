"""Saves one filmed shot as its own MP4. blender.exe -b --factory-startup -P tools/film/clip.py -- <frames folder> <shot> <out file.mp4> [height]"""
import bpy, os, sys
A = sys.argv[sys.argv.index("--") + 1:]; src, name, out = A[:3]; HIGH = int(A[3]) if len(A) > 3 else 2160; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from faststart import fix
sc = bpy.context.scene; r = sc.render; r.fps = 30; r.resolution_x = HIGH * 16 // 9; r.resolution_y = HIGH; r.resolution_percentage = 100; sc.view_settings.view_transform = "Standard"
S = sc.sequence_editor_create().strips; d = os.path.join(src, name); F = sorted(os.listdir(d)); s = S.new_image(name, os.path.join(d, F[0]), 1, 1, fit_method="FIT")
for f in F[1:]: s.elements.append(f)
s.transform.filter = "BOX"; b = s.modifiers.new("tone", "COLOR_BALANCE").color_balance; b.correction_method = "LIFT_GAMMA_GAIN"; b.lift = (0.982, 0.985, 0.994); b.gamma = (1.0, 1.0, 1.01); b.gain = (1.075, 1.06, 1.04)
sc.frame_start = 1; sc.frame_end = len(F); r.image_settings.media_type = "VIDEO"; r.image_settings.file_format = "FFMPEG"; r.use_file_extension = False; r.filepath = out
f = r.ffmpeg; f.format = "MPEG4"; f.codec = "H264"; f.audio_codec = "NONE"; f.gopsize = 60; f.constant_rate_factor = "CUSTOM"; f.custom_constant_rate_factor = 18; f.ffmpeg_preset = "GOOD"
bpy.ops.render.render(animation=True); fix(out); print("CLIP", name, len(F), "frames")
