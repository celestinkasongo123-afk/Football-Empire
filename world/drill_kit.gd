extends Node3D
## Equipment of the training ground: cones, lamps, plastic defenders, tape on the
## grass and the lit part of a goal. Everything is built from simple shapes.

const LIME := Color("c9ff3b")
const ORANGE := Color("ff6a1c")
static var shapes := {}
var lamps: Array[Dictionary] = []
var cones: Array[Dictionary] = []
var dummies: Array[Vector3] = []
var glow: StandardMaterial3D	# of the lit part of the goal
var pane: MeshInstance3D
var arrow: MeshInstance3D
var time := 0.0

static func paint(tone: Color, light := false, alpha := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tone
	m.roughness = .7
	if light: m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if alpha:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.disable_receive_shadows = true
	return m

static func tube(low: float, high: float, tall: float, sides := 14) -> CylinderMesh:
	var name := "%s %s %s"%[low,high,tall]
	if not shapes.has(name):
		var mesh := CylinderMesh.new()
		mesh.bottom_radius = low
		mesh.top_radius = high
		mesh.height = tall
		mesh.radial_segments = sides
		mesh.rings = 1
		shapes[name] = mesh
	return shapes[name]

func _put(mesh: Mesh, at: Vector3, look: Material, host: Node3D = self, shade := true) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = look
	node.position = at
	if not shade: node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(node)
	return node

func cone(at: Vector3, tone := ORANGE) -> int:
	var foot := Node3D.new()
	foot.position = at
	add_child(foot)
	var skin := paint(tone)
	_put(tube(.17,.17,.025),Vector3(0,.013,0),skin,foot)
	_put(tube(.115,.03,.38),Vector3(0,.21,0),skin,foot)
	_put(tube(.085,.062,.09),Vector3(0,.235,0),paint(Color("f6f7f2")),foot,false)
	cones.append({"at":at,"node":foot,"down":0.0,"way":Vector3.RIGHT,"skin":skin,"tone":tone})
	return cones.size()-1

## Knocks a cone over, away from where it was hit.
func knock(i: int, way: Vector3) -> void:
	cones[i].down = .01
	cones[i].way = way.normalized() if way.length() > .1 else Vector3.RIGHT

func tint(i: int, on: bool) -> void:
	cones[i].skin.albedo_color = LIME if on else cones[i].tone
	cones[i].skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if on else BaseMaterial3D.SHADING_MODE_PER_PIXEL

## A post with a lamp, a pillar of light above it and a ring on the grass while it is on.
func lamp(at: Vector3) -> int:
	var foot := Node3D.new()
	foot.position = at
	add_child(foot)
	_put(tube(.16,.13,.06),Vector3(0,.03,0),paint(Color("20262f")),foot)
	_put(tube(.035,.035,1.0,8),Vector3(0,.5,0),paint(Color("c5ccd6")),foot)
	var bulb := paint(Color("39424f"),true)
	_put(tube(.10,.10,.16),Vector3(0,1.06,0),bulb,foot,false)
	var pillar := tube(.55,.75,5.0)
	pillar.cap_top = false
	pillar.cap_bottom = false
	var beam := _put(pillar,Vector3(0,2.5,0),beam_paint(),foot,false)
	var ring := _put(_hoop(),Vector3(0,.03,0),paint(LIME,true),foot,false)
	ring.scale = Vector3(1.4,.12,1.4)
	beam.visible = false
	ring.visible = false
	lamps.append({"at":at,"node":foot,"bulb":bulb,"beam":beam,"ring":ring,"on":false})
	return lamps.size()-1

static func beam_paint() -> ShaderMaterial:
	if not shapes.has("beam"):
		var shader := Shader.new()
		shader.code = "shader_type spatial;\nrender_mode unshaded,cull_disabled,shadows_disabled,depth_draw_never,blend_add;\nuniform vec3 tone:source_color=vec3(.79,1.,.23);\nvoid fragment(){float up=1.-clamp(UV.y*2.,0.,1.);ALBEDO=tone;ALPHA=.34*pow(1.-up,2.2);}"
		var m := ShaderMaterial.new()
		m.shader = shader
		shapes.beam = m
	return shapes.beam

static func _hoop() -> TorusMesh:
	if not shapes.has("hoop"):
		var mesh := TorusMesh.new()
		mesh.inner_radius = .62
		mesh.outer_radius = .76
		mesh.rings = 36
		mesh.ring_segments = 4
		shapes.hoop = mesh
	return shapes.hoop

func light(which: int) -> void:
	for i in lamps.size():
		var on := i == which
		var l := lamps[i]
		l.on = on
		l.beam.visible = on
		l.ring.visible = on
		l.bulb.albedo_color = LIME if on else Color("39424f")

func shift(i: int, at: Vector3) -> void:
	lamps[i].at = at
	lamps[i].node.position = at

## Only the pillar and the ring, for a player who is lit.
func halo() -> int:
	var i := lamp(Vector3.ZERO)
	for child in lamps[i].node.get_children(): if child not in [lamps[i].beam,lamps[i].ring]: child.visible = false
	return i

func tape(from: Vector3, to: Vector3, tone := Color("f6f7f2"), width := .12) -> StandardMaterial3D:
	var box := BoxMesh.new()
	box.size = Vector3(width,.012,from.distance_to(to))
	var look := paint(tone,true)
	var node := _put(box,(from+to)*.5+Vector3.UP*.022,look,self,false)
	node.rotation.y = atan2(to.x-from.x,to.z-from.z)
	return look

## A plastic defender. Players and the ball do not go through it.
func dummy(at: Vector3, tone := Color("ffc61a"), yaw := 0.0) -> void:
	var foot := Node3D.new()
	foot.position = at
	foot.rotation.y = yaw
	add_child(foot)
	var skin := paint(tone)
	_put(tube(.30,.26,.07),Vector3(0,.035,0),paint(Color("20262f")),foot)
	var body := _put(tube(.17,.24,1.05),Vector3(0,.86,0),skin,foot)
	body.scale = Vector3(1,1,.55)
	for side: int in [-1,1]:
		var leg := _put(tube(.06,.09,.42,8),Vector3(side*.10,.25,0),skin,foot)
		leg.scale.z = .7
	if not shapes.has("head"):
		var ball := SphereMesh.new()
		ball.radius = .125
		ball.height = .27
		ball.radial_segments = 14
		ball.rings = 8
		shapes.head = ball
	_put(shapes.head,Vector3(0,1.58,0),skin,foot)
	dummies.append(at)

## Lights a part of the east goal, from one side of the middle to the other.
func goal(from: float, to: float) -> void:
	if pane == null:
		glow = paint(Color(LIME,.42),true,true)
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE
		pane = _put(quad,Vector3.ZERO,glow,self,false)
		pane.rotation.y = -PI/2
	pane.visible = from != to
	pane.position = Vector3(52.62,1.2,(from+to)*.5)
	pane.scale = Vector3(absf(to-from),2.36,1)

## Shows where to go next.
func point(at: Vector3) -> void:
	if arrow == null: arrow = _put(tube(0.0,.30,.6,4),at,paint(LIME,true),self,false)
	arrow.visible = at != Vector3.INF
	if arrow.visible: arrow.position = Vector3(at.x,2.0,at.z)

func _process(dt: float) -> void:
	time += dt
	if glow: glow.albedo_color.a = .36+.12*sin(time*5)
	if arrow and arrow.visible:
		arrow.position.y = 1.9+.16*sin(time*6)
		arrow.rotation.y += dt*2.4
	for l in lamps: if l.on: l.ring.scale = Vector3(1,.09,1)*(1.4+.10*sin(time*6))
	for c in cones:
		if c.down > 0 and c.down < 1:
			c.down = minf(1,c.down+dt*4.5)
			var axis: Vector3 = Vector3.UP.cross(c.way).normalized()
			c.node.basis = Basis(axis,c.down*1.38)
			c.node.position = c.at+c.way*c.down*.35+Vector3.UP*.10*c.down
