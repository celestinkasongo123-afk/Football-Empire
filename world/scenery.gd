extends Node3D
## The places of the cutscenes: a television studio, a press conference, a printing hall,
## a square full of people, a painted wall, a living room, a small pitch between houses,
## the tunnel, the dressing room, a street with an open bus and a training ground at dawn.
##
## Everything is built from boxes, the players of the match and the supporters of the
## stadium. `make()` puts up a place, `tick()` moves people and camera through one shot.

const Athlete = preload("res://world/athlete.gd")
const Props = preload("res://world/props.gd")
const Trophy = preload("res://world/trophy.gd")
const Hall = preload("res://world/gala.gd")
const Crowd = preload("res://world/crowd.gd")
const Style = preload("res://ui/style.gd")
const FACES := {"presenter":{"id":7411,"name":"Presenter","number":1,"age":41,"position":"CM","skin":0,"hair":0,"height_cm":178,"weight_kg":72},
	"expert":{"id":9023,"name":"Expert","number":1,"age":57,"position":"CB","skin":1,"hair":0,"height_cm":184,"weight_kg":88}}

var kind := ""
var view := Camera3D.new()
var clock := 0.0
var people := {}	# name to athlete
var crowds := []
var flags := []
var flash: OmniLight3D
var next_flash := .4
var papers := []	# sheets on the belts of the printing hall
var rollers := []
var heads := []		# people on the sofa
var paper: Array = []
var ball: Node3D
var cup: Node3D
var ctx := {}
var rng := RandomNumberGenerator.new()

## what: name of the place. more: who, kit, one, two (colours), screen, front, wall (textures),
## prize (kind of trophy) and seed.
func make(what: String, more: Dictionary) -> void:
	kind = {"kids":"kidspitch"}.get(what,what)
	ctx = more
	# White walls and white buses are too bright for a camera.
	ctx.deep = ctx.one if ctx.one.get_luminance() < .62 else ctx.two if ctx.two.get_luminance() < .62 else Color("23407c")
	rng.seed = more.get("seed",3)
	add_child(view)
	view.current = true
	view.near = .08
	view.far = 220.0
	call("_"+{"screen":"studio","expert":"studio"}.get(kind,kind))

# ---- pieces ----

func _box(size: Vector3, at: Vector3, tint: Color, rough := .8, glow := 0.0, turn := Vector3.ZERO) -> MeshInstance3D:
	var node := Props.box(size,tint,rough,glow)
	node.position = at
	node.rotation = turn
	add_child(node)
	return node

func _post(r: float, tall: float, at: Vector3, tint: Color, glow := 0.0, turn := Vector3.ZERO) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = r
	mesh.bottom_radius = r
	mesh.height = tall
	mesh.radial_segments = 20
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = Props.plain(tint,.5,glow)
	node.position = at
	node.rotation = turn
	add_child(node)
	return node

## A flat picture. `bright` pictures light themselves, like a screen.
func _sheet(size: Vector2, at: Vector3, image: Texture2D, bright := true, turn := Vector3.ZERO) -> MeshInstance3D:
	var mesh := QuadMesh.new()
	mesh.size = size
	var m := StandardMaterial3D.new()
	m.albedo_texture = image
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if bright else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	m.roughness = .9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = m
	node.position = at
	node.rotation = turn
	add_child(node)
	return node

func _sun(turn: Vector3, power: float, tint: Color, shadow := false) -> void:
	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = turn
	lamp.light_energy = power
	lamp.light_color = tint
	lamp.shadow_enabled = shadow
	lamp.directional_shadow_max_distance = 26.0
	add_child(lamp)

func _lamp(at: Vector3, power: float, reach: float, tint: Color) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_energy = power
	lamp.omni_range = reach
	lamp.light_color = tint
	add_child(lamp)
	return lamp

func _air(sky: Color, rest: Color, power: float, fog := 0.0) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = rest
	env.ambient_light_energy = power
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	if fog > 0:
		env.fog_enabled = true
		env.fog_light_color = sky
		env.fog_density = fog
		env.fog_sky_affect = 0.0
	view.environment = env

func _man(name_: String, who: Dictionary, kit: Dictionary, at: Vector3, yaw := 0.0, near := true) -> Node3D:
	var p = Athlete.new()
	add_child(p)
	p.cinematic = near
	var custom := who.has("skin")
	p.setup(0,int(who.get("number",10)),int(who.skin) if custom else -1,int(who.get("hair",0)) if custom else -1,int(who.get("boots",0)) if custom else -1,who.merged({"kit":kit},true),name_ == "star" and who.get("position","") == "GK")
	p.position = at
	p.rotation.y = PI+yaw
	p.last_position = at
	p.last_yaw = p.rotation.y
	p.watch = 0.0
	people[name_] = p
	return p

func _suit(id: int) -> Dictionary: return {"suit":preload("res://world/suit.gd").taste(id,false),"plain":true,"shirt":Color("20242e"),"trim":Color("20242e"),"shorts":Color("20242e"),"socks":Color("20242e")}

## Supporters on a floor, everybody facing +Z. area: x, z, width, depth.
func _people(area: Rect2, step: Vector2, shade := 1.0, rise := 0.0) -> void:
	var spots := {"at":[],"away":[],"kop":[],"shade":[]}
	var row := 0
	var z := area.position.y
	while z < area.end.y:
		var x := area.position.x+(step.x*.5 if row%2 else 0.0)
		while x < area.end.x:
			if rng.randf() < .93:
				spots.at.append(Vector3(x+rng.randf_range(-.12,.12),rise*(area.end.y-z)+rng.randf_range(-.06,.04),z+rng.randf_range(-.12,.12)))
				spots.away.append(0)
				spots.kop.append(rng.randf() < .8)
				spots.shade.append(shade)
			x += step.x
		z += step.y
		row += 1
	var crowd = Crowd.new()
	add_child(crowd)
	crowd.fill(spots,[ctx.one,ctx.two],rng)
	crowds.append(crowd)

## Heads and shoulders in the foreground, seen from behind.
func _backs(spots: Array, dark := .35, who := -1) -> void:
	for gown in 2:
		var mine := range(spots.size()).filter(func(i): return ((i*7+i/3)%3 == 0) == (gown == 1) if who < 0 else gown == who)
		if mine.is_empty(): continue
		var crowd := MultiMesh.new()
		crowd.transform_format = MultiMesh.TRANSFORM_3D
		crowd.use_custom_data = true
		crowd.use_colors = true
		crowd.mesh = Hall._guest_mesh(gown == 1)
		crowd.instance_count = mine.size()
		for n in mine.size():
			crowd.set_instance_transform(n,Transform3D(Basis(Vector3.UP,rng.randf_range(-.3,.3)),spots[mine[n]]))
			crowd.set_instance_color(n,Color.WHITE)
			crowd.set_instance_custom_data(n,Color(rng.randf(),pow(rng.randf(),1.5),rng.randf(),dark))
		var node := MultiMeshInstance3D.new()
		node.multimesh = crowd
		var m := ShaderMaterial.new()
		m.shader = preload("res://world/shaders/guests.gdshader")
		m.set_shader_parameter("gowns",gown == 1)
		node.material_override = m
		add_child(node)
		heads.append(node)

func _confetti(at: Vector3, room: Vector3, amount := 420) -> void:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 7.0
	p.preprocess = 5.0
	var sheet := QuadMesh.new()
	sheet.size = Vector2(.10,.065)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = .4
	m.emission_enabled = true
	m.emission = Color(.14,.14,.14)
	sheet.material = m
	p.mesh = sheet
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = room
	p.gravity = Vector3(.12,-1.1,0)
	p.initial_velocity_max = .5
	p.spread = 180
	p.particle_flag_rotate_y = true
	p.angle_min = -180
	p.angle_max = 180
	p.angular_velocity_min = -380
	p.angular_velocity_max = 380
	var tones := Gradient.new()
	tones.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	tones.offsets = PackedFloat32Array([0,.35,.62,.85])
	tones.colors = PackedColorArray([ctx.one,ctx.two,Color("ffd35c"),Color.WHITE])
	p.color_initial_ramp = tones
	p.position = at
	add_child(p)
	paper.append(p)

## A smoking red light.
func _flare(at: Vector3) -> void:
	var lamp := _lamp(at,2.2,7.0,Color("ff5a3c"))
	flags.append([lamp,"flare",rng.randf()*9.0])
	var p := CPUParticles3D.new()
	p.amount = 46
	p.lifetime = 3.4
	p.preprocess = 3.0
	var puff := QuadMesh.new()
	puff.size = Vector2(1.5,1.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(.5,.5)
	soft.fill_to = Vector2(1,.5)
	soft.gradient = Gradient.new()
	soft.gradient.set_color(0,Color(1,1,1,.42))
	soft.gradient.set_color(1,Color(1,1,1,0))
	m.albedo_texture = soft
	puff.material = m
	p.mesh = puff
	p.direction = Vector3(.3,1,0)
	p.spread = 14
	p.initial_velocity_min = .9
	p.initial_velocity_max = 1.7
	p.gravity = Vector3(.2,.12,0)
	p.scale_amount_min = .6
	p.scale_amount_max = 1.5
	var fade := Gradient.new()
	fade.set_color(0,Color(1,.42,.26,.75))
	fade.set_color(1,Color(.55,.38,.40,0))
	p.color_ramp = fade
	p.position = at
	add_child(p)

func _flag(at: Vector3, big := 1.0) -> void:
	var pole := Node3D.new()
	pole.position = at
	add_child(pole)
	var stick := Props.box(Vector3(.03,2.6*big,.03),Color("b9a78a"),.7)
	stick.position.y = 1.3*big
	pole.add_child(stick)
	for half in 2:
		var cloth := MeshInstance3D.new()
		var mesh := PlaneMesh.new()
		mesh.orientation = PlaneMesh.FACE_Z
		mesh.size = Vector2(1.7,.55)*big
		mesh.subdivide_width = 12
		cloth.mesh = mesh
		var m := ShaderMaterial.new()
		m.shader = _wave()
		m.set_shader_parameter("tint",ctx.one if half == 0 else ctx.two)
		m.set_shader_parameter("phase",at.x*1.7+at.z)
		m.set_shader_parameter("wide",1.7*big)
		cloth.material_override = m
		cloth.position = Vector3(.87*big,(2.30-half*.55)*big,0)
		pole.add_child(cloth)
	flags.append([pole,"flag",rng.randf()*9.0])

static var wave_shader: Shader
static func _wave() -> Shader:
	if wave_shader == null:
		wave_shader = Shader.new()
		wave_shader.code = """shader_type spatial;
render_mode cull_disabled;
uniform vec4 tint : source_color = vec4(1.);
uniform float phase = 0.;
uniform float wide = 1.7;
void vertex() {
	float x = VERTEX.x + wide * .5;
	VERTEX.z += sin(x * 4.2 - TIME * 6.5 + phase) * .10 * x;
	VERTEX.y += sin(x * 2.4 - TIME * 4.0 + phase) * .04 * x;
	NORMAL = normalize(vec3(-cos(x * 4.2 - TIME * 6.5 + phase) * .42 * x, 0., 1.));
}
void fragment() { ALBEDO = tint.rgb; ROUGHNESS = .9; }"""
	return wave_shader

## Houses with lit windows along a line. `side` turns them towards the street.
func _houses(from: Vector3, step: Vector3, count: int, night: bool, turn := 0.0) -> void:
	for i in count:
		var tall := rng.randf_range(6.5,13.0)
		var wide := rng.randf_range(5.0,7.5)
		var tone: Color = [Color("8c5a44"),Color("a89a86"),Color("6f7682"),Color("b07a5a"),Color("8f8c84")][rng.randi()%5]
		if night: tone = tone.darkened(.62)
		var house := Node3D.new()
		house.position = from+step*i
		house.rotation.y = turn
		add_child(house)
		var body := Props.box(Vector3(wide,tall,5.0),tone,.95)
		body.position.y = tall*.5
		house.add_child(body)
		var roof := Props.box(Vector3(wide+.3,.3,5.3),tone.darkened(.45),.9)
		roof.position.y = tall+.15
		house.add_child(roof)
		var rows := int((tall-1.4)/2.2)
		var cols := int(wide/1.5)
		for r in rows:
			for k in cols:
				var lit := rng.randf() < (.46 if night else .06)
				var pane := Props.box(Vector3(.72,1.15,.06),Color("ffd98f") if lit else Color("1d2735") if night else Color("4b5d72"),.25,1.5 if lit else 0.0)
				pane.position = Vector3((k-(cols-1)*.5)*1.42,1.9+r*2.2,2.52)
				house.add_child(pane)

## The edge of a wood far away: one ragged outline, softened by the fog.
func _woods(z: float, tall: float, tint: Color) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = int(z)
	noise.frequency = .055
	noise.fractal_octaves = 5
	noise.fractal_gain = .62
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 900:
		var x := -70.0+i*.156
		tool.add_vertex(Vector3(x,tall*(.74+.62*noise.get_noise_1d(x*2.6)+.10*absf(sin(x*5.3))*noise.get_noise_1d(x*19.0+400)),z))
		tool.add_vertex(Vector3(x,-.2,z))
	var wood := MeshInstance3D.new()
	wood.mesh = tool.commit()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = tint
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	wood.material_override = m
	add_child(wood)

func _track(p, dt: float, speed := 0.0) -> void: p.animate(speed,maxf(dt,.0005),false)

# ---- the places ----

func _studio() -> void:
	_air(Color("05070f"),Color("8ea6d8"),.42)
	_sun(Vector3(-32,-24,0),.95,Color("fff2e2"))
	_sun(Vector3(-18,150,0),.70,Color("8db4ff"))
	var deep := Color("0b1430")
	_box(Vector3(22,.1,16),Vector3(0,-.05,0),Color("0a0f20"),.14)
	_box(Vector3(22,9,.3),Vector3(0,3.5,-4.6),deep.darkened(.25),.7)
	_sheet(Vector2(7.2,4.05),Vector3(0,2.55,-4.30),ctx.screen)
	for x in [-1.0,1.0]:
		_box(Vector3(.10,4.6,.10),Vector3(x*3.86,2.5,-4.2),Style.LIME,.4,2.4)
		# Slanted bars of light on both sides.
		for i in 5: _box(Vector3(.16,6.4,.08),Vector3(x*(4.7+i*.72),2.6,-4.1+i*.35),Color("2c5cff").lerp(Color("0b1430"),i*.16),.4,1.5-i*.24,Vector3(0,0,-.16))
	for y in [.10,5.15]: _box(Vector3(15,.05,.05),Vector3(0,y,-4.2),Color("5b8cff"),.4,2.0)
	# A curved desk with a line of light.
	for i in 11:
		var a := (i-5)*.145
		var at := Vector3(sin(a)*2.9,0,cos(a)*2.9-1.95)
		_box(Vector3(.46,.94,.10),at+Vector3(0,.47,0),deep.lightened(.05),.3,0.0,Vector3(0,a,0))
		_box(Vector3(.46,.035,.12),at+Vector3(0,.78,.01),Style.LIME,.4,2.2,Vector3(0,a,0))
		_box(Vector3(.47,.05,.62),at+Vector3(-sin(a)*.24,.965,-cos(a)*.24),Color("d9dfec"),.18,0.0,Vector3(0,a,0))
	if kind == "screen": return
	_man("presenter",FACES.presenter,_suit(3),Vector3(-.78,0,-.10),.16)
	_man("expert",FACES.expert,_suit(8),Vector3(.86,0,-.10),-.16)
	for i in 2:
		_box(Vector3(.22,.005,.30),Vector3([-.72,.80][i],.995,.42),Color("f4f3ee"),.9,0.0,Vector3(0,.1-.2*i,0))
		_post(.035,.11,Vector3([-.32,.44][i],1.045,.44),Color("f2f4f8"))

func _press() -> void:
	_air(Color("0c0f18"),Color("cdd6ea"),.50)
	_sun(Vector3(-36,-20,0),.95,Color("fff4e6"))
	_sun(Vector3(-20,160,0),.45,Color("ccdcff"))
	_box(Vector3(14,.1,14),Vector3(0,-.05,0),Color("2a3040"),.9)
	_sheet(Vector2(6.4,3.6),Vector3(0,1.75,-1.35),ctx.wall,false)
	_box(Vector3(14,6,.2),Vector3(0,2.6,-1.55),Color("151a28"),.9)
	_box(Vector3(3.6,.74,.05),Vector3(0,.37,.98),ctx.deep.darkened(.25),.95)
	_box(Vector3(3.6,.05,.86),Vector3(0,.76,.58),Color("20242f"),.35)
	var p = _man("star",ctx.who,ctx.kit,Vector3(0,0,-.02))
	p.set_meta("sits",true)
	# Microphones of everybody who has a microphone.
	for i in 7:
		var x := -.42+i*.14
		var tone: Color = [Color("c3202c"),Color("1d56c9"),Color("e9b31f"),Color("1a1c22"),Color("1f8f58"),Color("e8eaf0"),Color("7a2bbd")][i]
		_post(.012,.20,Vector3(x,.885,.66+.03*(i%2)),Color("14161c"),0.0,Vector3(-.5,0,0))
		_post(.027,.075,Vector3(x,.985,.605+.03*(i%2)),tone,0.0,Vector3(-.5,0,0))
	for x in [-.95,.92]: _post(.032,.21,Vector3(x,.89,.52),Color("a9d4ea"))
	var spots := []
	for row in 3: for i in 8: spots.append(Vector3(-3.4+i*.95+(row%2)*.4+rng.randf_range(-.12,.12),.52+row*.02,3.1+row*.85))
	_backs(spots,.30)
	flash = _lamp(Vector3(.4,1.9,3.2),0.0,9.0,Color("eef4ff"))

func _presses() -> void:
	_air(Color("0b0c10"),Color("9aa4b8"),.30,.012)
	_sun(Vector3(-58,-30,0),.85,Color("ffe9c8"))
	_box(Vector3(40,.1,30),Vector3(0,-.05,0),Color("2b2d33"),.7)
	for i in 5: _box(Vector3(.4,.05,2.2),Vector3(-9+i*4.5,4.4,-1),Color("fff3da"),.4,3.0)
	for i in 6: _box(Vector3(.35,7,.35),Vector3(-12+i*4.6,3.5,-5.2),Color("3a3f4a"),.7)
	_box(Vector3(40,8,.3),Vector3(0,4,-6.2),Color("1b1e26"),.9)
	for lane in 3:
		var z := .4-lane*1.9
		_box(Vector3(30,.10,1.15),Vector3(0,.88,z),Color("15171c"),.6)
		for side in [-1.0,1.0]: _box(Vector3(30,.16,.05),Vector3(0,.92,z+side*.62),Color("ffb52e") if lane == 0 else Color("5e6572"),.5)
		for i in 9: _box(Vector3(.12,.85,1.0),Vector3(-14+i*3.5,.42,z),Color("33373f"),.6)
		for i in 15: rollers.append(_post(.07,1.12,Vector3(-14+i*2.0,.86,z),Color("8d94a0"),0.0,Vector3(PI/2,0,0)))
		for i in 24:
			var sheet := _sheet(Vector2(.80,1.10),Vector3(-14+i*1.18,.945,z),ctx.front,false,Vector3(-PI/2,0,0))
			papers.append([sheet,lane,i*1.18])
	# The machine they come out of.
	_box(Vector3(3.4,3.2,7.5),Vector3(-15,1.6,-1.6),Color("2f4f86"),.5)
	for i in 4: _post(.42,6.4,Vector3(-13.1,.95+i*.7,-1.6),Color("a7aeba"),0.0,Vector3(PI/2,0,0))

func _square() -> void:
	_air(Color("0a1022"),Color("8fa2cc"),.40,.006)
	_sun(Vector3(-40,20,0),.42,Color("b8c8ff"))
	_box(Vector3(80,.1,60),Vector3(0,-.05,-10),Color("30333c"),.95)
	_houses(Vector3(-27,0,-25),Vector3(7.6,0,0),8,true)
	_houses(Vector3(-20,0,-15),Vector3(0,0,8.0),3,true,PI/2)
	_houses(Vector3(20,0,-15),Vector3(0,0,8.0),3,true,-PI/2)
	# The large screen above the people.
	_box(Vector3(11.6,6.8,.4),Vector3(0,6.3,-17.4),Color("0b0d13"),.6)
	for x in [-5.2,5.2]: _box(Vector3(.4,4.0,.4),Vector3(x,1.6,-17.6),Color("20242d"),.6)
	_sheet(Vector2(11.0,6.19),Vector3(0,6.3,-17.15),ctx.screen)
	_lamp(Vector3(0,6,-13),1.6,16,ctx.one.lerp(Color.WHITE,.45))
	_people(Rect2(-13,-16,26,16.5),Vector2(.78,.82),1.15,.035)
	for crowd in crowds:
		crowd.light(Color("ffe2c0"),1.05)
		crowd.react(1.0,1.0)
	for at in [Vector3(-6.0,2.3,-4),Vector3(5.2,2.5,-7),Vector3(-1.2,2.6,-11)]: _flare(at)
	for i in 9: _flag(Vector3(-10+i*2.5+rng.randf_range(-.6,.6),1.1+(i%3)*.25,-3.0-(i*37%11)),1.0+(i%3)*.25)
	# Strings of lamps from house to house.
	for k in 3:
		for i in 25:
			var f := i/24.0
			_box(Vector3(.10,.10,.10),Vector3(lerpf(-16,16,f),7.4-sin(f*PI)*1.5,-2-k*5.0),Color("ffdf9e"),.4,3.2)
	_confetti(Vector3(0,9,-6),Vector3(13,1.5,9),380)

func _mural() -> void:
	_air(Color("86a6cc"),Color("a9bbd8"),.34)
	_sun(Vector3(-38,-34,0),.66,Color("ffe9cc"),true)
	_box(Vector3(40,.1,20),Vector3(0,-.05,4),Color("55565b"),.95)
	_box(Vector3(40,.16,2.2),Vector3(0,.03,-1.6),Color("7c7d80"),.9)
	var brick := Color("6d3a2e")
	_box(Vector3(13,8.2,.6),Vector3(0,4.1,-3.0),brick,.95)
	_box(Vector3(13.4,.3,.9),Vector3(0,8.3,-3.0),brick.darkened(.4),.9)
	_sheet(Vector2(11.4,6.42),Vector3(0,4.3,-2.68),ctx.wall,false)
	_houses(Vector3(-11.4,0,-5),Vector3(-6.6,0,0),2,false)
	_houses(Vector3(11.4,0,-5),Vector3(6.6,0,0),2,false)
	# A ladder and pots of paint that somebody has forgotten.
	for x in [-.22,.22]: _box(Vector3(.05,4.2,.05),Vector3(4.9+x,2.05,-2.25),Color("c9a24a"),.7,0.0,Vector3(-.13,0,0))
	for i in 9: _box(Vector3(.44,.04,.05),Vector3(4.9,.45+i*.42,-2.03-i*.055),Color("c9a24a"),.7)
	for i in 4: _post(.12,.24,Vector3(4.0+i*.34,.22,-1.9+.1*(i%2)),[ctx.one,ctx.two,Color("e9eaee"),Color("20242c")][i])
	_kids([Vector3(-1.7,0,1.1),Vector3(-.4,0,.3),Vector3(1.2,0,1.0)])

## Children in the shirt of the player, all with the same number.
func _kids(spots: Array) -> void:
	for i in spots.size():
		var id: int = 50010+i*37
		var kid = _man("kid%d"%i,{"id":id,"name":ctx.who.name,"number":int(ctx.who.get("shirt",ctx.who.get("number",10))),"shirt":int(ctx.who.get("shirt",ctx.who.get("number",10))),"age":12,"position":"CM","height_cm":168,"weight_kg":56},ctx.kit,spots[i],0.0,true)
		kid.scale = Vector3.ONE*(.66+.05*(i%3))
		kid.set_meta("home",spots[i])
	ball = preload("res://world/ball.gd").new()
	add_child(ball)
	ball.position = Vector3(0,.11,.8)

func _kidspitch() -> void:
	_air(Color("e2a06c"),Color("a99ab8"),.36,.008)
	_sun(Vector3(-17,-52,0),.66,Color("ffc48c"),true)
	_box(Vector3(60,.1,46),Vector3(0,-.05,-6),Color("3d5a2c"),.98)
	_box(Vector3(5.2,.02,4.0),Vector3(0,.012,-7.2),Color("5e4c34"),.98)
	_houses(Vector3(-26,0,-22),Vector3(7.3,0,0),8,false)
	# A goal without a net and a fence that has seen a lot of balls.
	for x in [-2.4,2.4]: _post(.05,2.0,Vector3(x,1.0,-8.6),Color("e9e6dc"))
	_post(.05,4.9,Vector3(0,2.0,-8.6),Color("e9e6dc"),0.0,Vector3(0,0,PI/2))
	for i in 19: _box(Vector3(.05,2.3,.05),Vector3(-14+i*1.6,1.15,-11.5),Color("7d7f7a"),.7)
	for y in [.5,1.3,2.2]: _box(Vector3(30,.04,.04),Vector3(0,y,-11.5),Color("8b8d88"),.7)
	for at in [Vector3(-3.4,0,1.6),Vector3(3.8,0,.6)]: _box(Vector3(.5,.22,.36),at+Vector3(0,.11,0),Color("b3303a"),.95)
	_kids([Vector3(-1.9,0,-1.4),Vector3(.2,0,-2.4),Vector3(1.7,0,-.8),Vector3(-.4,0,-4.6),Vector3(2.6,0,-3.7)])

func _kidsrun(dt: float, circle: bool) -> void:
	var t := clock*.62
	var middle := Vector3(0,0,-2.0) if circle else Vector3(0,0,.7)
	var room := Vector2(3.4,2.1) if circle else Vector2(1.5,.55)
	var way := func(s: float) -> Vector3: return middle+Vector3(sin(s)*room.x,0,sin(s*2.0+.6)*room.y)
	var lead: Vector3 = way.call(t)
	ball.position = Vector3(lead.x,.11,lead.z)
	ball.rotation += Vector3(dt*5,0,dt*3)
	var n := 0
	for name_ in people:
		if not name_.begins_with("kid"): continue
		var p = people[name_]
		var lag := .30+n*.27
		var side := Vector3(sin(n*2.1)*.75,0,cos(n*1.7)*.65)*(1.0 if n else .15)
		var at: Vector3 = way.call(t-lag)+side
		var before: Vector3 = p.position
		if clock <= dt+.001: before = way.call(t-lag-.02)+side
		p.last_position = before
		p.position = at
		var going := at-before
		if going.length() > .0005: p.rotation.y = lerp_angle(p.rotation.y,atan2(-going.x,-going.z),1.0 if clock <= dt+.001 else minf(1.0,dt*9))
		p.mirth = .9
		p.animate(clampf(going.length()/maxf(dt,.004)/p.scale.x,0.0,7.0),maxf(dt,.0005),false)
		n += 1

func _home() -> void:
	_air(Color("0d0b0c"),Color("d8b99a"),.22)
	_lamp(Vector3(-2.9,1.7,-1.6),1.5,6.5,Color("ffc27a"))
	_lamp(Vector3(1.6,2.4,2.4),.9,5.0,Color("ffcf9a"))
	_lamp(Vector3(0,1.2,-2.3),1.1,5.0,Color("9cc0ff"))
	var wallpaper := Color("6a5648")
	_box(Vector3(9,.1,9),Vector3(0,-.05,0),Color("4a3222"),.6)
	_box(Vector3(9,3.6,.2),Vector3(0,1.7,-3.1),wallpaper,.95)
	for x in [-4.1,4.1]: _box(Vector3(.2,3.6,8),Vector3(x,1.7,0),wallpaper.darkened(.12),.95)
	_box(Vector3(9,.1,.05),Vector3(0,.12,-2.96),Color("e4dccc"),.7)
	_box(Vector3(3.0,.45,.5),Vector3(0,.24,-2.65),Color("3a2618"),.5)
	_box(Vector3(2.42,1.42,.09),Vector3(0,1.42,-2.75),Color("0c0d10"),.3)
	_sheet(Vector2(2.30,1.294),Vector3(0,1.42,-2.70),ctx.screen)
	# What hangs on the wall of people who are proud of somebody.
	_box(Vector3(.80,1.02,.05),Vector3(2.35,1.75,-2.97),Color("caa45a"),.5)
	_sheet(Vector2(.70,.92),Vector3(2.35,1.75,-2.93),ctx.portrait,false)
	for i in 3: _box(Vector3(.34,.42,.04),Vector3(-2.75+i*.50,1.95-(i%2)*.16,-2.97),Color("2a2320"),.5)
	for i in 3: _box(Vector3(.28,.36,.05),Vector3(-2.75+i*.50,1.95-(i%2)*.16,-2.955),[ctx.one,ctx.two,Color("cfd3da")][i],.8)
	_post(.02,1.4,Vector3(-2.95,.7,-2.2),Color("2a2320"))
	_post(.22,.32,Vector3(-2.95,1.52,-2.2),Color("ffdca6"),1.6)
	# The sofa and three people on it.
	_box(Vector3(3.1,.55,.36),Vector3(0,.56,1.02),Color("35506a"),.95)
	_box(Vector3(3.1,.40,.90),Vector3(0,.22,.55),Color("2f475e"),.95)
	for x in [-1.62,1.62]: _box(Vector3(.26,.62,1.1),Vector3(x,.34,.62),Color("35506a"),.95)
	for i in 3: _backs([Vector3(-.92+i*.92,.40,.56)],1.5,[1,0,1][i])

func _tunnel() -> void:
	_air(Color("e8f0ff"),Color("a9b8d8"),.30,.0)
	var wall := Color("2b3242")
	_box(Vector3(3.4,.1,26),Vector3(0,-.05,-4),Color("22262f"),.35)
	for x in [-1.8,1.8]: _box(Vector3(.2,3.2,26),Vector3(x,1.5,-4),wall,.8)
	_box(Vector3(3.8,.2,26),Vector3(0,3.05,-4),wall.darkened(.4),.9)
	for i in 6: _box(Vector3(.9,.04,.16),Vector3(0,2.93,6.0-i*3.6),Color("e6eeff"),.4,1.6)
	for x in [-1.69,1.69]: _box(Vector3(.02,.26,26),Vector3(x,1.25,-4),ctx.one,.6,.25)
	_lamp(Vector3(0,2.4,-15.5),3.2,13,Color("f3f7ff"))
	_lamp(Vector3(0,2.6,2.0),.5,6,Color("dfe8ff"))
	# What waits at the end of it.
	_box(Vector3(60,.1,40),Vector3(0,-.06,-37),Color("4f8a45"),.95)
	_people(Rect2(-9,-44,18,7),Vector2(.8,.7),1.5,.55)
	for crowd in crowds:
		crowd.light(Color("ffffff"),1.7)
		crowd.react(1.0,1.0)
	_man("star",ctx.who,ctx.kit,Vector3(0,0,3.0),PI)

func _dressing() -> void:
	_air(Color("0c0e13"),Color("b7c3da"),.30)
	_lamp(Vector3(.2,2.7,.9),2.0,5.4,Color("fff1d8"))
	_box(Vector3(12,.1,10),Vector3(0,-.05,0),Color("3b4048"),.45)
	_box(Vector3(12,3.6,.2),Vector3(0,1.75,-1.9),Color("dadde4").darkened(.35),.9)
	_box(Vector3(12,.10,.62),Vector3(0,.48,-1.45),Color("a06a3a"),.5)
	for i in 9:
		var x := -4.8+i*1.2
		_box(Vector3(.05,2.0,.55),Vector3(x-.6,1.35,-1.55),Color("8e5e34"),.6)
		_box(Vector3(1.15,.05,.55),Vector3(x,2.30,-1.55),Color("8e5e34"),.6)
		if i == 4: continue
		_jersey(Vector3(x,1.45,-1.60),ctx.one.darkened(.1),ctx.two)
	_sheet(Vector2(.86,.98),Vector3(0,1.52,-1.53),ctx.shirt,false)
	_post(.012,.5,Vector3(0,2.06,-1.55),Color("aab1bd"),0.0,Vector3(0,0,PI/2))
	var p = _man("star",ctx.who,ctx.kit,Vector3(1.02,.03,-1.12))
	p.set_meta("sits",true)

func _jersey(at: Vector3, one: Color, two: Color) -> void:
	_box(Vector3(.52,.70,.05),at,one,.95)
	for x in [-1.0,1.0]: _box(Vector3(.24,.26,.05),at+Vector3(x*.33,.20,0),one,.95,0.0,Vector3(0,0,x*.35))
	_box(Vector3(.52,.05,.055),at+Vector3(0,-.32,0),two,.95)

func _parade() -> void:
	_air(Color("7fa9da"),Color("b4c4de"),.38)
	_sun(Vector3(-46,-28,0),.70,Color("ffefd6"),true)
	_box(Vector3(60,.1,90),Vector3(0,-.05,-20),Color("45474d"),.95)
	_houses(Vector3(-13.5,0,4),Vector3(0,0,-7.6),7,false,PI/2)
	_houses(Vector3(13.5,0,4),Vector3(0,0,-7.6),7,false,-PI/2)
	_houses(Vector3(-15,0,-52),Vector3(7.5,0,0),5,false)
	_people(Rect2(-9.6,-30,5.6,36),Vector2(.80,.92),1.0,0.0)
	_people(Rect2(4.0,-30,5.6,36),Vector2(.80,.92),1.0,0.0)
	for crowd in crowds:
		crowd.light(Color("ffffff"),1.15)
		crowd.react(1.0,1.0)
	for i in 12: _flag(Vector3((-1.0 if i%2 else 1.0)*(4.4+(i%3)*1.4),1.2,-i*2.3+2.0),1.0+(i%3)*.2)
	var bus := Node3D.new()
	bus.name = "Bus"
	add_child(bus)
	var put := func(node: Node3D, at: Vector3):
		node.position = at
		bus.add_child(node)
	put.call(Props.box(Vector3(2.6,2.1,9.0),ctx.deep,.35),Vector3(0,1.55,-4.5))
	put.call(Props.box(Vector3(2.64,.34,9.04),ctx.one if ctx.deep != ctx.one else ctx.two,.4),Vector3(0,1.15,-4.5))
	put.call(Props.box(Vector3(2.3,.92,.06),Color("16202e"),.1),Vector3(0,1.92,.01))
	for x in [-1.0,1.0]:
		put.call(Props.box(Vector3(.06,.70,8.2),Color("16202e"),.1),Vector3(x*1.30,1.95,-4.6))
		put.call(Props.box(Vector3(.05,.05,9.0),Color("e8ebf2"),.3),Vector3(x*1.28,3.35,-4.5))
		for z in [-1.4,-7.4]:
			var wheel := MeshInstance3D.new()
			var round_ := CylinderMesh.new()
			round_.top_radius = .48
			round_.bottom_radius = .48
			round_.height = .3
			wheel.mesh = round_
			wheel.material_override = Props.plain(Color("14161a"),.8)
			wheel.rotation.z = PI/2
			put.call(wheel,Vector3(x*1.18,.48,z))
		put.call(Props.box(Vector3(.34,.18,.05),Color("fff6d8"),.3,2.0),Vector3(x*.95,.80,.02))
	put.call(Props.box(Vector3(2.6,.05,.05),Color("e8ebf2"),.3),Vector3(0,3.35,-.02))
	var sign := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2(2.4,.42)
	sign.mesh = mesh
	var m := StandardMaterial3D.new()
	m.albedo_texture = ctx.board
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sign.material_override = m
	put.call(sign,Vector3(0,2.62,.03))
	var crew: Array = ctx.get("crew",[])
	for i in mini(5,crew.size()):
		var mate = _man("mate%d"%i,crew[i],ctx.kit,Vector3([-.86,.88,-.92,.90,0.0][i],2.6,[-.75,-.70,-2.3,-2.2,-2.9][i]),0.0,false)
		mate.reparent(bus,false)
	var star = _man("star",ctx.who,ctx.kit,Vector3(0,2.6,-.62))
	star.reparent(bus,false)
	cup = Trophy.make(ctx.get("prize","cup"),[ctx.one,ctx.two])
	add_child(cup)
	_confetti(Vector3(0,10,-6),Vector3(9,1.5,13),560)

func _dawn() -> void:
	_air(Color("d99c84"),Color("9a98b8"),.40,.0045)
	_sun(Vector3(-7,-148,0),.90,Color("ffc09a"))
	_sun(Vector3(-40,20,0),.30,Color("aab6e6"))
	_box(Vector3(160,.1,120),Vector3(0,-.05,-20),Color("2f4a2f"),.98)
	for i in 12: _box(Vector3(5.0,.012,120),Vector3(-55+i*10,.004,-20),Color("365437"),.98)
	_box(Vector3(120,.014,.12),Vector3(0,.008,-3.0),Color("e8ebe4"),.9)
	for x in [-26.0,2.0,30.0]:
		_post(.12,11,Vector3(x,5.5,-17),Color("6b6f78"))
		_box(Vector3(2.2,1.1,.3),Vector3(x,11,-17),Color("70747e"),.6)
	_woods(-24.0,5.2,Color("3d4636"))
	_woods(-34.0,8.4,Color("6d6558"))
	for x in [-3.6,3.7]: _post(.055,2.44,Vector3(x+9,1.22,-9),Color("eef0ee"))
	_post(.055,7.4,Vector3(9.05,2.44,-9),Color("eef0ee"),0.0,Vector3(0,0,PI/2))
	_man("star",ctx.who,ctx.kit,Vector3(-9,0,0),-PI/2)

# ---- one shot ----

## t: seconds since the cut, long: how long it lasts. talking: who speaks.
func tick(dt: float, t: float, long: float, talking := "") -> void:
	clock += dt
	var share := clampf(t/maxf(long,.1),0,1)
	var ease := smoothstep(0.0,1.0,share)
	for crowd in crowds: crowd.advance(dt)
	for f in flags:
		if f[1] == "flag": f[0].rotation = Vector3(.10*sin(clock*2.1+f[2]),0,.34*sin(clock*1.6+f[2]))
		else: f[0].light_energy = 2.0+.7*sin(clock*17+f[2])*sin(clock*7.3)
	match kind:
		"studio","expert","screen": _in_studio(dt,ease,talking)
		"press": _in_press(dt,ease,talking)
		"presses": _in_presses(t,share)
		"square": _aim(Vector3(lerpf(-1.6,1.4,ease),lerpf(1.9,3.4,ease),lerpf(4.4,8.2,ease)),Vector3(0,lerpf(2.4,4.0,ease),-9),lerpf(46,50,ease))
		"mural":
			_kidsrun(dt,false)
			_aim(Vector3(lerpf(.9,-.5,ease),lerpf(4.4,1.5,ease),lerpf(3.0,10.4,ease)),Vector3(0,lerpf(4.7,3.4,ease),-3),44)
		"kidspitch":
			_kidsrun(dt,true)
			_aim(Vector3(lerpf(-4.2,-2.4,ease),lerpf(.62,.95,ease),lerpf(3.0,2.3,ease)),Vector3(ball.position.x*.55,.72,ball.position.z*.6-1.4),42)
		"home":
			# They hold their breath, and then nobody sits any more.
			var up := smoothstep(.40,.46,share) if ctx.get("joy",true) else 0.0
			for i in heads.size(): heads[i].position.y = up*(.30+.10*absf(sin(clock*6.0+i*1.7)))
			_aim(Vector3(lerpf(.95,.30,ease),lerpf(1.95,1.72,ease),lerpf(3.7,3.0,ease)),Vector3(.12,1.10,-2.0),48)
		"tunnel":
			var p = people.star
			p.position.z = 3.0-t*1.35
			p.last_position = p.position+Vector3(0,0,1.35*dt)
			_track(p,dt,1.35)
			_aim(Vector3(lerpf(.55,.2,ease),lerpf(1.25,1.55,ease),p.position.z+lerpf(2.5,3.5,ease)),Vector3(0,lerpf(1.35,1.5,ease),p.position.z-4.0),50)
		"dressing": _in_dressing(dt,ease)
		"parade": _in_parade(dt,t,ease)
		"dawn":
			var p = people.star
			p.position.x = -9.0+t*4.6
			p.last_position = p.position-Vector3(4.6*dt,0,0)
			_track(p,dt,4.6)
			_aim(Vector3(p.position.x+lerpf(1.6,.4,ease),lerpf(.8,1.2,ease),lerpf(3.6,6.2,ease)),Vector3(p.position.x+.2,1.05,0),40)

func _aim(from: Vector3, to: Vector3, lens: float) -> void:
	view.position = from
	view.fov = lens
	view.look_at(to)

func _in_studio(dt: float, ease: float, talking: String) -> void:
	for name_ in people:
		var p = people[name_]
		p.talking = 1.0 if talking == name_ else 0.0
		p.mirth = .22 if talking == name_ else .10
		# Whoever listens looks at the one who speaks, whoever speaks looks into the camera.
		var other = people.get("expert" if name_ == "presenter" else "presenter")
		p.gaze = view.position if talking == name_ or talking == "" or other == null else other.position+Vector3(0,1.62,0)
		_track(p,dt)
	match kind:
		"screen": _aim(Vector3(0,lerpf(2.0,2.50,ease),lerpf(4.6,1.25,ease)),Vector3(0,2.50,-4.3),46)
		"expert": _aim(Vector3(lerpf(.10,.34,ease),1.62,lerpf(2.75,2.45,ease)),Vector3(.86,1.47,-.10),33)
		_: _aim(Vector3(lerpf(.9,.25,ease),lerpf(2.15,1.75,ease),lerpf(6.6,4.4,ease)),Vector3(0,lerpf(1.55,1.45,ease),-.6),40)

func _in_press(dt: float, ease: float, talking: String) -> void:
	var p = people.star
	p.talking = 1.0 if talking == "star" else 0.0
	p.mirth = .15
	p.gaze = Vector3(sin(clock*.5)*1.4,1.35,4.0)
	_track(p,dt)
	p.sit(0.0,0.0)
	next_flash -= dt
	if next_flash < 0:
		next_flash = rng.randf_range(.10,.85)
		flash.position = Vector3(rng.randf_range(-2.6,2.6),1.7,3.0)
		flash.light_energy = rng.randf_range(2.5,5.0)
	flash.light_energy = move_toward(flash.light_energy,0.0,dt*38)
	# Over the heads of the others first, then close. A question needs room below the face.
	var near := smoothstep(0.0,2.6,clock)
	var slow := minf(clock*.012,.25)
	_aim(Vector3(lerpf(1.3,.42-slow,near),lerpf(1.70,1.40,near),lerpf(5.6,2.75-slow,near)),Vector3(0,lerpf(1.05,.80 if ctx.get("asking",false) else 1.10,near),0),lerpf(42,40,near))

func _in_presses(t: float, share: float) -> void:
	# Fast at first; at the end one sheet rests under the camera.
	var gone := 6.4*(1.0-pow(1.0-minf(share/.78,1.0),2.2))*1.18*2.0
	for row in papers:
		var run := gone*(1.0 if row[1] == 0 else 1.35 if row[1] == 1 else 1.6)
		row[0].position.x = -14+fposmod(row[2]+run,24*1.18)
	for r in rollers: r.rotation.y = -gone*4.0
	var close := smoothstep(.42,.86,share)
	var best: Node3D = papers[0][0]
	for row in papers: if row[1] == 0 and absf(row[0].position.x-.2) < absf(best.position.x-.2): best = row[0]
	var from := Vector3(3.4,1.55,2.3).lerp(Vector3(best.position.x,2.15,.62),close)
	var to := Vector3(-3.0,.9,-.4).lerp(Vector3(best.position.x,.94,.40),close)
	view.position = from
	view.fov = lerpf(48,36,close)
	view.look_at(to,Vector3.UP.lerp(Vector3.FORWARD,close*.85).normalized())

func _in_dressing(dt: float, ease: float) -> void:
	var p = people.star
	p.gaze = p.position+Vector3(-.15,.25,1.3)
	p.mirth = -.12
	_track(p,dt)
	p.sit(0.0,0.0)
	_aim(Vector3(lerpf(-1.7,-.5,ease),lerpf(1.50,1.28,ease),lerpf(3.1,2.35,ease)),Vector3(lerpf(.10,.62,ease),lerpf(1.25,1.02,ease),-1.3),41)

func _in_parade(dt: float, t: float, ease: float) -> void:
	var bus: Node3D = get_node("Bus")
	bus.position.z = -7.5+t*.75
	bus.position.y = .012*sin(clock*3.1)
	for name_ in people:
		var p = people[name_]
		if name_ == "star":
			p.hoist = 1.0
			p.joy = 0.0
		else: p.joy = 1.0
		p.mirth = .95
		_track(p,dt)
	cup.position = people.star.hands()-Vector3.UP*cup.height*.20
	cup.rotation = Vector3(0,sin(clock*2.0)*.14,sin(clock*2.7)*.05)
	_aim(Vector3(lerpf(3.0,-2.4,ease),lerpf(1.7,4.4,ease),lerpf(5.4,3.6,ease)+t*.2),Vector3(0,lerpf(2.9,3.6,ease),bus.position.z-1.0),46)
