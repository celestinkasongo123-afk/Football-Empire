extends SceneTree
# On clear days the stands throw their shadow on the pitch: more in winter and in big grounds, none
# under clouds, at night, in fog, on the training ground or when it is switched off.
const Climate = preload("res://career/climate.gd")
var a

func _initialize(): call_deferred("run")

func arena(key: String) -> Node:
	if a.game: a.leave()
	a.selection.sides = [a.career.Universe.keys.find(key),a.career.Universe.keys.find("en.arsenal-fc")]
	a.start_game("quick",true)
	return a.game.get_child(0)

func weather(st: Node, kind: int, height := 0.0, fog := 0.0) -> void:
	var sky: Dictionary = Climate.choice(kind)
	if height > 0.0: sky.sun = height
	if fog > 0.0: sky.fog = fog
	st.apply_visuals(1,1,1,1,1,sky)

## Part of the pitch that the sun does not reach.
func dark(st: Node) -> float:
	if st.awning == null or not st.awning.visible: return 0.0
	var solid: TriangleMesh = st.awning.mesh.generate_triangle_mesh()
	var up: Vector3 = st.sun.basis.z.normalized()
	assert(up.y > 0.0)
	var hit := 0
	for x in 21:
		for z in 15: hit += int(not solid.intersect_ray(Vector3(-50+x*5,.05,-33.6+z*4.8),up).is_empty())
	return hit/315.0

## The curve over the whole picture: always rising, and dark tones keep all three colours.
func _picture(st: Node, what: String) -> void:
	var ramp: Gradient = st.environment.adjustment_color_correction.gradient
	var last := Color(-1,-1,-1)
	for n in 33:
		var tone := ramp.sample(n/32.0)
		assert(tone.r > last.r and tone.g > last.g and tone.b > last.b,what)
		last = tone
	var low := ramp.sample(.10)
	assert(minf(low.r,minf(low.g,low.b)) > .05 and low.get_luminance() < .14 and ramp.sample(.95).get_luminance() > .90,what)
	assert(is_equal_approx(st.environment.adjustment_contrast,1.0))
	# Grass is greener the redder the light is.
	var hue: Vector3 = st.pitch.surface.get_shader_parameter("hue")
	assert((hue.x < .9) == (st.weather == Climate.DUSK),what)
	var flashes: float = st.crowd.home.get_shader_parameter("flashes")
	assert((flashes > 0.0) == (st.weather in [Climate.DUSK,4]),what)

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	await process_frame
	var big := []
	for key in ["es.real-madrid-cf","en.liverpool-fc","nl.afc-ajax","it.ac-milan"]:
		var st := arena(key)
		weather(st,Climate.SUN,32)
		var winter := dark(st)
		weather(st,Climate.SUN,42)
		var spring := dark(st)
		weather(st,Climate.SUN,60)
		var summer := dark(st)
		weather(st,Climate.DUSK)
		var evening := dark(st)
		print("  ",key,"  winter %d%%  spring %d%%  summer %d%%  evening %d%%"%[winter*100,spring*100,summer*100,evening*100])
		# There is shade, and there is always sun as well.
		assert(winter > spring and spring >= summer and spring > .04 and winter < .85 and evening > .02 and evening < .75,key)
		assert(st.awning.mesh.surface_get_array_len(0) < 12000 and st.awning.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
		big.append(spring)
	var small := arena("en.barnet-fc")
	weather(small,Climate.SUN,42)
	assert(dark(small) < big.min())
	# Not the same corner of the sky everywhere.
	var ways := {}
	for key in ["es.real-madrid-cf","en.liverpool-fc","it.ac-milan"]:
		var there := arena(key)
		weather(there,Climate.SUN)
		ways[roundi(there._bearing())] = true
		# Never from behind the far stand, that would be into the lens.
		assert(there.sun.basis.z.z > -.35,key)
	assert(ways.size() == 3)
	var st := arena("es.real-madrid-cf")
	for kind in Climate.CHOICES.size():
		weather(st,kind)
		assert((dark(st) > 0.0) == (st.weather in [Climate.SUN,Climate.DUSK]),Climate.CHOICES[kind])
	weather(st,Climate.SUN,0.0,.6)
	assert(dark(st) == 0.0)
	# The sky lights the shade, so nothing in it turns black.
	weather(st,Climate.SUN)
	assert(st.sun.shadow_opacity < .63)
	for kind in Climate.CHOICES.size():
		weather(st,kind)
		_picture(st,Climate.CHOICES[kind])
	# The switch in the settings, and back.
	a.options.weather = Climate.SUN
	for off in [1,0]:
		a.options.shade = off
		a.options.apply(a)
		weather(st,Climate.SUN)
		assert((dark(st) > 0.0) == (off == 0))
	a.options.shade = 0
	# Natural or vivid colours.
	var strong := []
	for pick in [0,1]:
		a.options.colours = pick
		a.options.apply(a)
		strong.append(st.environment.adjustment_saturation)
		_picture(st,"colours %d"%pick)
	a.options.colours = 0
	assert(strong[1] > strong[0]+.1)
	# No shadows at all, no shade either.
	st.apply_visuals(1,0,1,1,1,Climate.choice(Climate.SUN))
	assert(dark(st) == 0.0)
	print("Shade: winter to summer, evening, big and small grounds, where the sun stands, clouds, fog, the switch and the picture passed")
	quit()
