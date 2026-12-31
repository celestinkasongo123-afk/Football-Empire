extends Node3D
## Everything of the weather that can be seen besides light and sky: what falls, what lies on
## the grass and the roofs, breath in the cold. Belongs to a stadium, which calls show() and
## advance(). The state of the grass comes from game/elements.gd.

const FLAKES := [1800,4600,9000]
const DROPS := [1600,3800,7000]
const SPLASHES := [0,260,520]
const BREATHS := 44

var stadium
var sky := {}
var level := 2
var clock := 0.0
var falling: MultiMeshInstance3D
var air := ShaderMaterial.new()
var crowns: MultiMeshInstance3D
var crown_look := ShaderMaterial.new()
var breath: MultiMeshInstance3D
var banks: MeshInstance3D
var field: ImageTexture
var refresh := 0.0
var way := Vector3.DOWN

func _ready() -> void: name = "Weather"

func show_sky(now: Dictionary, quality: int) -> void:
	sky = now
	level = clampi(quality,0,2)
	var snows: bool = sky.snow > 0.0
	var rains: bool = sky.rain > 0.0
	if (snows or rains) and falling == null: _make_air()
	var wind: Vector3 = Vector3(cos(sky.way),0,sin(sky.way))*sky.wind*.62
	if falling:
		falling.visible = snows or rains
		var most: Array = FLAKES if snows else DROPS
		var much: float = lerpf(.30,1.0,sky.snow if snows else sky.rain)
		falling.multimesh.visible_instance_count = int(most[level]*much)
		way = wind+Vector3.DOWN*(1.35 if snows else 9.4)
		air.set_shader_parameter("speed",way)
		air.set_shader_parameter("flakes",snows)
		air.set_shader_parameter("box",Vector3(46,24,46) if snows else Vector3(52,24,52))
		var dark: bool = sky.look == 4
		air.set_shader_parameter("tone",(Color("dfe8f6") if dark else Color("f4f7fb")) if snows else Color("a9bcd2") if dark else Color("c3d0db"))
		air.set_shader_parameter("strength",(1.0 if snows else .46+.34*sky.rain))
	if rains and sky.rain > .4 and SPLASHES[level] > 0 and crowns == null: _make_crowns()
	if crowns:
		crowns.visible = rains and sky.rain > .4 and SPLASHES[level] > 0
		crowns.multimesh.visible_instance_count = int(SPLASHES[level]*sky.rain)
	if sky.temp <= 7 and breath == null: _make_breath()
	if breath: breath.visible = sky.temp <= 7
	if sky.cover > .2 and banks == null: _make_banks()
	if banks: banks.visible = sky.cover > .2
	_ground()

func _batch(mesh: Mesh, count: int, look: ShaderMaterial, wide: Vector3) -> MultiMeshInstance3D:
	var pool := MultiMesh.new()
	pool.transform_format = MultiMesh.TRANSFORM_3D
	pool.use_custom_data = true
	pool.mesh = mesh
	pool.instance_count = count
	var rng := RandomNumberGenerator.new()
	rng.seed = 4711
	for i in count:
		pool.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(rng.randf()*wide.x,rng.randf()*wide.y,rng.randf()*wide.z)))
		pool.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	var node := MultiMeshInstance3D.new()
	node.multimesh = pool
	node.material_override = look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-200,-5,-200),Vector3(400,120,400))
	node.top_level = true
	add_child(node)
	return node

func _make_air() -> void:
	air.shader = preload("res://world/shaders/fall.gdshader")
	falling = _batch(QuadMesh.new(),maxi(FLAKES[2],DROPS[2]),air,Vector3(56,26,56))
	falling.name = "Falling"

func _make_crowns() -> void:
	crown_look.shader = preload("res://world/shaders/splash.gdshader")
	crown_look.set_shader_parameter("tone",Color("c8d6e4"))
	crowns = _batch(QuadMesh.new(),SPLASHES[2],crown_look,Vector3.ONE)
	crowns.name = "Splashes"

func _make_breath() -> void:
	var puff := QuadMesh.new()
	puff.size = Vector2.ONE
	var look := ShaderMaterial.new()
	look.shader = Shader.new()
	look.shader.code = """shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
varying float seen;
void vertex() {
	seen = INSTANCE_CUSTOM.x;
	MODELVIEW_MATRIX = VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0]*length(MODEL_MATRIX[0]),INV_VIEW_MATRIX[1]*length(MODEL_MATRIX[1]),INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = UV*2.-1.;
	float a = 1.-smoothstep(.0,1.,length(p));
	ALBEDO = vec3(.86,.90,.95);
	ALPHA = pow(a,1.4)*seen;
}
"""
	breath = _batch(puff,BREATHS,look,Vector3.ONE)
	breath.name = "Breath"
	breath.multimesh.visible_instance_count = 0

## What the ground staff has pushed to the side before kick-off.
func _make_banks() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var noise := FastNoiseLite.new()
	noise.seed = 12
	noise.frequency = .09
	for row in [[Vector3(-50,0,-36.6),Vector3(50,0,-36.6)],[Vector3(-50,0,36.6),Vector3(50,0,36.6)],[Vector3(-55.6,0,-30),Vector3(-55.6,0,-7)],[Vector3(-55.6,0,7),Vector3(-55.6,0,30)],[Vector3(55.6,0,-30),Vector3(55.6,0,-7)],[Vector3(55.6,0,7),Vector3(55.6,0,30)]]:
		var along: Vector3 = row[1]-row[0]
		var count := int(along.length()/.8)
		var side := along.normalized().cross(Vector3.UP)
		var rings := []
		for n in count+1:
			var at: Vector3 = row[0]+along*(float(n)/count)
			var high := maxf(.02,.17+.22*noise.get_noise_2d(at.x*1.7,at.z*1.7)+.10*noise.get_noise_2d(at.x*7.0,at.z*7.0))*smoothstep(0.0,2.0,minf(n,count-n))
			var wide := .42+high*.9
			var ring := []
			for k in 7:
				var a := PI*k/6.0
				ring.append(at+side*cos(a)*wide*(1.0+.12*noise.get_noise_2d(at.x*5.0+k*9.0,at.z*5.0))+Vector3.UP*sin(a)*high)
			rings.append(ring)
		for n in count: for k in 6:
			for p: Vector3 in [rings[n][k],rings[n+1][k],rings[n][k+1],rings[n+1][k],rings[n+1][k+1],rings[n][k+1]]: tool.add_vertex(p)
	tool.index()
	tool.generate_normals()
	banks = MeshInstance3D.new()
	banks.name = "SnowBanks"
	banks.mesh = tool.commit()
	var white := StandardMaterial3D.new()
	white.albedo_color = Color("ccd5e0")
	white.roughness = .95
	white.cull_mode = BaseMaterial3D.CULL_DISABLED
	banks.material_override = white
	add_child(banks)

func _ground() -> void:
	var turf = stadium.pitch
	var game = stadium.match_node
	var map: Image = game.elements.map if game and "elements" in game else null
	if map != null: field = ImageTexture.create_from_image(map)
	elif sky.cover > 0.0 and field == null:
		# Without a match, for pictures and menus: an even layer with thin places.
		var plain := Image.create_empty(140,96,false,Image.FORMAT_RG8)
		plain.fill(Color(0,.6,0))
		field = ImageTexture.create_from_image(plain)
	for material in [turf.surface,turf.blade_material]:
		material.set_shader_parameter("field",field)
		material.set_shader_parameter("snow",sky.cover)
		material.set_shader_parameter("used",1.0 if map != null and sky.cover == 0.0 else 0.0)
		material.set_shader_parameter("soaked",smoothstep(.62,.8,float(sky.rain)) if map != null else 0.0)
	turf.surface.set_shader_parameter("mirror",Color("3d5478") if sky.look == 4 else Color("8b98a6"))
	stadium.stand_material.set_shader_parameter("snow",smoothstep(.15,.7,float(sky.cover)))

func advance(dt: float, lens: Camera3D) -> void:
	if sky.is_empty(): return
	clock += dt
	var game = stadium.match_node
	if game and "elements" in game and game.elements.fresh and field and game.elements.map:
		refresh -= dt
		if refresh <= 0:
			refresh = .16
			game.elements.fresh = false
			field.update(game.elements.map)
	if sky.rain > .62: stadium.pitch.surface.set_shader_parameter("drops",clock)
	if lens == null: return
	var ahead := -lens.global_basis.z
	if falling and falling.visible:
		air.set_shader_parameter("clock",clock)
		air.set_shader_parameter("centre",lens.global_position+ahead*17.0)
	if crowns and crowns.visible:
		var low := lens.global_position.y < 9.0
		crowns.multimesh.visible_instance_count = int(SPLASHES[level]*sky.rain) if low else 0
		if low:
			crown_look.set_shader_parameter("clock",clock)
			crown_look.set_shader_parameter("centre",lens.global_position+Vector3(ahead.x,0,ahead.z).normalized()*10.0)
	if breath and breath.visible and game: _breathe(game,lens)

func _breathe(game, lens: Camera3D) -> void:
	var cold := smoothstep(8.0,-2.0,float(sky.temp))
	var shown := 0
	var eye := lens.global_position
	for i in 22:
		var p: Node3D = game.players[i]
		if not p.visible or eye.distance_squared_to(p.global_position) > 20.0*20.0: continue
		var tired: float = p.response.exertion if "response" in p else .3
		for n in 2:
			if shown >= BREATHS: break
			var beat := clock*(.34+.36*tired)+i*.37+n*.5
			var t := fposmod(beat,1.0)
			if t > .62: continue
			t /= .62
			var ahead: Vector3 = game.facing[i]
			var tall: float = p.scale.y
			var at: Vector3 = p.global_position+Vector3.UP*(1.56*tall+t*.10)+ahead*(.17+.42*t)+Vector3(cos(sky.way),0,sin(sky.way))*sky.wind*.05*t
			var size := .08+.32*t
			breath.multimesh.set_instance_transform(shown,Transform3D(Basis.from_scale(Vector3(size,size*.8,size)),at))
			breath.multimesh.set_instance_custom_data(shown,Color(cold*(.72+.28*tired)*pow(1.0-t,.7)*smoothstep(0.0,.12,t),0,0,0))
			shown += 1
	breath.multimesh.visible_instance_count = shown
