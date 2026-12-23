"""Turns the 4K PNG stills into named JPEGs. blender.exe -b --factory-startup -P tools/film/pictures.py -- <stills folder> <out folder>"""
import bpy, sys
src, out = sys.argv[sys.argv.index("--") + 1:]
NAMES = {"a_noon": "01_city_by_day", "b_march": "02_automaton", "c_fire": "03_night_fire", "d_mouth": "04_furnace", "e_crown": "05_furnace_crown", "f_gale": "06_storm", "dusk": "07_city_at_dusk", "noon_back": "08_frozen_falls", "night_back": "09_city_at_night", "drill": "10_automaton_at_work"}
bpy.context.scene.render.image_settings.quality = 93
for k, n in NAMES.items():
    im = bpy.data.images.load("%s/still_%s.png" % (src, k)); im.pixels[0]; im.file_format = "JPEG"; im.filepath_raw = "%s/%s.jpg" % (out, n); im.save(quality=93); print("PICTURE", n, tuple(im.size))
