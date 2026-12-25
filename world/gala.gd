extends Node3D
## The halls of the award nights: a stage with a screen, a desk for the host, a plinth
## for the prize and rows of seats. Four looks share one plan: golden fins for the
## Ballon d'Or, rings of light for The Best, a sky of stars for UEFA and slats in the
## colours of the league. A photo wall stands next door.

const Suit := preload("res://world/suit.gd")
const Trophy = preload("res://world/trophy.gd")
const Props = preload("res://world/props.gd")
const NIGHT := Color("0a0d18")
const GOLD := Color("f3bf52")
const DESK := Vector3(-3.7,0,.35)
const PLINTH := Vector3(2.75,0,.25)
const SCREEN := Vector2(9.6,5.4)
const GROUND := -.80	# floor of the hall below the stage
const WALL := Vector3(60,0,0)	# the photo wall
const LOOKS := {"ballon":["f3bf52","7fa2ff","0c0f1b","04050b"],"best":["8fd0ff","ff6ad5","0b1024","03040c"],"uefa":["58a6ff","3fe0c8","08122e","020617"],"league":["f3bf52","ffffff","0c0f1b","04050b"]}
var accent := GOLD
var second := Color("7fa2ff")
var base := Color("0c0f1b")
var look := "ballon"
var backdrop: StandardMaterial3D
var flash: OmniLight3D
var seats := []	# [place of a guest, row]
var view := Camera3D.new()
var screen: MeshInstance3D
var prize: Node3D = null
var beams := []
var paper: Array[CPUParticles3D] = []
var clock := 0.0
var glow := 0.0	# how bright the hall is, rises when somebody has won
var hall: Array[StandardMaterial3D] = []

## What somebody wears tonight, as a kit for an athlete.
static func suit(person: Dictionary) -> Dictionary:
	var worn: Dictionary = Suit.own(person) if int(person.get("id",0)) == 10 and person.get("created",person.has("suit")) else Suit.taste(absi(int(person.get("id",0))))
	return {"suit":worn,"plain":true,"names":false}

func build(picture: Texture2D, what := "ballon", tones := []) -> void:
	look = what
	var colours: Array = LOOKS[what]
	accent = Color(colours[0])
	second = Color(colours[1])
	base = Color(colours[2])
	if tones.size() >= 2:
		accent = tones[0] if tones[0].get_luminance() > .18 else tones[0].lightened(.45)
		second = Color.WHITE.lerp(accent,.35)
		base = tones[1].darkened(.72)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(colours[3])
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
	_seats()
	_guests()
	_photo_wall()
	for i in 8: _beam(Vector3(-7.4+i*2.1,7.6,-3.4),i)
	for side in [-1.0,1.0]: paper.append(_paper(Vector3(side*4.6,6.8,-.5)))

func _put(node: Node3D, at: Vector3, turn := Vector3.ZERO) -> Node3D:
	node.position = at
	node.rotation = turn
	add_child(node)
	return node

func _floor() -> void:
	# A dark, polished floor with the light of the screen lying on it.
	var top := Props.box(Vector3(17,.30,8.2),base,.16)
	top.material_override.metallic = .35
	top.material_override.metallic_specular = .8
	_put(top,Vector3(0,-.15,-1.2))
	for step in 3:
		var stair := Props.box(Vector3(17+step*.5,.12,.42),Color("10131f"),.3)
		_put(stair,Vector3(0,-.28-step*.13,3.05+step*.40))
		_put(Props.box(Vector3(17+step*.5,.012,.02),accent,.4,1.5),Vector3(0,-.215-step*.13,3.262+step*.40))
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
	for y in [-1,1]: _put(Props.box(Vector3(SCREEN.x+.16,.05,.14),accent,.35,.55),Vector3(0,3.55+y*(SCREEN.y*.5+.045),-4.58))
	for x in [-1,1]: _put(Props.box(Vector3(.05,SCREEN.y+.14,.14),accent,.35,.55),Vector3(x*(SCREEN.x*.5+.045),3.55,-4.58))
	_put(Props.box(Vector3(60,18,.2),Color("0a0d1a"),.9),Vector3(0,7,-6.2))
	match look:
		"best": _rings()
		"uefa": _stars()
		"league": _slats()
		_: _fins()

func _fins() -> void:
	# Fins on both sides, every second one with a line of light.
	for side in [-1,1]:
		for i in 9:
			var x: float = side*(5.55+i*.62)
			var tall := 7.6-i*.34
			_put(Props.box(Vector3(.17,tall,.62),Color("151a30").lerp(Color("2a1c16"),.35),.5),Vector3(x,tall*.5,-4.3+i*.26),Vector3(0,-side*.38,0))
			if i%2 == 0: _line(Vector3(.022,tall*.92,.022),Vector3(x-side*.10,tall*.5,-3.94+i*.26),Color("ffcf74"))

func _line(size: Vector3, at: Vector3, tint: Color, glow := 1.9, turn := Vector3.ZERO) -> void:
	var line := Props.box(size,tint,.3,glow)
	hall.append(line.material_override)
	_put(line,at,turn)

## Large rings of light that cross behind the stage.
func _rings() -> void:
	for item in [[Vector3(-7.2,3.4,-5.2),4.2,.10,accent],[Vector3(7.6,4.4,-5.4),5.0,.12,accent],[Vector3(-9.8,5.6,-4.2),3.0,.06,second],[Vector3(10.6,2.2,-4.0),2.6,.06,second],[Vector3(-5.6,7.8,-5.6),2.4,.05,Color.WHITE],[Vector3(6.2,8.2,-5.6),2.0,.05,Color.WHITE]]:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = item[1]-item[2]
		torus.outer_radius = item[1]+item[2]
		torus.rings = 96
		torus.ring_segments = 8
		ring.mesh = torus
		ring.material_override = Props.plain(item[3],.3,1.35)
		hall.append(ring.material_override)
		_put(ring,item[0],Vector3(PI/2-.12,0,.2))
	for side in [-1,1]:
		for i in 5: _put(Props.box(Vector3(.9,8.0-i*.5,.10),base.lightened(.05+.02*i),.4),Vector3(side*(6.2+i*1.15),4.0-i*.25,-4.9+i*.55),Vector3(0,-side*.5,0))

## Points of light like a night sky, a few of them stars.
func _stars() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var dots := MultiMesh.new()
	dots.transform_format = MultiMesh.TRANSFORM_3D
	dots.use_colors = true
	var ball := SphereMesh.new()
	ball.radius = .022
	ball.height = .044
	ball.radial_segments = 8
	ball.rings = 4
	dots.mesh = ball
	dots.instance_count = 420
	for i in 420:
		var x := rng.randf_range(-15,15)
		dots.set_instance_transform(i,Transform3D(Basis().scaled(Vector3.ONE*rng.randf_range(.4,1.5)),Vector3(x,rng.randf_range(.4,10.5),-5.9+absf(x)*.12)))
		dots.set_instance_color(i,[Color.WHITE,accent,second][rng.randi()%3])
	var node := MultiMeshInstance3D.new()
	node.multimesh = dots
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	node.material_override = m
	add_child(node)
	for side in [-1,1]:
		for i in 6:
			var star := MeshInstance3D.new()
			star.mesh = Trophy.star(.34+.10*(i%3),.10)
			star.material_override = Props.plain([accent,Color.WHITE,second][i%3],.3,.9)
			_put(star,Vector3(side*(6.0+i*.95),1.6+fmod(i*2.3,5.2),-4.9+i*.45),Vector3(0,-side*.35,.3*i))

## Upright slats in the colours of the league.
func _slats() -> void:
	for side in [-1,1]:
		for i in 14:
			var x: float = side*(5.3+i*.44)
			var tall := 5.2+1.6*sin(i*.9)+1.2*sin(i*.37+1.0)
			_put(Props.box(Vector3(.30,tall,.14),base.lightened(.10).lerp(accent.darkened(.55),.28+.22*(i%3)),.45),Vector3(x,tall*.5,-4.7+i*.17),Vector3(0,-side*.30,0))
			if i%3 == 1: _line(Vector3(.30,.030,.15),Vector3(x,tall,-4.7+i*.17),accent,1.5,Vector3(0,-side*.30,0))
			if i%3 == 2: _line(Vector3(.024,tall*.86,.02),Vector3(x,tall*.5,-4.60+i*.17),second,1.1,Vector3(0,-side*.30,0))

func _desk() -> void:
	var node := Node3D.new()
	var body := Trophy.lathe([Vector2(0,0),Vector2(.30,0),Vector2(.30,.04),Vector2(.11,.10),Vector2(.09,.86),Vector2(.26,1.04),Vector2(.27,1.10),Vector2(0,1.10)],36)
	var shell := MeshInstance3D.new()
	shell.mesh = body
	shell.material_override = Props.plain(Color("141828"),.25)
	node.add_child(shell)
	var ring := MeshInstance3D.new()
	ring.mesh = Trophy.lathe([Vector2(.268,1.055),Vector2(.280,1.06),Vector2(.280,1.08),Vector2(.268,1.085)],36)
	ring.material_override = Props.plain(accent,.3,1.2)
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
	ring.material_override = Props.plain(accent,.3,1.3)
	_put(ring,PLINTH)

## Two rows of armchairs for people one can recognize.
func _seats() -> void:
	var velvet := Color("5a1420").lerp(base.lightened(.12),.55)
	for row in 2:
		for i in 8:
			var x := (.92+(i%4)*.76)*(-1.0 if i < 4 else 1.0)
			var at := Vector3(x,GROUND,5.05+row*1.20)
			seats.append([at,row])
			_put(Props.box(Vector3(.56,.16,.52),velvet,.85),at+Vector3(0,.37,.06))
			_put(Props.box(Vector3(.56,.62,.12),velvet.darkened(.15),.85),at+Vector3(0,.72,.36),Vector3(.14,0,0))
			for side in [-1,1]: _put(Props.box(Vector3(.07,.58,.50),Color("14141a"),.5),at+Vector3(side*.315,.29,.08))
	# The hall behind them is dark, a door stands open far away.
	_put(Props.box(Vector3(40,12,.3),base.darkened(.35),.95),Vector3(0,5,21))
	for x in [-9.0,-3.0,3.0,9.0]: _put(Props.box(Vector3(.05,5.5,.05),accent,.4,.5),Vector3(x,3.0,20.7))

## Where the press takes its pictures.
func _photo_wall() -> void:
	var wall := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(7.8,4.3875)
	wall.mesh = quad
	backdrop = StandardMaterial3D.new()
	backdrop.roughness = .75
	backdrop.metallic_specular = .25
	backdrop.albedo_color = Color(.86,.86,.88)
	backdrop.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	wall.material_override = backdrop
	_put(wall,WALL+Vector3(-.4,1.90,-.75))
	_put(Props.box(Vector3(12,.1,6),Color("1a1c24"),.6),WALL+Vector3(0,-.05,1.6))
	flash = OmniLight3D.new()
	flash.light_energy = 0.0
	flash.omni_range = 7.0
	flash.position = WALL+Vector3(.7,2.1,2.4)
	add_child(flash)

## One guest, head and shoulders and arms, in five materials.
static func _guest_mesh(gown: bool) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var put := func(mesh: Mesh, part: int, at: Transform3D):
		var arrays := mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var index = arrays[Mesh.ARRAY_INDEX]
		var turn := at.basis.inverse().transposed()
		for k in (index.size() if index != null and index.size() else verts.size()):
			var v: int = index[k] if index != null and index.size() else k
			tool.set_color(Color(part*.25,0,0))
			tool.set_normal((turn*normals[v]).normalized())
			tool.add_vertex(at*verts[v])
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 16
	ball.rings = 9
	var egg := func(part: int, size: Vector3, at: Vector3): put.call(ball,part,Transform3D(Basis().scaled(size),at))
	var slim := .86 if gown else 1.0
	var trunk := [Vector2(.17,.0),Vector2(.19,.18),Vector2(.222,.33),Vector2(.205,.44),Vector2(.15,.50),Vector2(.062,.535)]
	put.call(Trophy.lathe(trunk,18),0,Transform3D(Basis().scaled(Vector3(1.06*slim,1,.60*slim)),Vector3.ZERO))
	for side in [-1.0,1.0]: put.call(Trophy.tube([Vector3(side*.205*slim,.44,0),Vector3(side*.250*slim,.30,-.01),Vector3(side*.235*slim,.10,-.06),Vector3(side*.14,.02,-.22)],.056*slim,8,3,.3),1 if gown else 0,Transform3D.IDENTITY)
	# The opening of the jacket or the neckline lies on the chest.
	var line := []
	for k in 9:
		var y := lerpf(.27 if not gown else .36,.530,k/8.0)
		var r := .0
		for p in trunk.size()-1: if y >= trunk[p].y and y <= trunk[p+1].y: r = lerpf(trunk[p].x,trunk[p+1].x,(y-trunk[p].y)/(trunk[p+1].y-trunk[p].y))
		var half := minf(lerpf(.003,.070 if not gown else .125,k/8.0),r*.92)
		var row := []
		for x in [-1.0,-.5,0.0,.5,1.0]: row.append(Vector3(x*half,y,-(sqrt(maxf(0.0,r*r-pow(x*half/(1.06*slim),2.0)))*.60*slim+.005)))
		line.append(row)
	for k in 8:
		for n in 4:
			for corner in [[k,n],[k+1,n+1],[k+1,n],[k,n],[k,n+1],[k+1,n+1]]:
				tool.set_color(Color(.25 if gown else .75,0,0))
				tool.set_normal(Vector3(0,.15,-1).normalized())
				tool.add_vertex(line[corner[0]][corner[1]])
	if not gown: for side in [-1.0,1.0]: egg.call(4,Vector3(.024,.013,.009),Vector3(side*.022,.497,-.098))
	put.call(Trophy.lathe([Vector2(.058*slim,.49),Vector2(.050*slim,.56),Vector2(.052*slim,.62)],12),1,Transform3D.IDENTITY)
	egg.call(1,Vector3(.077*lerpf(slim,1.0,.6),.111,.094),Vector3(0,.695,-.012))
	for side in [-1.0,1.0]: egg.call(1,Vector3(.011,.025,.016),Vector3(side*.078,.690,.002))
	egg.call(1,Vector3(.012,.020,.018),Vector3(0,.682,-.102))
	egg.call(2,Vector3(.0835,.080,.099),Vector3(0,.749,.012))
	egg.call(2,Vector3(.0800,.090,.074),Vector3(0,.712,.040))
	if gown:
		# Long hair down to the shoulders, or tied up for the evening.
		egg.call(2,Vector3(.088,.150,.062),Vector3(0,.655,.052))
		for side in [-1.0,1.0]: egg.call(2,Vector3(.020,.125,.040),Vector3(side*.082,.655,.000))
	# Shadows where the eyes, the brows and the mouth are.
	for side in [-1.0,1.0]:
		egg.call(4,Vector3(.0125,.0062,.006),Vector3(side*.030,.706,-.0985))
		egg.call(2,Vector3(.0170,.0040,.006),Vector3(side*.031,.7240,-.0985))
	egg.call(4,Vector3(.019,.0032,.006),Vector3(0,.643,-.0965))
	return tool.commit()

## People in rows. The light of the hall gets weaker towards the back.
func _guests() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var spots := [[],[]]
	var velvet := Color("5a1420").lerp(base.lightened(.12),.55)
	for row in 10:
		var y := GROUND+.34+row*.13
		var z := 7.55+row*1.06
		var dark := lerpf(.80,.20,row/9.0)
		for side in [-1.0,1.0]: _put(Props.box(Vector3(9.4+row*.3,.56,.10),velvet.darkened(1.0-dark),.9),Vector3(side*(5.35+row*.15),y+.12,z+.27))
		for i in 13:
			for side in [-1.0,1.0]:
				if rng.randf() < .05: continue
				spots[1 if rng.randf() < .40 else 0].append([Vector3(side*(.98+i*.70)+rng.randf_range(-.05,.05),y+rng.randf_range(-.03,.04),z),dark])
	for gown in 2:
		var crowd := MultiMesh.new()
		crowd.transform_format = MultiMesh.TRANSFORM_3D
		crowd.use_custom_data = true
		# The Compatibility renderer multiplies the colours of the mesh by those of the
		# instance, also when nobody has set any.
		crowd.use_colors = true
		crowd.mesh = _guest_mesh(gown == 1)
		crowd.instance_count = spots[gown].size()
		for i in spots[gown].size():
			var at: Vector3 = spots[gown][i][0]
			crowd.set_instance_transform(i,Transform3D(Basis(Vector3.UP,rng.randf_range(-.25,.25)+at.x*.03).scaled(Vector3.ONE*rng.randf_range(.95,1.05)*(.95 if gown else 1.0)),at))
			crowd.set_instance_color(i,Color.WHITE)
			crowd.set_instance_custom_data(i,Color(rng.randf(),pow(rng.randf(),1.5),rng.randf(),spots[gown][i][1]*rng.randf_range(.85,1.1)))
		var node := MultiMeshInstance3D.new()
		node.multimesh = crowd
		var m := ShaderMaterial.new()
		m.shader = preload("res://world/shaders/guests.gdshader")
		m.set_shader_parameter("gowns",gown == 1)
		node.material_override = m
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	fade.gradient.set_color(0,(accent if i%2 else second)*Color(1,1,1,.085))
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
	tones.colors = PackedColorArray([accent,accent.lerp(Color.WHITE,.65),accent.darkened(.35)])
	p.color_initial_ramp = tones
	_put(p,at)
	return p

## The prize of the night on its plinth.
func present(kind: String, digits := "") -> void:
	if is_instance_valid(prize): prize.queue_free()
	prize = Trophy.make(kind,[],digits)
	prize.scale = Vector3.ONE*size_of(prize)
	_put(prize,PLINTH+Vector3.UP*1.06)

## Small prizes are made a little larger, so that they can be seen in two hands.
static func size_of(cup: Node3D) -> float: return clampf(.42/cup.height,.92,1.22)

func shoot() -> void: flash.light_energy = 5.0

func tick(dt: float) -> void:
	clock += dt
	flash.light_energy = maxf(0.0,flash.light_energy-dt*26.0)
	for i in beams.size():
		beams[i].rotation = Vector3(-.62+.16*sin(clock*.31+i*.9),0,.34*sin(clock*.23+i*1.7))
	if is_instance_valid(prize) and prize.get_parent() == self and not prize.has_meta("held"): prize.rotation.y += dt*.5
