extends Node
## Stages photographs for everything nobody photographed on the pitch: players
## in the real strips in front of a picture of the library, or a picture of the
## library alone in the colours of a club. One picture is made at a time, over a
## few frames, and kept. Nothing is drawn while there is nothing to do.
##
## A picture is described by a dictionary:
##   plate   name in art/photos without the "full_" or "half_" of a view
##   view    "full", "half", "close" or "" for the plate alone
##   one,two colours of the club, `crest` its badge for the wall
##   cast    list of {who,kit,pose,at,yaw}

signal developed(key)
const SIZE := Vector2i(960,540)
const LIMIT := 44
## Camera of each kind of picture: place, aim and lens. The person stands at the
## origin. The library was shot with the same cameras, so both fit together.
const VIEWS := {"full":[Vector3(0,1.0,8.6),Vector3(0,.98,0),17.5],"half":[Vector3(0,1.42,4.3),Vector3(0,1.30,0),17.5],
	"close":[Vector3(0,1.60,2.55),Vector3(0,1.545,0),17.5],"self":[Vector3(.10,1.74,.98),Vector3(.06,1.60,0),46.0]}
const ROOMS := ["wall","dressing","medical","office","tunnel"]
# Lamps by the light of the place: turn, strength and colour, then the rest.
const LIGHT := {
	"day":[[[Vector3(-42,-34,0),1.30,"fff3df"],[Vector3(-24,150,0),.55,"cfe2ff"]],.62,"b9d2f5"],
	"dusk":[[[Vector3(-20,-62,0),1.25,"ffcf9c"],[Vector3(-18,140,0),.70,"ffb98a"],[Vector3(-30,30,0),.25,"c4cdf5"]],.50,"c0b2cc"],
	"night":[[[Vector3(-46,-30,0),.80,"f2f5ff"],[Vector3(-46,32,0),.52,"e6edff"],[Vector3(-32,158,0),.95,"dfe9ff"],[Vector3(-32,-158,0),.75,"dfe9ff"]],.34,"a3b6d6"],
	"rain":[[[Vector3(-60,-20,0),.62,"dfe8f4"],[Vector3(-30,160,0),.55,"d6e4f7"]],.72,"a9bccf"],
	"room":[[[Vector3(-34,-26,0),.92,"fff4e6"],[Vector3(-26,44,0),.42,"e6eeff"],[Vector3(-28,165,0),.42,"ffffff"]],.52,"d6dbe4"]
}
var stage := SubViewport.new()
var camera := Camera3D.new()
var people := Node3D.new()
var lamps := Node3D.new()
var bench := SubViewport.new()
var back := TextureRect.new()
var middle := preload("res://ui/paint.gd").new()
var front := TextureRect.new()
var rim := preload("res://ui/paint.gd").new()
var dye := ShaderMaterial.new()
var cache := {}
var order := []
var queue := []
var job := {}
var step := 0
var badge: Callable	# draws the badge of a club: node, club, area
var active := DisplayServer.get_name() != "headless"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not active:
		for node in [stage,camera,people,lamps,bench,back,middle,front,rim]: node.free()
		set_process(false)
		return
	for view in [stage,bench]:
		view.size = SIZE
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(view)
	stage.own_world_3d = true
	# Otherwise the camera of the very first picture is still on its way from the ground.
	stage.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	stage.transparent_bg = true
	stage.msaa_3d = Viewport.MSAA_4X
	for node in [camera,people,lamps]: stage.add_child(node)
	bench.disable_3d = true
	dye.shader = preload("res://world/shaders/plate.gdshader")
	back.material = dye
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	front.texture = stage.get_texture()
	var over := CanvasItemMaterial.new()
	over.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	front.material = over
	for node in [back,middle,front,rim]:
		node.size = SIZE
		bench.add_child(node)
	middle.job = _behind
	rim.job = _edge

static func key_for(spec: Dictionary) -> String:
	if spec.has("key"): return spec.key
	var words := "%s|%s|%s|%s|%s"%[spec.get("plate",""),spec.get("view",""),spec.get("one",""),spec.get("two",""),spec.get("seed",0)]
	for man in spec.get("cast",[]): words += "|%s,%s,%s,%s"%[man.who.get("uid",man.who.get("id",0)),man.pose,man.kit.get("club",-1),man.kit.get("season",0)]
	return words

## The finished picture, or null while it is being made.
func picture(spec: Dictionary) -> Texture2D:
	var key := key_for(spec)
	if cache.has(key):
		order.erase(key)
		order.append(key)
		return cache[key]
	if active and job.get("key","") != key and not queue.any(func(other): return other[0] == key): queue.append([key,spec])
	return null

## Forgets pictures that were asked for by a page nobody looks at any more.
func hurry() -> void: queue.clear()

func keep(key: String, image: Image) -> void:
	image.generate_mipmaps()
	cache[key] = ImageTexture.create_from_image(image)
	order.append(key)
	while order.size() > LIMIT: cache.erase(order.pop_front())
	developed.emit(key)

func _process(_delta: float) -> void:
	if job.is_empty():
		if queue.is_empty(): return
		var next: Array = queue.pop_front()
		if cache.has(next[0]): return
		if next[1].has("file"):
			# A photograph from the album.
			var shot := Image.load_from_file(next[1].file) if FileAccess.file_exists(next[1].file) else null
			if shot and not shot.is_empty(): keep(next[0],shot)
			return
		job = {"key":next[0],"spec":next[1]}
		step = 0
		_arrange(next[1])
		return
	step += 1
	if step == 2: bench.render_target_update_mode = SubViewport.UPDATE_ONCE
	elif step >= 4:
		var image := bench.get_texture().get_image()
		for man in people.get_children(): man.queue_free()
		var key: String = job.key
		job = {}
		if image and not image.is_empty():
			image.convert(Image.FORMAT_RGB8)
			keep(key,image)

func _plate(spec: Dictionary) -> String:
	var name: String = spec.get("plate","day")
	var path := "res://art/photos/%s.webp"
	var view: String = spec.get("view","")
	if view != "":
		if view == "self" and ResourceLoader.exists(path%name): return path%name
		var fit := ("full_" if view == "full" else "half_")+name
		if ResourceLoader.exists(path%fit): return path%fit
		if ResourceLoader.exists(path%("half_"+name)): return path%("half_"+name)
	return path%name if ResourceLoader.exists(path%name) else path%"ground_compact"

func _arrange(spec: Dictionary) -> void:
	for man in people.get_children():
		people.remove_child(man)
		man.free()
	back.texture = load(_plate(spec))
	dye.set_shader_parameter("one",_plain(spec.get("one",Color("2a63ff"))))
	dye.set_shader_parameter("two",_plain(spec.get("two",Color.WHITE)))
	dye.set_shader_parameter("tone",_plain(spec.get("tone",Color.WHITE)))
	var open_air: bool = back.texture.resource_path.get_file().get_slice("_",0) in ["ground","wet.webp"] or spec.get("plate","") in ["fans_seat","fans_flags"]
	dye.set_shader_parameter("sky",.34 if open_air else .10)
	back.flip_h = spec.get("flip",false)
	var view: String = spec.get("view","")
	front.visible = view != ""
	middle.queue_redraw()
	rim.queue_redraw()
	if view == "": return
	var shot: Array = VIEWS[view]
	camera.look_at_from_position(shot[0],shot[1])
	camera.fov = shot[2]
	camera.near = .1
	camera.make_current()
	_light(spec.get("plate","day"))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key_for(spec))
	for man in spec.get("cast",[]): _place(man,rng)
	stage.render_target_update_mode = SubViewport.UPDATE_ONCE

static func _plain(tone: Color) -> Vector3: return Vector3(tone.r,tone.g,tone.b)

func mood_of(plate: String) -> String:
	if plate in ROOMS: return "room"
	if plate in ["night","fans_scarves","fans_smoke","fans_back","ground_wall","ground_kop","ground_gallery","net"]: return "night"
	if plate in ["dusk","fans_flags","ground_pavilion","ground_halo","ground_towers","corner"]: return "dusk"
	return "rain" if plate in ["rain","wet","fans_sad","fans_worry","ground_local","ground_terrace"] else "day"

func _light(plate: String) -> void:
	for lamp in lamps.get_children(): lamp.free()
	var set_up: Array = LIGHT[mood_of(plate)]
	for item in set_up[0]:
		var lamp := DirectionalLight3D.new()
		lamp.rotation_degrees = item[0]
		lamp.light_energy = item[1]
		lamp.light_color = Color(item[2])
		lamps.add_child(lamp)
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(set_up[2])
	env.ambient_light_energy = set_up[1]
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	camera.environment = env

func _place(man: Dictionary, rng: RandomNumberGenerator) -> void:
	var who: Dictionary = man.who
	var p = preload("res://world/athlete.gd").new()
	people.add_child(p)
	p.cinematic = true
	var keeper: bool = who.get("position","") == "GK" and not who.get("spectator",false)
	var custom := who.has("skin")
	p.setup(0,int(who.get("number",10)),int(who.skin) if custom else -1,int(who.get("hair",0)) if custom else -1,int(who.get("boots",0)) if custom else -1,who.merged({"kit":man.kit},true),keeper)
	p.position = man.get("at",Vector3.ZERO)
	p.rotation.y = PI+man.get("yaw",0.0)
	preload("res://ui/poses.gd").strike(p,man.pose,people,rng,man)

## Between the place and the people: badges on the wall and shadows on the grass.
func _behind(s) -> void:
	if job.is_empty(): return
	var spec: Dictionary = job.spec
	if spec.get("plate","") == "wall" and spec.has("crest") and badge.is_valid():
		for x in 5:
			for y in 4:
				if (x+y)%2: badge.call(s,spec.crest,Rect2(24+x*210,-14+y*150,100,108))
	if spec.get("view","") != "full" or spec.plate in ROOMS: return
	var mood := mood_of(spec.plate)
	for man in people.get_children():
		if not man is Node3D or not "pelvis" in man: continue
		var foot := camera.unproject_position(Vector3(man.position.x,0,man.position.z))
		var hip: float = man.pelvis.position.y
		var wide := 74.0 if hip > .6 else 130.0
		for ring in 6: _oval(s,foot+Vector2(0,3),wide*(1.0-ring*.14),13.0*(1.0-ring*.12),Color(0,0,0,.085 if mood != "day" else .06))
	if mood in ["day","dusk"]:
		var line := camera.unproject_position(Vector3.ZERO).y
		# The same people, laid flat on the grass away from the sun.
		s.draw_set_transform_matrix(Transform2D(Vector2(1,0),Vector2(-.95,.20),Vector2(line*.95,line*.80)))
		s.draw_texture(stage.get_texture(),Vector2.ZERO,Color(0,0,0,.42))
		s.draw_set_transform_matrix(Transform2D.IDENTITY)

static func _oval(s: CanvasItem, at: Vector2, wide: float, high: float, tone: Color) -> void:
	var points := PackedVector2Array()
	for i in 28: points.append(at+Vector2(cos(TAU*i/28)*wide,sin(TAU*i/28)*high))
	s.draw_colored_polygon(points,tone)

func _edge(s) -> void:
	# A lens is a little darker towards its corners.
	var dark := Color(0,0,0,.34)
	var none := Color(0,0,0,0)
	var w := float(SIZE.x)
	var h := float(SIZE.y)
	for spot: Vector2 in [Vector2(0,0),Vector2(w,0),Vector2(0,h),Vector2(w,h)]:
		var inward := Vector2(-1 if spot.x > 0 else 1,-1 if spot.y > 0 else 1)
		s.draw_polygon([spot,spot+Vector2(inward.x*w*.42,0),spot+Vector2(0,inward.y*h*.55)],[dark,none,none])
