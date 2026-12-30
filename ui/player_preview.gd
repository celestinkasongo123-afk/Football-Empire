extends SubViewportContainer
const ContactShadows := preload("res://world/contact_shadows.gd")
const StudioBall := preload("res://ui/studio_ball.gd")
## A studio view of the match model: full figure, close-up or bust.

const Faces = preload("res://ui/faces.gd")
# Camera position, aim point and lens for each framing.
const SHOTS := {
	"body":[Vector3(.42,1.02,-4.62),Vector3(0,.915,0),26.0],
	"cheer":[Vector3(.35,1.10,-5.30),Vector3(0,1.04,0),26.0],
	"head":[Vector3(.10,1.66,-1.72),Vector3(0,1.565,0),22.0],
	"talk":[Vector3(.10,1.585,-1.98),Vector3(.02,1.475,0),25.0],
	"bust":[Vector3(.16,1.60,-2.02),Vector3(0,1.50,0),22.0],
	"torso":[Vector3(.14,1.33,-3.14),Vector3(0,1.18,0),26.5],
	"shins":[Vector3(.28,.52,-2.22),Vector3(0,.36,0),22.0],
	"arms":[Vector3(.30,1.30,-2.90),Vector3(0,1.16,0),24.0],
	"back":[Vector3(.42,1.45,-3.10),Vector3(0,1.18,0),26.0],
	"footwork":[Vector3(.68,.58,-2.5),Vector3(0,.34,0),33.0],
	"boots":[Vector3(.71,.58,-1.93),Vector3(0,.158,-.038),19.5]}
var stage := SubViewport.new()
var model
var camera := Camera3D.new()
var yaw := 0.0
var backdrop: Control
var shadows: MultiMeshInstance3D
var shot := "body":
	set(value):
		# The back view turns the player round, and turns them back afterwards.
		if (value == "back") != (shot == "back"): yaw = PI if value == "back" else 0.0
		shot = value
		if backdrop: backdrop.show_plinth = shot in ["body","cheer"]
var aim := Vector3(0,.915,0)
## Share of the height kept clear below the boots, for a caption.
var caption := 0.0
enum {STAND,WALK,JOG,SPRINT,CALL,STRIKE,DRIBBLE}
const MOVES := ["Stand","Walk","Jog","Sprint","Call for a pass","Strike","Dribble"]
const SPEEDS := [0.0,1.45,3.8,7.8,2.9,2.0,4.0]
var ball: StudioBall
var movement := STAND:
	set(value):
		if movement == value: return
		movement = value
		if model: _reset_move()
var next_action := 0.0
## Lets the right stick and mouse turn the figure.
var interactive := false
var dragging := false

func _ready():
	mouse_filter = MOUSE_FILTER_PASS if interactive else MOUSE_FILTER_IGNORE
	stretch = true
	stage.own_world_3d = true
	stage.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	stage.transparent_bg = true
	stage.msaa_3d = Viewport.MSAA_4X
	add_child(stage)
	stage.add_child(camera)
	Faces.light(stage,camera)
	frame()

## Moves the camera to the current shot, at once or by a share of the way.
func frame(ease := 1.0):
	var key := "cheer" if model != null and model.event == "celebrate" else shot
	if movement > 0 and key == "boots": key = "footwork"
	if movement >= CALL and key == "body": key = "cheer"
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
	_reset_move()
	if fresh: frame()
func _reset_move():
	next_action = .32
	model.locomotion(movement == DRIBBLE,false)
	model.gaze = Vector3.INF
	model.touch_at = Vector3.INF
	model.touch_foot = -1
	if movement in [STRIKE,DRIBBLE] and is_zero_approx(yaw): yaw = -.93
	if movement in [STRIKE,DRIBBLE] and not ball:
		ball = StudioBall.new()
		stage.add_child(ball)
	if ball: ball.reset(model)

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
	movement = 0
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
	var previous: float = model.rotation.y
	model.rotation.y = lerp_angle(previous,yaw,1.0-exp(-11*delta))
	model.last_yaw = model.rotation.y
	if movement != STAND:
		model.scroll_floor(model.rotation.y-previous,SPEEDS[movement]*delta)
	if movement in [CALL,STRIKE]:
		next_action -= delta
		if next_action <= 0.0 and model.event.is_empty():
			if movement == CALL: model.action("call")
			else: model.prepare("strike",StudioBall.RELEASE,0.0)
			next_action = 2.35
		if movement == STRIKE: ball.shoot(model,delta,next_action)
	elif movement == DRIBBLE:
		ball.dribble(model,delta,SPEEDS[movement])
	model.animate(SPEEDS[movement],delta,false)
	var show_ball := ball != null and ball.visible
	var contacts := shot == "boots" or movement != STAND and shot == "body"
	if contacts:
		if shadows == null:
			shadows = ContactShadows.batch(ContactShadows.PER_PLAYER+1)
			stage.add_child(shadows)
		var pool := shadows.multimesh
		pool.visible_instance_count = ContactShadows.PER_PLAYER+int(show_ball)
		ContactShadows.feet(pool,0,model,Transform3D.IDENTITY,.84,0.0)
		if show_ball:
			var ground := Vector3(ball.position.x,0.0,ball.position.z)
			var shade := 1.0-smoothstep(.11,.52,ball.position.y)
			pool.set_instance_transform(ContactShadows.PER_PLAYER,Transform3D(Basis.IDENTITY.scaled(Vector3(.42,1.0,.42)),ground))
			pool.set_instance_custom_data(ContactShadows.PER_PLAYER,Color(shade,0,0,0))
	if shadows: shadows.visible = contacts
	frame(1.0 if OS.has_environment("FE_TEST") else 1.0-exp(-7*delta))
