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
	frame()
	for settings in [[Vector3(-31,153,0),1.5,Color("ffefde")],[Vector3(-20,-45,0),1.9,Color("b4d9ff")]]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = settings[0]
		light.light_energy = settings[1]
		light.light_color = settings[2]
		stage.add_child(light)

func frame():
	camera.fov = 31
	camera.position = Vector3(0,1.64,-1.25) if close_up else Vector3(0.55,1.14,-3.83)
	camera.look_at(Vector3(0,1.56 if close_up else 0.94,0))

func show_kit(skin,hair,boots):
	if is_instance_valid(model):
		model.queue_free()
	model = preload("res://world/athlete.gd").new()
	stage.add_child(model)
	model.setup(0,10,skin,hair,boots)
	model.rotation.y = yaw

func turn():
	yaw += PI/2
	model.rotation.y = yaw

func zoom():
	close_up = not close_up
	frame()

func _process(delta):
	if model:
		model.animate(0.0,delta,false)
