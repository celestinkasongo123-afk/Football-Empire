extends Node3D
## The hall of the gala: a stage with a screen, golden fins, a desk for the host,
## a plinth for the prize and rows of guests in the dark.

const Trophy = preload("res://world/trophy.gd")
const Props = preload("res://world/props.gd")
const NIGHT := Color("0a0d18")
const GOLD := Color("f3bf52")
const DESK := Vector3(-3.7,0,.35)
const PLINTH := Vector3(2.75,0,.25)
const SCREEN := Vector2(9.6,5.4)
var view := Camera3D.new()
var screen: MeshInstance3D
var prize: Node3D
var beams := []
var paper: Array[CPUParticles3D] = []
var clock := 0.0
var glow := 0.0	# how bright the hall is, rises when somebody has won
var hall: Array[StandardMaterial3D] = []

static func suit(tone := Color("14151b")) -> Dictionary:
	return {"formal":true,"plain":true,"names":false,"shirt":tone,"arms":tone,"trim":tone,"weave_ink":tone,"shorts":Color("17181d"),"socks":Color("17181d"),"collar":Color("eef0f4"),"accent":Color("eef0f4"),"neck":2,"pattern":"plain","cuff":1}

func build(picture: Texture2D) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("04050b")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8f9cc8")
	env.ambient_light_energy = .30
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.08
	view.environment = env
	view.fov = 38
	add_child(view)
	for item in [[Vector3(-38,150,0),.95,"ffe9cc"],[Vector3(-14,-38,0),.62,"9db8ff"],[Vector3(-20,38,0),.45,"ffcf86"]]:
		var lamp := DirectionalLight3D.new()
		lamp.rotation_degrees = item[0]
		lamp.light_energy = item[1]
		lamp.light_color = Color(item[2])
		add_child(lamp)
	_floor()
	_wall(picture)
	_desk()
	_plinth()
	_guests()
	for i in 8: _beam(Vector3(-7.4+i*2.1,7.6,-3.4),i)
	for side in [-1.0,1.0]: paper.append(_paper(Vector3(side*4.6,6.8,-.5)))

func _put(node: Node3D, at: Vector3, turn := Vector3.ZERO) -> Node3D:
	node.position = at
	node.rotation = turn
	add_child(node)
	return node

func _floor() -> void:
	# A dark, polished floor with the light of the screen lying on it.
	var top := Props.box(Vector3(17,.30,8.2),Color("0c0f1b"),.16)
	top.material_override.metallic = .35
	top.material_override.metallic_specular = .8
	_put(top,Vector3(0,-.15,-1.2))
	for step in 3:
		var stair := Props.box(Vector3(17+step*.5,.12,.42),Color("10131f"),.3)
		_put(stair,Vector3(0,-.28-step*.13,3.05+step*.40))
		_put(Props.box(Vector3(17+step*.5,.012,.02),GOLD,.4,1.5),Vector3(0,-.215-step*.13,3.262+step*.40))
	_put(Props.box(Vector3(60,.1,40),Color("06070d"),.9),Vector3(0,-.85,18))
	var shine := MeshInstance3D.new()
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(13,6.2)
	shine.mesh = sheet
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var fade := GradientTexture2D.new()
	fade.gradient = Gradient.new()
	fade.gradient.set_color(0,Color(.30,.36,.62,.55))
	fade.gradient.set_color(1,Color(0,0,0,0))
	fade.fill = GradientTexture2D.FILL_RADIAL
	fade.fill_from = Vector2(.5,0)
	fade.fill_to = Vector2(.5,1)
	m.albedo_texture = fade
	shine.material_override = m
	hall.append(m)
	_put(shine,Vector3(0,.004,-1.2))

func _wall(picture: Texture2D) -> void:
	screen = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = SCREEN
	screen.mesh = quad
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = picture
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	screen.material_override = m
	_put(screen,Vector3(0,3.55,-4.6))
	for y in [-1,1]: _put(Props.box(Vector3(SCREEN.x+.16,.05,.14),GOLD,.35,.55),Vector3(0,3.55+y*(SCREEN.y*.5+.045),-4.58))
	for x in [-1,1]: _put(Props.box(Vector3(.05,SCREEN.y+.14,.14),GOLD,.35,.55),Vector3(x*(SCREEN.x*.5+.045),3.55,-4.58))
	_put(Props.box(Vector3(60,18,.2),Color("0a0d1a"),.9),Vector3(0,7,-6.2))
	# Fins on both sides, every second one with a line of light.
	for side in [-1,1]:
		for i in 9:
			var x: float = side*(5.55+i*.62)
			var tall := 7.6-i*.34
			_put(Props.box(Vector3(.17,tall,.62),Color("151a30").lerp(Color("2a1c16"),.35),.5),Vector3(x,tall*.5,-4.3+i*.26),Vector3(0,-side*.38,0))
			if i%2 == 0:
				var line := Props.box(Vector3(.022,tall*.92,.022),Color("ffcf74"),.3,1.9)
				hall.append(line.material_override)
				_put(line,Vector3(x-side*.10,tall*.5,-3.94+i*.26))

func _desk() -> void:
	var node := Node3D.new()
	var body := Trophy.lathe([Vector2(0,0),Vector2(.30,0),Vector2(.30,.04),Vector2(.11,.10),Vector2(.09,.86),Vector2(.26,1.04),Vector2(.27,1.10),Vector2(0,1.10)],36)
	var shell := MeshInstance3D.new()
	shell.mesh = body
	shell.material_override = Props.plain(Color("141828"),.25)
	node.add_child(shell)
	var ring := MeshInstance3D.new()
	ring.mesh = Trophy.lathe([Vector2(.268,1.055),Vector2(.280,1.06),Vector2(.280,1.08),Vector2(.268,1.085)],36)
	ring.material_override = Props.plain(GOLD,.3,1.2)
	node.add_child(ring)
	for x in [-.05,.05]:
		var mike := MeshInstance3D.new()
		mike.mesh = Trophy.tube([Vector3(x,1.10,-.05),Vector3(x,1.20,-.02),Vector3(x*.8,1.27,.08)],.0045,8,5,0.0)
		mike.material_override = Props.plain(Color("090a0e"),.4)
		node.add_child(mike)
	_put(node,DESK+Vector3(0,0,.42))

func _plinth() -> void:
	var base := MeshInstance3D.new()
	base.mesh = Trophy.lathe([Vector2(0,0),Vector2(.27,0),Vector2(.27,.05),Vector2(.17,.09),Vector2(.15,.96),Vector2(.22,1.02),Vector2(.22,1.06),Vector2(0,1.06)],8,true)
	base.material_override = Props.plain(Color("161a2c"),.22)
	_put(base,PLINTH)
	var ring := MeshInstance3D.new()
	ring.mesh = Trophy.lathe([Vector2(.205,1.03),Vector2(.232,1.035),Vector2(.232,1.052),Vector2(.205,1.056)],8,true)
	ring.material_override = Props.plain(GOLD,.3,1.3)
	_put(ring,PLINTH)
	prize = Trophy.make("ball")
	prize.scale = Vector3.ONE*1.15
	_put(prize,PLINTH+Vector3.UP*1.06)

## Heads and shoulders in rows, seen against the light of the stage.
func _guests() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.append_from(Trophy.lathe([Vector2(0,.0),Vector2(.23,.0),Vector2(.24,.30),Vector2(.20,.42),Vector2(.07,.50),Vector2(.055,.56),Vector2(.095,.62),Vector2(.105,.72),Vector2(.085,.81),Vector2(0,.845)],14),0,Transform3D(Basis().scaled(Vector3(1,1,.62)),Vector3.ZERO))
	var mesh := tool.commit()
	var crowd := MultiMesh.new()
	crowd.transform_format = MultiMesh.TRANSFORM_3D
	crowd.use_colors = true
	crowd.mesh = mesh
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var spots := []
	for row in 13:
		for i in 26+row:
			var x := (i-(25+row)*.5)*.66+rng.randf_range(-.05,.05)
			if absf(x) < .55: continue	# the aisle
			spots.append(Vector3(x,-.80+row*.13+rng.randf_range(-.04,.05),6.4+row*.98))
	crowd.instance_count = spots.size()
	for i in spots.size():
		crowd.set_instance_transform(i,Transform3D(Basis(Vector3.UP,rng.randf_range(-.3,.3)).scaled(Vector3.ONE*rng.randf_range(.94,1.06)),spots[i]))
		crowd.set_instance_color(i,[Color("0b0c12"),Color("10131d"),Color("1b1016"),Color("0d1520"),Color("1c1a18")][rng.randi()%5])
	var node := MultiMeshInstance3D.new()
	node.multimesh = crowd
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = .8
	m.rim_enabled = true
	m.rim = .5
	node.material_override = m
	add_child(node)

func _beam(from: Vector3, i: int) -> void:
	var cone := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = .05
	mesh.bottom_radius = .85
	mesh.height = 9.0
	mesh.radial_segments = 24
	mesh.rings = 1
	mesh.cap_top = false
	mesh.cap_bottom = false
	cone.mesh = mesh
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = false
	var fade := GradientTexture2D.new()
	fade.gradient = Gradient.new()
	fade.gradient.set_color(0,(GOLD if i%2 else Color("7fa2ff"))*Color(1,1,1,.085))
	fade.gradient.set_color(1,Color(0,0,0,0))
	fade.fill_from = Vector2(0,0)
	fade.fill_to = Vector2(0,1)
	m.albedo_texture = fade
	cone.material_override = m
	var pivot := Node3D.new()
	cone.position = Vector3(0,-4.5,0)
	pivot.add_child(cone)
	_put(pivot,from)
	beams.append(pivot)
	hall.append(m)

func _paper(at: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 420
	p.lifetime = 6.0
	p.emitting = false
	var sheet := QuadMesh.new()
	sheet.size = Vector2(.07,.045)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.metallic = .6
	m.roughness = .3
	m.emission_enabled = true
	m.emission = Color(.28,.20,.07)
	sheet.material = m
	p.mesh = sheet
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(4.6,.4,1.7)
	p.direction = Vector3.DOWN
	p.spread = 40
	p.initial_velocity_max = .6
	p.gravity = Vector3(0,-1.1,0)
	p.particle_flag_rotate_y = true
	p.angle_min = -180
	p.angle_max = 180
	p.angular_velocity_min = -380
	p.angular_velocity_max = 380
	var tones := Gradient.new()
	tones.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	tones.offsets = PackedFloat32Array([0,.45,.75])
	tones.colors = PackedColorArray([Color("f6c65a"),Color("fff0c0"),Color("b57d22")])
	p.color_initial_ramp = tones
	_put(p,at)
	return p

func tick(dt: float) -> void:
	clock += dt
	for i in beams.size():
		beams[i].rotation = Vector3(-.62+.16*sin(clock*.31+i*.9),0,.34*sin(clock*.23+i*1.7))
	if is_instance_valid(prize): prize.rotation.y += dt*.5
