extends Node
## A camera that takes one photograph at a time of any 3D world: a frame of
## colour, a frame of distances, and both developed into a picture with a
## shallow depth of field. Nothing is drawn while no picture is being taken.

const SIZE := Vector2i(960,540)
## Layer of the measuring sheet. Other cameras of the same world must not see it.
const HIDDEN := 1 << 19
## Layer of markers that belong to the game and not into a picture.
const MARKS := 1 << 18
signal taken(tag, picture: Image)
var film := SubViewport.new()
var gauge := SubViewport.new()
var bench := SubViewport.new()
var eye := Camera3D.new()
var probe := Camera3D.new()
var sheet := TextureRect.new()
var ring := ShaderMaterial.new()
var bath := ShaderMaterial.new()
var queue := []
var busy := {}
var cover := MeshInstance3D.new()
var step := 0
var active := DisplayServer.get_name() != "headless"

func _init(size := SIZE) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for view in [film,gauge,bench]:
		view.size = size
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	film.msaa_3d = Viewport.MSAA_4X
	film.add_child(eye)
	gauge.add_child(probe)
	# The measuring camera sees through a sheet that turns distance into colour.
	var plain := Environment.new()
	plain.background_mode = Environment.BG_COLOR
	plain.background_color = Color.BLACK
	probe.environment = plain
	cover.mesh = QuadMesh.new()
	cover.extra_cull_margin = 16000
	cover.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cover.layers = HIDDEN
	cover.visible = false
	ring.shader = preload("res://world/shaders/focus.gdshader")
	ring.render_priority = 127
	cover.material_override = ring
	cover.position.z = -1
	probe.add_child(cover)
	bath.shader = preload("res://world/shaders/develop.gdshader")
	sheet.material = bath
	sheet.size = size
	bench.add_child(sheet)
	bench.disable_3d = true

func _ready() -> void:
	if not active:
		set_process(false)
		return
	for view in [film,gauge,bench]: add_child(view)
	sheet.texture = film.get_texture()
	bath.set_shader_parameter("measure",gauge.get_texture())

## `shot`: from, at, fov and optionally focus, room, softness, reach, contrast,
## colour, tone, edge, grain, roll. `world` is the World3D to look at.
func shoot(tag, world: World3D, shot: Dictionary, now := true) -> bool:
	if not active or not busy.is_empty() and now: return false
	if busy.is_empty(): _open(tag,world,shot)
	else: queue.append([tag,world,shot])
	return true

func _open(tag, world: World3D, shot: Dictionary) -> void:
	busy = {"tag":tag,"shot":shot}
	step = 0
	if not RenderingServer.frame_post_draw.is_connected(_drawn): RenderingServer.frame_post_draw.connect(_drawn)
	for pair in [[film,eye],[gauge,probe]]:
		pair[0].world_3d = world
		var view: Camera3D = pair[1]
		view.look_at_from_position(shot.from,shot.at)
		view.rotate_object_local(Vector3.BACK,shot.get("roll",0.0))
		view.fov = shot.fov
		view.near = shot.get("near",.25)
		view.far = 700
		view.make_current()
		pair[0].render_target_update_mode = SubViewport.UPDATE_ONCE
	eye.cull_mask = 0xFFFFF & ~HIDDEN & ~MARKS
	probe.cull_mask = 0xFFFFF & ~MARKS
	cover.visible = true
	ring.set_shader_parameter("focus",shot.get("focus",shot.from.distance_to(shot.at)))
	ring.set_shader_parameter("room",shot.get("room",1.2))
	ring.set_shader_parameter("softness",shot.get("softness",1.0))
	for key in ["reach","contrast","colour","tone","edge","grain"]:
		bath.set_shader_parameter(key,shot.get(key,{"reach":15.0,"contrast":1.04,"colour":.98,"tone":Color.WHITE,"edge":.24,"grain":.028}[key]))
	bath.set_shader_parameter("seed",float(hash(str(tag))%97))

## Counts frames that are really on the card, whatever order nodes run in.
func _drawn() -> void:
	step += 1
	cover.visible = false

func _exit_tree() -> void:
	if RenderingServer.frame_post_draw.is_connected(_drawn): RenderingServer.frame_post_draw.disconnect(_drawn)

func _process(_delta: float) -> void:
	if busy.is_empty(): return
	if step == 1: bench.render_target_update_mode = SubViewport.UPDATE_ONCE
	elif step >= 3:
		RenderingServer.frame_post_draw.disconnect(_drawn)
		# The graphics card has long finished, so reading does not hold it up.
		var picture := bench.get_texture().get_image()
		var tag = busy.tag
		busy = {}
		if not queue.is_empty():
			var next: Array = queue.pop_front()
			_open(next[0],next[1],next[2])
		if picture and not picture.is_empty():
			picture.convert(Image.FORMAT_RGB8)
			taken.emit(tag,picture)
