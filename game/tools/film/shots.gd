extends RefCounted
## Every camera move: which saved city, light, storm, and the path of the eye and of the point it looks at. light: 9 lamps, 10 exposure (see LOOK in main.gd)
var LIST := {
	# the loop, in order
	a_noon = { city = "noon", look = "day", dur = 5.6, eye = [Vector3(14, 40, 78), Vector3(8, 37, 76)], aim = [Vector3(2, 11, 0), Vector3(1, 11, 0)], fov = 42.0, light = { 10: 1.08 } },
	b_march = { city = "dusk", look = "dusk", dur = 5.0, eye = [Vector3(-2.5, 1.9, 9.5), Vector3(-4.5, 2.2, 7.5)], aim = [Vector3(0, 2.8, 0), Vector3(0, 2.8, 0)], fov = 42.0, follow = true, free = true, wait = 1.0, run = 2.2, pick = 0.45, light = { 4: 0.85, 10: 1.85 } },
	c_fire = { city = "evening", look = "night", dur = 5.0, eye = [Vector3(-5.4, 2.0, 34.0), Vector3(-6.7, 1.9, 33.4)], aim = [Vector3(-10.3, 2.5, 26), Vector3(-9.8, 2.5, 25)], fov = 38.0, blur = 0.02, light = { 10: 1.25 } },
	d_mouth = { city = "evening", look = "night", dur = 5.0, eye = [Vector3(6, 6.4, 33.5), Vector3(9, 5.8, 31.5)], aim = [Vector3(0, 6.2, 0), Vector3(0, 6.0, 0)], fov = 42.0, mix = true, pick = 0.95, light = { 10: 1.6 } },
	e_crown = { city = "evening", look = "night", dur = 5.0, eye = [Vector3(30, 37, 26), Vector3(24, 38, 32)], aim = [Vector3(0, 27.5, 0), Vector3(0, 27.5, 0)], fov = 40.0, light = { 10: 1.25 } },
	f_gale = { city = "gale", look = "dusk", dur = 5.6, eye = [Vector3(16, 15, 48), Vector3(9, 13, 45)], aim = [Vector3(0, 13.4, 0), Vector3(0, 13.4, 0)], fov = 47.0, storm = 0.5, light = { 10: 1.5 } },
	# pictures only
	dusk = { city = "dusk", look = "dusk", dur = 6.0, eye = [Vector3(23, 36, 82), Vector3(12, 33, 80)], aim = [Vector3(2, 11, 0), Vector3(1, 11, 0)], fov = 40.0, pick = 0.8, light = { 10: 1.3 } },
	noon_back = { city = "noon", look = "day", dur = 6.0, eye = [Vector3(30, 26, -52), Vector3(24, 24, -52)], aim = [Vector3(0, 11, 0), Vector3(0, 11, 0)], fov = 44.0, light = { 10: 1.08 } },
	night_back = { city = "evening", look = "night", dur = 6.0, eye = [Vector3(34, 20, -54), Vector3(28, 19, -56)], aim = [Vector3(0, 12.5, 0), Vector3(0, 12.5, 0)], fov = 42.0, light = { 10: 1.4 } },
	drill = { city = "dusk", look = "dusk", dur = 6.0, eye = [Vector3(6.5, 1.9, 9), Vector3(7.5, 2.1, 6)], aim = [Vector3(0, 2.6, 0.5), Vector3(0, 2.6, 0.5)], fov = 40.0, follow = true, pick = 0.2, light = { 10: 1.5 } },
}
