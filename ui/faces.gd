extends Node
## Renders head and shoulders portraits of the real match model, one per frame,
## and keeps them. Squad cards, line-ups and reports then show the same person
## who runs out on the pitch without any extra 3D scene in the menu.

signal ready_for(key)
const EDGE := 256
const LIMIT := 320
# Closer or wider pictures: lens position, aim, field of view and turn.
const SHOTS := {"head":[Vector3(0,1.70,-1.62),Vector3(0,1.655,0),14.5,.20],"face":[Vector3(0,1.655,-1.62),Vector3(0,1.632,0),12.5,.16],"eyes":[Vector3(0,1.672,-1.62),Vector3(0,1.668,0),6.2,.10],
	"neck":[Vector3(0,1.56,-1.62),Vector3(0,1.555,0),10.5,.62],"arms":[Vector3(.1,1.2,-2.7),Vector3(0,1.12,0),25.0,.30],
	"boots":[Vector3(.75,.62,-1.9),Vector3(0,.115,-.02),19.0,.25],"cheer":[Vector3(0,1.12,-4.4),Vector3(0,1.02,0),30.0,.25]}
var stage := SubViewport.new()
var model
var camera := Camera3D.new()
var cache := {}
var queue := []
var current := ""
var wait := 0
var active := DisplayServer.get_name() != "headless"

func _ready() -> void:
	if not active:
		# Nothing is drawn without a window, for example in the test suites.
		stage.free()
		camera.free()
		set_process(false)
		return
	stage.size = Vector2i(EDGE,EDGE)
	stage.own_world_3d = true
	# The camera has to stand still at once, or the first portrait of all is empty.
	stage.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	stage.transparent_bg = true
	stage.msaa_3d = Viewport.MSAA_4X
	stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(stage)
	light(stage,camera)
	camera.fov = 21
	stage.add_child(camera)

## Studio light shared by every portrait: warm key, cool rim, gentle fill.
static func light(stage_node: Node, view: Camera3D) -> void:
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("ccd5eb")
	env.ambient_light_energy = .31
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	view.environment = env
	for item in [[Vector3(-34,148,0),.96,"fff2e6"],[Vector3(-22,-54,0),1.65,"abcaff"],[Vector3(-9,208,0),.34,"cedcf7"]]:
		var lamp := DirectionalLight3D.new()
		lamp.rotation_degrees = item[0]
		lamp.light_energy = item[1]
		lamp.light_color = Color(item[2])
		stage_node.add_child(lamp)

static func key_for(player: Dictionary, kit: Dictionary) -> String:
	var keeper: bool = player.get("position","") == "GK"
	var strip: Color = kit.get("keeper",Color("ffde39")) if keeper else kit.get("shirt",Color.WHITE)
	var person := ""
	for field in ["nation","height_cm","weight_kg","physique","skin","hair","cut","beard","face","look","hair_colour","accessory","shade","eyes","brows","lines","freckles","tips","beard_colour","recede","pulls","headband","neck_ink"]:
		person += str(player.get(field,""))+","
	if player.has("shot"):
		# Pictures for the chooser show parts that a bust leaves out.
		for field in ["shot","arm_ink","boot_tone","boot_accent","celebration","sleeves","wrist"]: person += str(player.get(field,""))+","
	return "%s|%s%s|%s|%s|%s"%[player.get("uid",player.get("id",player.get("number",0))),person,int(player.get("age",26)) < 20,strip.to_html(),kit.get("pattern",""),"%s.%s"%[kit.get("club",-1),kit.get("season",0)]]

## Returns the finished portrait, or null while it is being prepared.
func portrait(player: Dictionary, kit: Dictionary) -> Texture2D:
	var key := key_for(player,kit)
	if cache.has(key):
		return cache[key]
	if active and key != current and not queue.any(func(job): return job[0] == key):
		queue.append([key,player,kit])
	return null

func _process(_delta: float) -> void:
	if current != "":
		wait -= 1
		if wait <= 0:
			var image := stage.get_texture().get_image()
			if image:
				image.convert(Image.FORMAT_RGBA8)
				image.generate_mipmaps()
				if cache.size() >= LIMIT:
					cache.erase(cache.keys()[0])
				cache[current] = ImageTexture.create_from_image(image)
				ready_for.emit(current)
			current = ""
	if current == "" and not queue.is_empty():
		var job: Array = queue.pop_front()
		if cache.has(job[0]): return
		current = job[0]
		wait = 2
		_pose(job[1],job[2])

func _pose(player: Dictionary, kit: Dictionary) -> void:
	if model == null:
		model = preload("res://world/athlete.gd").new()
		stage.add_child(model)
		model.cinematic = true
	var keeper: bool = player.get("position","") == "GK"
	var custom: bool = player.has("skin")
	model.setup(0,int(player.get("number",10)),int(player.skin) if custom else -1,int(player.get("hair",0)) if custom else -1,
		int(player.get("boots",0)) if custom else -1,player.merged({"kit":kit},true),keeper)
	# Squad photos: a settled look that differs a little between people.
	model.mood = Vector2(.18+.09*(int(player.get("number",10))%5),0)
	model.watch = 0.0	# goalkeepers stand upright for a picture too
	model.animate(0,.016,false)
	model.rotation.y = .20
	var tall: float = model.body.scale.y
	camera.position = Vector3(0,1.66*tall,-1.62)
	camera.look_at(Vector3(0,1.615*tall,0))
	camera.fov = 21
	var shot: String = player.get("shot","")
	if SHOTS.has(shot):
		var view: Array = SHOTS[shot]
		model.rotation.y = view[3]
		if shot == "cheer":
			model.action("celebrate")
			model.animate(0,model.length("celebrate")*{4:.54,5:.80}.get(model.celebration,.42),false)
		camera.position = view[0]*Vector3(1,tall,1)
		camera.look_at(view[1]*Vector3(1,tall,1))
		camera.fov = view[2]
	stage.render_target_update_mode = SubViewport.UPDATE_ONCE
