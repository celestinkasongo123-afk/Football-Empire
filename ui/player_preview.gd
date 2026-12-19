extends SubViewportContainer

var stage := SubViewport.new()
var model
var camera := Camera3D.new()
var yaw := 0.0
var close_up := false

func _ready():
	mouse_filter = MOUSE_FILTER_IGNORE
	stretch = true
	stage.own_world_3d = true
	stage.transparent_bg = true
	stage.msaa_3d = Viewport.MSAA_4X
	add_child(stage)
	stage.add_child(camera)
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("ffefe7")
	env.ambient_light_energy = .5
	camera.environment = env
	frame()
	for settings in [[Vector3(-31,145,0),1.1,Color("ffefde")],[Vector3(-20,-45,0),1.58,Color("b4d9ff")]]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = settings[0]
		light.light_energy = settings[1]
		light.light_color = settings[2]
		stage.add_child(light)

func frame():
	camera.fov = 31
	var scale_y: float = model.body.scale.y if model else 1.0
	var cheering: bool = model != null and model.event == "celebrate"
	var offset := Vector3(.55,1.14,-3.83)
	var aim := .94
	if cheering:
		offset = Vector3(.35,1.16,-4.47)
		aim = 1.07
	elif close_up:
		offset = Vector3(0,1.64,-1.05)
		aim = 1.58
	camera.position = offset*scale_y
	camera.look_at(Vector3(0,aim*scale_y,0))

func show_kit(skin,hair,boots,profile: Dictionary = {}):
	if not is_instance_valid(model):
		model = preload("res://world/athlete.gd").new()
		stage.add_child(model)
		model.cinematic = true
	model.setup(0,10,skin,hair,boots,profile,profile.get("position","ST") == "GK")
	model.rotation.y = yaw
	frame()

func celebrate():
	model.action("celebrate")
	frame()

func turn():
	yaw += PI/2

func zoom():
	close_up = not close_up
	frame()

func _process(delta):
	if model:
		var cheering: bool = model.event == "celebrate"
		model.animate(0.0,delta,false)
		model.rotation.y = lerp_angle(model.rotation.y,yaw,1.0-exp(-11*delta))
		if cheering and model.event == "":
			frame()
