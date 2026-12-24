extends SubViewportContainer
## A studio view of the match model: full figure, close-up or bust.

const Faces = preload("res://ui/faces.gd")
# Camera position, aim point and lens for each framing.
const SHOTS := {
	"body":[Vector3(.42,1.02,-4.62),Vector3(0,.915,0),26.0],
	"cheer":[Vector3(.35,1.10,-5.30),Vector3(0,1.04,0),26.0],
	"head":[Vector3(.10,1.66,-1.72),Vector3(0,1.565,0),22.0],
	"talk":[Vector3(.10,1.585,-1.98),Vector3(.02,1.475,0),25.0],
	"bust":[Vector3(.16,1.60,-2.02),Vector3(0,1.50,0),22.0],
	"arms":[Vector3(.30,1.30,-2.90),Vector3(0,1.16,0),24.0],
	"back":[Vector3(.42,1.45,-3.10),Vector3(0,1.18,0),26.0],
	"boots":[Vector3(.55,.62,-2.30),Vector3(0,.20,0),24.0]}
var stage := SubViewport.new()
var model
var camera := Camera3D.new()
var yaw := 0.0
var shot := "body":
	set(value):
		# The back view turns the player round, and turns them back afterwards.
		if (value == "back") != (shot == "back"): yaw = PI if value == "back" else 0.0
		shot = value
var aim := Vector3(0,.915,0)
## Share of the height kept clear below the boots, for a caption.
var caption := 0.0
## Lets the right stick and mouse turn the figure.
var interactive := false
var dragging := false

func _ready():
	mouse_filter = MOUSE_FILTER_PASS if interactive else MOUSE_FILTER_IGNORE
	stretch = true
	stage.own_world_3d = true
	stage.transparent_bg = true
	stage.msaa_3d = Viewport.MSAA_4X
	add_child(stage)
	stage.add_child(camera)
	Faces.light(stage,camera)
	frame()

## Moves the camera to the current shot, at once or by a share of the way.
func frame(ease := 1.0):
	var key := "cheer" if model != null and model.event == "celebrate" else shot
	var tall := Vector3(1,model.body.scale.y if model else 1.0,1)
	var from: Vector3 = SHOTS[key][0]*tall
	var to: Vector3 = SHOTS[key][1]*tall
	var lens: float = SHOTS[key][2]
	if caption > 0 and key in ["body","cheer"]:
		# Widen the lens and look lower: the figure shrinks and moves up.
		var span := 2.0*tan(deg_to_rad(lens)*.5)*absf(from.z)*.885/(.885-caption)
		lens = rad_to_deg(2.0*atan(span*.5/absf(from.z)))
		to.y = (.43-caption)*span
	camera.position = camera.position.lerp(from,ease)
	aim = aim.lerp(to,ease)
	camera.fov = lerpf(camera.fov,lens,ease)
	if camera.is_inside_tree():
		camera.look_at(aim)

func show_kit(skin,hair,boots,profile: Dictionary = {}):
	var fresh := not is_instance_valid(model)
	if fresh:
		model = preload("res://world/athlete.gd").new()
		stage.add_child(model)
		model.cinematic = true
	model.setup(0,int(profile.get("number",10)),skin,hair,boots,profile,profile.get("position","ST") == "GK")
	model.rotation.y = yaw
	if fresh: frame()

func _dress(player: Dictionary, kit: Dictionary):
	var custom := player.has("skin")
	show_kit(int(player.skin) if custom else -1,int(player.get("hair",0)) if custom else -1,int(player.get("boots",0)) if custom else -1,player.merged({"kit":kit},true))

## Head and shoulders of a squad player in the given strip.
func bust(player: Dictionary, kit: Dictionary):
	shot = "bust"
	yaw = .16
	_dress(player,kit)

## Full figure of a squad player in the given strip.
func studio(player: Dictionary, kit: Dictionary, turned := .30):
	yaw = turned
	_dress(player,kit)

func celebrate():
	shot = "body"
	yaw = 0.0
	model.action("celebrate")

func turn():
	yaw += PI/2

func zoom():
	shot = "body" if shot == "head" else "head"

func _gui_input(event):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		dragging = event.pressed
	elif event is InputEventMouseMotion and dragging:
		yaw += event.relative.x*.008

func _process(delta):
	if not model: return
	if interactive:
		var stick := Input.get_joy_axis(0,JOY_AXIS_RIGHT_X)
		if absf(stick) > .2: yaw += stick*delta*3
	model.animate(0.0,delta,false)
	model.rotation.y = lerp_angle(model.rotation.y,yaw,1.0-exp(-11*delta))
	frame(1.0 if OS.has_environment("FE_TEST") else 1.0-exp(-7*delta))
