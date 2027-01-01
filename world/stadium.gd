extends Node3D
## Venue facade. Seating, turf and supporters live in their own scripts.
## Remaining static detail is assembled from boxes and batched per group.
const Bowl = preload("res://world/bowl.gd")
const Training = preload("res://world/training.gd")
const WHITE := Color("#f4fff5")
const NAVY := Color("#142339")
const STEEL := Color("#59708b")
const LIME := Color("#cbff40")
const BLUE := Color("#2154ec")
const RED := Color("#ff6645")
const HEIGHT := 0.016
var boxes: Array[Transform3D] = []
var colors: Array[Color] = []
var rng := RandomNumberGenerator.new()

const VENUES = ["Club default","Empire Park","Union Road","Riverside Ground","World Arena","Estadio del Sol","Training Centre","Academy Field"]
const Climate = preload("res://career/climate.gd")
const WEATHER = Climate.CHOICES
# One column for each of the first five entries, which are looks: sun, clouds, rain, evening, night.
const LOOK := {
	"pitch":[-50.,-60.,-62.,-21.,-66.],
	"yaw":[-36.,-28.,-30.,-52.,-24.],
	"key":[2.10,.98,.80,2.35,1.95],
	"key_tone":["fff3df","e9eef6","d6e4f7","ffe8cf","f4f6ff"],
	"fill":[.34,.22,.26,.66,.55],
	"fill_tone":["bcd6ff","dfe8f5","c4d8f2","b4c4f5","b9d0ff"],
	"ambient":[.54,.80,.72,.92,.44],
	"ambient_tone":["b9d2f5","ccd6e3","a9bccf","cbc4da","a3b6d6"],
	"horizon":["b9d8ee","c3ccd4","8495a5","ffb27a","16284c"],
	"sky":["sunny","overcast","rain","evening","night"],
	"sky_gain":[1.52,1.20,.64,1.55,.13],
	"sky_tint":["ffffff","ffffff","dfe8f5","ffe6cf","9fb8ff"],
	"sky_turn":[.50,.55,.0,.60,.30],
	"fog":[.0006,.0011,.0024,.0011,.0027],
	"fog_tone":["bfd8ee","c0cad3","8b9cab","c4a493","1d3156"],
	"lamps":[.35,1.3,2.1,2.3,3.1],
	"mirror":["5f7f9c","66727e","454f5a","80675f","0a1020"],
	"soffit":[.10,.20,.34,.42,.55],
	"led":[1.02,1.0,1.08,1.22,1.34],
	"crowd":[1.26,.88,.68,.92,.80],
	"crowd_tone":["fff6e6","e9eef5","d3deec","ffe0c8","dbe4f4"],
	"shadow":[.92,.45,.40,.88,.62],
	"exposure":[.92,1.0,1.06,1.03,1.04],
	"bloom":[.40,.38,.60,.75,.95],
	"grass":[Vector3(1,1,1),Vector3(1,1,1),Vector3(1,1,1),Vector3(.74,1.0,.98),Vector3(1.05,.98,.92)],
	# Picture as a whole: depth of the curve, colour of the shadows and of the lights.
	"curve":[.56,.44,.40,.54,.52],
	"dark":["03050a","04060a","04070c","05050c","02040c"],
	"light":["fffaf0","fbfdff","f4f9ff","fff4e4","f8fbff"]
}
## Entry from world/grounds.gd when the match is played at a club's own ground.
var profile := {}
var venue := 1
var venue_name := "Empire Park"
var club := "EMPIRE"
var host_side := 0
var colours := [BLUE,RED]
var fill := .91
var capacity := 0
var attendance := 0
var weather := 0	# the look, a column of LOOK
var sky := {}	# everything about the weather, see career/climate.gd
var quality := 2
var crowd_level := 2
var elapsed := 0.0
var match_node
var score := Vector2i.ZERO
var cheers := Vector2.ZERO

var stand_shade := true	# from the settings
var vivid := false	# the same
var awning: MeshInstance3D	# throws the shadow of the stands, never seen itself
var sun := DirectionalLight3D.new()
var bounce := DirectionalLight3D.new()
var environment := Environment.new()
var gradient := ShaderMaterial.new()
var pitch = preload("res://world/pitch.gd").new()
var crowd = preload("res://world/crowd.gd").new()
var bowl
var stand_material := ShaderMaterial.new()
var board_material := ShaderMaterial.new()
var steel := StandardMaterial3D.new()
var skyline: MultiMeshInstance3D
var air = preload("res://world/weather.gd").new()	# what falls and what lies
var glints: MultiMeshInstance3D
var flags: MultiMeshInstance3D
var contacts: MultiMesh
var screens: Array[Label3D] = []
var extras: Array[Node3D] = []
var glint_material := ShaderMaterial.new()
var flag_material := ShaderMaterial.new()

func _ready() -> void:
	# Turf, contact shadows and supporters keep running behind replays.
	process_mode = Node.PROCESS_MODE_ALWAYS
	var game = get_parent()
	if game.has_method("ground"):
		match_node = game
		host_side = game.get_meta("host_side",0)
		club = str(game.get_meta("host","Empire")).to_upper()
		colours = [game.kits[host_side].shirt,game.kits[1-host_side].shirt]
		var options = game.get_parent().get("options")
		if options:
			venue = options.venue
			sky = Climate.choice(options.weather)
		sky = game.get_meta("weather",sky)
		weather = sky.get("look",0)
		if game.has_signal("session_complete"):
			venue = 6
		elif venue == 0:
			profile = game.get_meta("ground_profile",{})
			venue = profile.get("style",1+club.hash()%5)
			# The ground keeps the club's home colour when they play in another strip.
			colours[0] = game.get_meta("home_colour",colours[0])
	venue_name = profile.get("name",VENUES[venue])
	rng.seed = club.hash()+venue
	fill = rng.randf_range(.80,.985) if venue < 6 else .3
	steel.vertex_color_use_as_albedo = true
	steel.roughness = .8
	_light()
	if venue >= 6: pitch.ground = Training.GRASS
	add_child(pitch)
	air.stadium = self
	add_child(air)
	_corner_flags()
	_flush("Field")
	for n in 3:
		strings.append(Node3D.new())
		add_child(strings[n])
		strings[n].top_level = true
	strings[0].position.y = -9.0
	strings[2].position.x = 99.0
	for side: int in [-1,1]:
		_goal(side)
	_flush("Goal")
	_stands()
	if venue != 6: _technical_area()
	_skyline()
	_contacts()
	apply_quality(quality)

func _box(center: Vector3, size: Vector3, color: Color, yaw := 0.0) -> void:
	boxes.append(Transform3D(Basis(Vector3.UP, yaw).scaled_local(size), center))
	colors.append(color)

func _flush(title: String) -> void:
	if boxes.is_empty(): return
	var mesh := BoxMesh.new()
	var mat := steel
	if title == "Skyline":
		mat = StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = mat
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = mesh
	batch.instance_count = boxes.size()
	for i in boxes.size():
		batch.set_instance_transform(i, boxes[i])
		batch.set_instance_color(i, colors[i])
	var part := MultiMeshInstance3D.new()
	part.name = title
	part.multimesh = batch
	if title in ["Skyline","Truss","Floodlight","Screens"]:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if title == "Skyline":
		skyline = part
	if title == "Truss":
		extras.append(part)
	add_child(part, true)
	boxes.clear()
	colors.clear()

func _light() -> void:
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.shadow_bias = 0.04
	sun.shadow_blur = 1.6
	add_child(sun)
	bounce.light_specular = .35
	add_child(bounce)
	var env := environment
	env.background_mode = Environment.BG_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.
	env.fog_enabled = true
	env.fog_sky_affect = 0.
	env.fog_aerial_perspective = 0.
	env.glow_enabled = true
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.glow_hdr_threshold = .95
	env.glow_bloom = .02
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.04
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	# A static backdrop avoids rebuilding sky reflections on Compatibility.
	var dome := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 320.
	sphere.height = 640.
	gradient.shader = preload("res://world/shaders/sky.gdshader")
	dome.mesh = sphere
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dome.material_override = gradient
	# Drawn after everything that covers it.
	dome.sorting_offset = -4000.
	add_child(dome)
	var sky_node := WorldEnvironment.new()
	sky_node.environment = env
	add_child(sky_node)

func _stripe(a: Vector3, b: Vector3, width := 0.115) -> void:
	var d := b-a
	_box((a+b)*0.5+Vector3.UP*HEIGHT*0.5,Vector3(width,HEIGHT,d.length()+.01),WHITE,atan2(d.x,d.z))

func _corner_flags() -> void:
	for s: int in [-1,1]:
		for t: int in [-1,1]:
			var corner := Vector3(52.5*s,0,34*t)
			_box(corner+Vector3.UP*.78,Vector3(.04,1.56,.04),WHITE)
			_box(corner+Vector3(s*.23,1.40,0),Vector3(.46,.32,.02),colours[0])

const Netting = preload("res://game/netting.gd")
## Where the ball has met a net, the push, and the seconds since then (as x). See netting.gd.
var strings: Array[Node3D] = []
var swinging := false
var nets := {}	# the cloth of each goal by its side, -1 or 1
var bars := {}	# and the paint of its crossbar, which a camera behind the goal looks through

func _goal(side: int) -> void:
	var x := 52.5*side
	var bar := MeshInstance3D.new()
	bar.name = "Crossbar"
	bar.mesh = BoxMesh.new()
	bar.mesh.size = Vector3(.12,.12,7.56)
	bar.position = Vector3(x,2.5,0)
	bars[side] = steel.duplicate()
	bars[side].albedo_color = WHITE
	bar.material_override = bars[side]
	add_child(bar)
	for s: int in [-1,1]:
		_box(Vector3(x,1.25,s*3.72),Vector3(.12,2.5,.12),WHITE)
		_beam(Vector3(x+side*2.1,.04,s*3.72),Vector3(x+side*.9,2.44,s*3.72),.05,STEEL.lightened(.3))
		_box(Vector3(x+side*1.05,.04,s*3.72),Vector3(2.1,.08,.06),WHITE)
	_box(Vector3(x+side*2.1,.04,0),Vector3(.06,.08,7.5),WHITE)
	# One transparent cloth per goal. Its mesh lines are drawn analytically.
	var net := SurfaceTool.new()
	net.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile: Array = Netting.PROFILE
	var run := [0.,.88,1.79,2.63,3.52]
	# Fine enough to bend: along the profile, across the goal, and how loose each point is.
	var fine := func(u: float) -> Array:
		var n := clampi(int(u),0,3)
		return [profile[n].lerp(profile[n+1],u-n),lerpf(run[n],run[n+1],u-n)]
	var rows := 14
	var columns := 30
	for i in rows:
		for j in columns:
			var corners := []
			for item in [[i,j],[i+1,j],[i+1,j+1],[i,j+1]]:
				var u: float = 4.0*item[0]/rows
				var z: float = -3.7+7.4*item[1]/columns
				var at: Array = fine.call(u)
				# The cord sags between its fixings.
				var slack: float = .10*sin(PI*u/4.)*sin(PI*(z+3.7)/7.4)
				# Pegged down behind, but not tightly.
				var loose: float = maxf(pow(sin(PI*clampf(u/4.,0,1)),.55),smoothstep(3.0,4.0,u)*.55)*lerpf(.25,1.0,smoothstep(0.0,.9,3.7-absf(z)))
				corners.append([Vector3(x+side*(at[0].x+slack),at[0].y-slack*.5,z),Vector2(z,at[1]),loose])
			for n in [0,1,2,0,2,3]:
				net.set_color(Color(corners[n][2],0,0))
				net.set_uv(corners[n][1])
				net.add_vertex(corners[n][0])
	for s: int in [-1,1]:
		for i in 10:
			for k in 6:
				var corners := []
				for item in [[i,k],[i+1,k],[i+1,k+1],[i,k+1]]:
					var edge: Vector2 = fine.call(4.0*item[0]/10.0)[0]
					var p := Vector2(edge.x,edge.y*item[1]/6.0)
					corners.append([p,sin(PI*item[1]/6.0)*smoothstep(0.0,.5,edge.x)])
				for n in [0,1,2,0,2,3]:
					net.set_color(Color(corners[n][1],0,0))
					net.set_uv(corners[n][0])
					net.add_vertex(Vector3(x+side*corners[n][0].x,corners[n][0].y,s*3.71))
	var node := MeshInstance3D.new()
	node.name = "Net"
	node.mesh = net.commit()
	var cord := ShaderMaterial.new()
	cord.shader = preload("res://world/shaders/net.gdshader")
	node.material_override = cord
	nets[side] = cord
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

func _stands() -> void:
	stand_material.shader = preload("res://world/shaders/stand.gdshader")
	stand_material.set_shader_parameter("building",preload("res://art/ground/building.webp"))
	board_material.shader = preload("res://world/shaders/boards.gdshader")
	board_material.set_shader_parameter("adverts",preload("res://art/boards.png"))
	board_material.set_shader_parameter("club",colours[0])
	add_child(crowd)
	if venue == 6:
		# Training pitches only have a rail and a line of trees beyond it.
		for side: int in [-1,1]:
			for spec in [[Vector3(0,0,side*40.),Vector3(122,1,.07)],[Vector3(side*60.,0,0),Vector3(.07,1,80)]]:
				_box(spec[0]+Vector3.UP*1.02,spec[1]*Vector3(1,.07,1),WHITE)
				_box(spec[0]+Vector3.UP*.5,spec[1]*Vector3(1,.06,1),STEEL)
		for i in 61:
			for side: int in [-1,1]: _box(Vector3(i*2.-60.,.5,side*40.),Vector3(.06,1,.06),STEEL)
		_flush("Fence")
		var ground := Training.new()
		add_child(ground)
		ground.build(self,colours[0],rng.randi())
		_glints(ground.lamps,true)
		return
	bowl = Bowl.new()
	bowl.plan(Bowl.ground(profile) if venue < 6 and not profile.is_empty() else Bowl.DESIGNS[venue],colours[0],colours[1])
	var people: Dictionary = bowl.build(rng,fill)
	bowl.boards(12.5)
	capacity = people.capacity
	crowd.fill(people,colours,rng)
	attendance = crowd.attendance
	for item in [[bowl.stand,stand_material,"Terrace"],[bowl.ribbon,board_material,"Boards"]]:
		var node := MeshInstance3D.new()
		node.name = item[2]
		node.mesh = item[0].commit()
		node.material_override = item[1]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	if venue == 7:
		var ground := Training.new()
		add_child(ground)
		ground.build(self,colours[0],rng.randi(),venue_name if not profile.is_empty() else "Academy")
		bowl.lamps.append_array(ground.lamps)
	_truss()
	_landmarks()
	_screens()
	if bowl.design.roof != "ring" and venue != 7: _pylons()
	_glints(bowl.lamps,bowl.design.roof != "ring")
	_flags()
	if match_node and str(match_node.get_meta("stand","")) != "": name_stand(match_node.get_meta("stand"))

# Features that make a few famous grounds recognisable from the pitch.
func _landmarks() -> void:
	var kind: String = bowl.design.get("name","")
	var pale: bool = colours[0].get_luminance() < .5
	for card: Array in bowl.cards:
		var tone: Color = WHITE if pale else Color("15181f")
		if not card[1]: tone = colours[0].darkened(rng.randf()*.16)
		_box(card[0]+Vector3(-.34,.94,0),Vector3(.05,.56,.60),tone)
	if not bowl.cards.is_empty():
		# The name of the end hangs from the back wall above its last row.
		_sign(Vector3(61+bowl.depth+1.9,bowl.top+2.7,0),PI/2,bowl.design.sign,1.9,WHITE)
	_flush("Cards")
	var reach := Vector2(61+bowl.depth+2.,41+bowl.depth+2.)
	if kind == "Wall":
		# Yellow masts lean over the roof on cables.
		for x: int in [-1,1]:
			for z: int in [-1,1]:
				for spot: Vector2 in [Vector2(reach.x,reach.y-20),Vector2(reach.x-24,reach.y)]:
					var out := Vector3(x,0,0) if spot.x == reach.x else Vector3(0,0,z)
					var foot := Vector3(x*spot.x,0,z*spot.y)+out*2.
					var tip: Vector3 = foot+Vector3.UP*(bowl.roof_height+20.)+out*3.
					_beam(foot,tip,1.3,Color("ffd400"))
					for pull: float in [11.,17.]:
						_beam(tip,Vector3(foot.x,bowl.roof_height+1.5,foot.z)-out*pull,.24,Color("20242c"))
	elif kind == "Towers":
		# Ramped concrete drums at the corners carry red roof girders.
		for x: int in [-1,1]:
			for z: int in [-1,1]:
				var foot := Vector3(x*(reach.x-3.),0,z*(reach.y-3.))
				var tall: float = bowl.roof_height+5.
				for level in 15:
					for turn in 3:
						_box(foot+Vector3.UP*(level+.5)*tall/15.,Vector3(9.,tall/15.*.74,9.),Color("b9bdc2") if level%2 else Color("8f959d"),turn*PI/6.)
		for z: int in [-1,1]:
			var a := Vector3(-reach.x+3,bowl.roof_height+5,z*(reach.y-9))
			var b := Vector3(reach.x-3,bowl.roof_height+5,z*(reach.y-9))
			for lift: float in [0.,4.2]: _beam(a+Vector3.UP*lift,b+Vector3.UP*lift,.9,Color("c4242b"))
			for n in 20:
				_beam(a.lerp(b,n/20.)+Vector3.UP*4.2*(n%2),a.lerp(b,(n+1)/20.)+Vector3.UP*4.2*((n+1)%2),.5,Color("c4242b"))
	_flush("Landmarks")

# Slim lattice above the roof edge, in the project's own zigzag motif.
func _truss() -> void:
	if not bowl.covered: return
	for block in bowl.blocks:
		if bowl.design.roof=="main" and block.side!=0: continue
		var run: PackedFloat32Array = block.marks(bowl.lip)
		for i in block.base.size()-1:
			var a: Vector3 = block.at(i,bowl.lip+.6)+Vector3.UP*(bowl.roof_height+1.7)
			var b: Vector3 = block.at(i+1,bowl.lip+.6)+Vector3.UP*(bowl.roof_height+1.7)
			var rise := Vector3.UP*2.1
			_beam(a+rise,b+rise,.16,WHITE)
			var count := maxi(1,roundi((run[i+1]-run[i])/3.4))
			for n in count:
				var p := a.lerp(b,float(n)/count)
				var q := a.lerp(b,(n+1.)/count)
				_beam(p,p.lerp(q,.5)+rise,.1,WHITE)
				_beam(p.lerp(q,.5)+rise,q,.1,WHITE)
			var back: Vector3 = block.at(i,bowl.depth+2.4)+Vector3.UP*(bowl.roof_height-2.4)
			_beam(a+rise,back,.12,STEEL)
	_flush("Truss")

func _screens() -> void:
	# Two boards on opposite corners face the centre spot.
	for s: int in [-1,1]:
		var at := Vector3(s*58.5,0,-s*39.5) if bowl.design.get("open",false) else Vector3(s*(61+bowl.depth*.44),0,-s*(41+bowl.depth*.44))
		var out := Vector3(at.x,0,at.z).normalized()
		if bowl.design.get("open",false): at += out*4.
		var yaw := atan2(out.x,out.z)
		var y := 8.6 if bowl.design.get("open",false) else maxf(9.5,bowl.roof_height-5.4)
		var screen := at+Vector3.UP*y
		_box(screen,Vector3(12.4,5.5,.7),Color("0a0f1a"),yaw)
		if bowl.design.get("open",false):
			for side: int in [-1,1]:
				_box(at+Vector3(cos(yaw),0,-sin(yaw))*side*4.6+Vector3.UP*(y-2.7)*.5,Vector3(.4,y-2.7,.4),STEEL,yaw)
		var face := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(11.9,5.)
		face.mesh = quad
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.albedo_color = Color("0b1c48")
		face.material_override = glow
		face.position = screen-out*.37
		face.rotation.y = yaw+PI
		add_child(face)
		_sign(screen-out*.42+Vector3.UP*1.45,yaw,venue_name.to_upper(),.82,WHITE)
		screens.append(_sign(screen-out*.42-Vector3.UP*.55,yaw,"0   –   0",2.5,LIME))
	_flush("Screens")

func _pylons() -> void:
	for s: int in [-1,1]:
		for t: int in [-1,1]:
			var reach: float = bowl.depth*.72+5.
			var foot := Vector3(s*(58+reach),0,t*(38+reach))
			var out := Vector3(foot.x,0,foot.z).normalized()
			var right := Vector3(out.z,0,-out.x)
			var yaw := atan2(out.x,out.z)
			var tall: float = maxf(27.,bowl.top+15.)
			for side: int in [-1,1]:
				_beam(foot+right*side*1.5,foot+right*side*.9+Vector3.UP*tall,.4,STEEL)
			for n in 9:
				var h := tall*n/9.
				_beam(foot+right*(1.5-.6*n/9.)+Vector3.UP*h,foot-right*(1.5-.6*(n+1)/9.)+Vector3.UP*(h+tall/9.),.16,STEEL)
			var panel := foot+Vector3.UP*(tall+2.)
			_box(panel,Vector3(8.4,4.6,.5),NAVY,yaw)
			for row in 5:
				for col in 8:
					bowl.lamps.append(panel+right*(col-3.5)*.98+Vector3.UP*(row-2)*.88-out*.4)
	_flush("Floodlight")

# Additive stars on the lamps stand in for lens glare and roof haze.
func _glints(lamps: Array[Vector3], clustered: bool) -> void:
	if lamps.is_empty(): return
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	glint_material.shader = preload("res://world/shaders/glint.gdshader")
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = quad
	# Besides the stars some wide clouds of light, as the damp air of an evening has them.
	var every := maxi(1,lamps.size()/26)
	var clouds := (lamps.size()+every-1)/every
	batch.instance_count = lamps.size()+clouds
	for i in clouds:
		batch.set_instance_transform(lamps.size()+i,Transform3D(Basis.IDENTITY,lamps[i*every]))
		batch.set_instance_custom_data(lamps.size()+i,Color(rng.randf(),rng.randf_range(2.2,3.4),0,1))
	for i in lamps.size():
		batch.set_instance_transform(i,Transform3D(Basis.IDENTITY,lamps[i]))
		var size := 2.3 if clustered and i>=lamps.size()-160 else 5.2
		batch.set_instance_custom_data(i,Color(rng.randf(),size/10.,1. if i%3==0 or clustered else .45,0))
	glints = MultiMeshInstance3D.new()
	glints.multimesh = batch
	glints.material_override = glint_material
	glints.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glints.extra_cull_margin = 8.
	add_child(glints)

func _flags() -> void:
	var places: Array[Vector3] = []
	var people: MultiMesh = crowd.batches[0] if crowd.batches.size() else null
	if people == null: return
	for i in range(0,people.instance_count,maxi(1,people.instance_count/110)):
		places.append(people.get_instance_transform(i).origin)
	var cloth := PlaneMesh.new()
	cloth.orientation = PlaneMesh.FACE_Z
	cloth.size = Vector2(1.7,1.1)
	cloth.subdivide_width = 6
	flag_material.shader = preload("res://world/shaders/flag.gdshader")
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.use_custom_data = true
	batch.mesh = cloth
	batch.instance_count = places.size()
	for i in places.size():
		var facing := atan2(-places[i].x*.5,-places[i].z)+rng.randf_range(-.5,.5)
		batch.set_instance_transform(i,Transform3D(Basis(Vector3.UP,facing).scaled_local(Vector3.ONE*rng.randf_range(.7,1.25)),places[i]+Vector3.UP*2.5))
		batch.set_instance_color(i,(colours[0] as Color).lightened(.1*rng.randf()))
		batch.set_instance_custom_data(i,Color(rng.randf(),rng.randi_range(0,2)/2.,0,0))
	flags = MultiMeshInstance3D.new()
	flags.multimesh = batch
	flags.material_override = flag_material
	flags.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flags)

func _beam(start: Vector3, end: Vector3, width: float, tint: Color) -> void:
	var axis := end-start
	var basis := Basis.looking_at(axis).scaled_local(Vector3(width,width,axis.length()))
	boxes.append(Transform3D(basis,start.lerp(end,.5)))
	colors.append(tint)

func _sign(at: Vector3, yaw: float, caption: String, height: float, tint: Color) -> Label3D:
	var label := Label3D.new()
	label.text = caption
	label.font_size = 64
	label.pixel_size = height/64.
	label.outline_size = 0
	label.double_sided = false
	label.modulate = tint
	label.position = at
	label.rotation.y = yaw+PI
	add_child(label)
	return label

func _skyline() -> void:
	# Muted distant silhouettes keep contrast on the action.
	for ring in 2:
		var haze := Color("#93c2e4") if ring == 0 else Color("#7ca9d0")
		var radius := 225.0 if ring == 0 else 155.0
		for i in 64:
			var theta := TAU*(i+ring*.5)/64.
			var out := Vector3(sin(theta),0,cos(theta))
			var base := out*(radius+rng.randf_range(-9,9))
			var height := rng.randf_range(16.,33.)+ring*1.2
			var width := rng.randf_range(10.,24.)
			var tint := haze.lightened(rng.randf()*.19)
			var roof := base+Vector3.UP*height
			_box(base+Vector3.UP*height*.5,Vector3(width,height,12),tint,theta)
			_box(roof+Vector3.UP,Vector3(width*.6,2.,9),tint,theta)
			if i%3 == 0:
				_box(roof+Vector3.UP*4,Vector3(.4,8,.4),tint,theta)
			for floor_index in 5:
				_box(roof-out*6.1-Vector3.UP*(floor_index*2.8+1.8),Vector3(width*.9,1.15,.2),haze,theta)
	_flush("Skyline")

const ContactShadows := preload("res://world/contact_shadows.gd")
const BASE_CONTACTS := 23*4

# Soft occlusion where boots meet turf, plus the crossed shadows cast by the
# other floodlights after dark. One draw call covers both teams and the ball.
const SPREAD := [Vector2(.86,.5),Vector2(-.86,.5),Vector2(.3,-.95)]
var contact_node: MultiMeshInstance3D
func _contacts() -> void:
	if match_node == null: return
	contact_node = ContactShadows.batch(BASE_CONTACTS+22*ContactShadows.PER_PLAYER)
	contacts = contact_node.multimesh
	contact_node.custom_aabb = AABB(Vector3(-70,-1,-50),Vector3(140,3,100))
	add_child(contact_node)

## The teams have changed ends: the whole ground turns round, with its lights.
func turn(on: bool) -> void:
	rotation.y = PI if on else 0.0
	reset_physics_interpolation()

func _ground_contacts(lens: Camera3D) -> void:
	if contacts == null or match_node.players.size() < 22 or match_node.ball == null: return
	var visible_count := BASE_CONTACTS
	var eye := lens.global_position if lens else Vector3.INF
	var to_floor := global_transform.affine_inverse()
	var night := .30 if weather >= 3 else .0
	var here := transform.affine_inverse()
	for i in 23:
		var body: Node3D = match_node.players[i] if i<22 else match_node.ball
		var p: Vector3 = here*body.position
		var size := .92 if i<22 else .34
		var lift := maxf(0.,p.y-(0. if i<22 else .11))
		var strength := (.62 if i<22 else .7)*clampf(1.-lift*.8,0.,1.) if body.visible else 0.
		if i<22 and body.pelvis:
			var hip: Vector3 = here.basis*(body.basis*body.pelvis.position)
			p += Vector3(hip.x,0,hip.z)*.7
			if body.pelvis.position.y<.6: size = 1.5
			var distance := eye.distance_squared_to(body.global_position)
			if body.visible and distance < 14.0*14.0:
				var fade := 1.0-smoothstep(9.0*9.0,14.0*14.0,distance)
				ContactShadows.feet(contacts,visible_count,body,to_floor,.75*fade,.009)
				visible_count += ContactShadows.PER_PLAYER
				strength *= 1.0-.42*fade
		contacts.set_instance_transform(i*4,Transform3D(Basis.from_scale(Vector3(size,1,size)),Vector3(p.x,.008,p.z)))
		contacts.set_instance_custom_data(i*4,Color(strength,0,0,0))
		for n in 3:
			var away: Vector2 = SPREAD[n].normalized()
			var length := 1.9 if i<22 else .4
			var basis := Basis(Vector3(-away.y,0,away.x)*(.62 if i<22 else .26),Vector3.UP,Vector3(away.x,0,away.y)*length)
			contacts.set_instance_transform(i*4+n+1,Transform3D(basis,Vector3(p.x+away.x*(length*.42+lift),.006,p.z+away.y*(length*.42+lift))))
			contacts.set_instance_custom_data(i*4+n+1,Color(night*(1. if body.visible else 0.),1,0,0))
	contacts.visible_instance_count = visible_count

func apply_quality(level: int) -> void:
	level = clampi(level,0,2)
	apply_visuals(level,level,level,level,level,sky if not sky.is_empty() else weather)

func _pick(key: String): return LOOK[key][weather]

## `conditions` is one of WEATHER by number or a whole sky.
func apply_visuals(level: int, shadow: int, density: int, turf: int, detail: int, conditions) -> void:
	quality = level
	sky = conditions if conditions is Dictionary else Climate.choice(conditions)
	weather = sky.look
	if match_node and "elements" in match_node and match_node.elements.sky != sky: match_node.elements.set_sky(sky)
	crowd_level = density
	if not skyline: return
	sun.shadow_enabled = shadow > 0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if shadow < 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 52 if shadow < 2 else 78
	sun.directional_shadow_split_1 = .1
	sun.directional_shadow_pancake_size = 20
	sun.rotation_degrees = Vector3(_pick("pitch"),_pick("yaw")+_bearing(),0)
	_awning(shadow)
	sun.light_energy = _pick("key")
	sun.light_color = Color(_pick("key_tone"))
	sun.shadow_opacity = _pick("shadow")
	if awning and awning.visible: sun.shadow_opacity = minf(sun.shadow_opacity,.62)	# the sky still lights the shade
	bounce.rotation_degrees = Vector3(-34,_pick("yaw")+_bearing()+172.,0)
	bounce.light_energy = _pick("fill")
	bounce.light_color = Color(_pick("fill_tone"))
	bounce.visible = level > 0
	environment.background_color = Color(_pick("horizon"))
	environment.ambient_light_color = Color(_pick("ambient_tone"))
	environment.ambient_light_energy = _pick("ambient")*(1. if level>0 else 1.25)
	environment.fog_light_color = Color(_pick("fog_tone"))
	environment.fog_density = _pick("fog")
	environment.tonemap_exposure = _pick("exposure")*(1.0 if level > 0 else 1.10)
	environment.glow_enabled = level > 0
	environment.glow_intensity = _pick("bloom")
	_grade()
	# Only the sky in use is kept in memory.
	gradient.set_shader_parameter("photo",load("res://art/sky/%s.webp"%_pick("sky")))
	gradient.set_shader_parameter("horizon",Color(_pick("horizon")))
	gradient.set_shader_parameter("photo_gain",_pick("sky_gain"))
	gradient.set_shader_parameter("photo_tint",Color(_pick("sky_tint")))
	gradient.set_shader_parameter("turned",_pick("sky_turn"))
	stand_material.set_shader_parameter("glow",_pick("soffit"))
	stand_material.set_shader_parameter("lamps",_pick("lamps"))
	stand_material.set_shader_parameter("mirror",Color(_pick("mirror")))
	board_material.set_shader_parameter("power",_pick("led"))
	crowd.light(Color(_pick("crowd_tone")),_pick("crowd")*1.5)
	crowd.flash([0.,0.,0.,.35,1.][weather])
	flag_material.set_shader_parameter("power",_pick("crowd"))
	glint_material.set_shader_parameter("power",[0.,.18,.55,.62,1.][weather])
	if glints: glints.visible = weather>0 and detail>0
	if flags: flags.visible = detail>0 and density>0
	pitch.apply(turf,venue==5 or (venue==4 and profile.is_empty()),smoothstep(.0,.75,float(sky.wet)),[0,0,1,2,0,3,1,2][absi(club.hash()/7)%8] if venue < 6 else 0)
	pitch.tint(_pick("grass"))
	pitch.surface.set_shader_parameter("pools",[.0,.0,.06,.10,.26][weather])
	air.show_sky(sky,level)
	_overcast()
	if contact_node: contact_node.visible = shadow>0
	skyline.visible = detail > 0
	skyline.multimesh.visible_instance_count = skyline.multimesh.instance_count if detail==2 else skyline.multimesh.instance_count/2
	var city := skyline.multimesh.mesh.material as StandardMaterial3D
	city.albedo_color = Color(["e6eef5","b9c1c9","76838f","c98f86","101a33"][weather])
	for node in extras: node.visible = detail > 0
	crowd.density([.4,.75,1.][density])
	if density == 0:
		cheers = Vector2.ZERO
		crowd.react(0,0)

## The curve of the whole picture. Contrast as a setting takes the same off every channel and
## leaves grass without any blue and red shirts without any green, which looks like neon.
func _grade() -> void:
	var dark := Color(_pick("dark"))
	var light := Color(_pick("light"))
	var depth: float = _pick("curve")+(.30 if vivid else 0.0)
	environment.adjustment_saturation = 1.22 if vivid else 1.07
	var ramp := Gradient.new()
	var at := PackedFloat32Array()
	var tones := PackedColorArray()
	for n in 17:
		var v := n/16.0
		# Darker below the middle, lighter above, and flat at both ends.
		var s := lerpf(v,v*v*(3.0-2.0*v),depth)
		at.append(v)
		tones.append(Color(lerpf(dark.r,light.r,s),lerpf(dark.g,light.g,s),lerpf(dark.b,light.b,s)))
	ramp.offsets = at
	ramp.colors = tones
	var strip := GradientTexture1D.new()
	strip.width = 256
	strip.gradient = ramp
	environment.adjustment_color_correction = strip

## What rain, fog and snow do to the light of the hour.
func _overcast() -> void:
	var dark := weather == 4
	var veil: float = maxf(maxf(sky.fog,smoothstep(.45,1.0,float(sky.snow))*.62),smoothstep(.6,1.0,float(sky.rain))*.42)
	if veil > 0.0:
		var mist := Color("3b475a") if dark else Color("c3ccd4")
		environment.fog_density = maxf(environment.fog_density,.0008+.0108*veil*veil+.0020*veil)
		environment.fog_light_color = environment.fog_light_color.lerp(mist,minf(1.0,veil*1.4))
		environment.background_color = environment.background_color.lerp(mist,veil)
		gradient.set_shader_parameter("horizon",Color(_pick("horizon")).lerp(mist,veil))
		gradient.set_shader_parameter("photo_gain",_pick("sky_gain")*(1.0-(.45 if dark else .25)*veil))
		gradient.set_shader_parameter("photo_tint",Color(_pick("sky_tint")).lerp(mist,veil*.8))
		sun.light_energy *= 1.0-.34*veil
		sun.shadow_opacity *= 1.0-.55*veil
	if dark and sky.rain+sky.snow > 0.0: gradient.set_shader_parameter("photo_gain",_pick("sky_gain")*.45)
	if sky.cover > 0.0:
		# A white ground throws the light back up.
		bounce.light_energy += .26*sky.cover
		environment.ambient_light_energy += .10*sky.cover
		environment.ambient_light_color = environment.ambient_light_color.lerp(Color("dbe6f6"),.45*sky.cover)
	flag_material.set_shader_parameter("wind",sky.wind)
	if match_node and "audio" in match_node and match_node.audio and match_node.audio.has_method("weather"): match_node.audio.weather(sky)
	for stand in [crowd.home,crowd.away]:
		stand.set_shader_parameter("coats",.72*smoothstep(13.0,1.0,float(sky.temp)))
		stand.set_shader_parameter("ponchos",.34*smoothstep(.2,.7,float(sky.rain)))
	if match_node and "ball" in match_node and match_node.ball and match_node.ball.has_method("dress"): match_node.ball.dress(sky.cover > .25)

## Grounds do not all face the same way, so the sun stands somewhere else in each of them, but
## never behind the far stand, where it would shine into the lens.
func _bearing() -> float:
	if weather not in [Climate.SUN,Climate.DUSK] or bowl == null: return 0.0
	return [0.0,-30.0,68.0,96.0][absi(club.hash()/11)%4]

## On a clear day the stands throw their shadow on the pitch, longer the lower the sun is.
func _awning(shadow: int) -> void:
	var wanted: bool = stand_shade and bowl != null and shadow > 0 and weather in [Climate.SUN,Climate.DUSK] and sky.fog == 0.0
	if awning: awning.visible = wanted
	if not wanted: return
	if weather == Climate.SUN: sun.rotation_degrees.x = -clampf(sky.get("sun",50.0),30.0,64.0)
	var tall := 1.0 if weather == Climate.SUN else .42
	if awning == null:
		awning = MeshInstance3D.new()
		awning.name = "Awning"
		awning.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		var both := StandardMaterial3D.new()
		both.cull_mode = BaseMaterial3D.CULL_DISABLED
		awning.material_override = both
		add_child(awning)
	if awning.get_meta("tall",0.0) != tall:
		awning.set_meta("tall",tall)
		awning.mesh = bowl.shade(tall)
	# It has to reach across the whole pitch. The players in front stay in the sharp part.
	sun.directional_shadow_max_distance = 125
	sun.directional_shadow_split_1 = .34
	sun.directional_shadow_pancake_size = 110	# up to the roof on the side of the sun

func set_atmosphere(value: float) -> void:
	if match_node:
		var current := Vector2i(match_node.home,match_node.away)
		if current != score:
			var goals := current-score
			score = current
			for screen in screens:
				screen.text = "%d   –   %d"%[score[host_side],score[1-host_side]]
			if crowd_level > 0 and (goals.x>0 or goals.y>0):
				cheers = Vector2(1,0) if goals[host_side]>0 else Vector2(0,1)
	if crowd_level > 0:
		crowd.react(clampf(value+cheers.x-cheers.y*.85,0.,1.),clampf(value+cheers.y-cheers.x*.85,0.,1.))
	board_material.set_shader_parameter("party",smoothstep(.1,.35,cheers.x))

## A cloth that supporters hang over the front of the far stand for one player.
func banner(words: String, cloth: Color, ink: Color) -> void:
	if bowl == null or bowl.blocks.is_empty(): return
	var front := -41.0
	for block in bowl.blocks:
		var at: Vector3 = block.at(.5,0)
		if at.z < -35 and absf(at.x) < 30: front = maxf(front,at.z)
	var wide := clampf(3.2+words.length()*.98,8.0,17.0)
	var sheet := MeshInstance3D.new()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 41:
		# It sags between the knots and is not quite flat.
		var f := i/40.0
		var sag := .10*absf(sin(f*PI*5.0))
		for low in [0.0,1.0]:
			tool.set_normal(Vector3(.25*sin(f*31.0),0,1).normalized())
			tool.add_vertex(Vector3((f-.5)*wide,2.95-sag-low*(1.75-sag*.6),.05*sin(f*31.0)*(.4+low)))
	sheet.mesh = tool.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = cloth
	m.roughness = .9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	sheet.material_override = m
	sheet.position = Vector3(-24,0,front+.16)
	sheet.name = "Banner"
	add_child(sheet)
	var label := Label3D.new()
	label.text = words
	label.font = preload("res://art/Display.ttf")
	label.font_size = 128
	label.pixel_size = 1.28/128.0
	label.modulate = ink
	label.outline_size = 0
	label.shaded = true
	label.position = Vector3(0,2.02,.13)
	sheet.add_child(label)
	var room := label.font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,128).x*label.pixel_size
	if room > wide-.8: label.pixel_size *= (wide-.8)/room

## The far stand carries the name of a player: letters on the edge of the roof, or above
## the last row where there is none.
var stand_sign := Vector3.ZERO
func name_stand(words: String) -> void:
	if stand_sign != Vector3.ZERO or bowl == null or bowl.blocks.is_empty(): return
	var roofed: bool = bowl.covered and str(bowl.design.roof) == "ring"
	var tall := 2.3 if roofed else 1.6
	stand_sign = Vector3(0,bowl.roof_height+2.9,-(41+bowl.lip)) if roofed else Vector3(0,bowl.top+3.2,-(41+bowl.depth+1.9))
	var label := _sign(stand_sign,PI,words,tall,WHITE)
	label.font = preload("res://art/Display.ttf")
	label.shaded = false
	var room := label.font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,64).x*label.pixel_size
	_box(stand_sign-Vector3(0,.05,.22),Vector3(room+2.4,tall*1.35,.2),colours[0].darkened(.35) if colours[0].get_luminance() < .30 else NAVY)
	_box(stand_sign-Vector3(0,tall*.74,.12),Vector3(room+2.4,.14,.3),WHITE)
	_flush("Stand sign")

## The lamps go down to a share of what they give.
func dim(share: float) -> void:
	sun.light_energy = _pick("key")*share
	bounce.light_energy = _pick("fill")*share
	environment.ambient_light_energy = _pick("ambient")*(1. if quality>0 else 1.25)*lerpf(.22,1.0,share)
	gradient.set_shader_parameter("photo_gain",_pick("sky_gain")*lerpf(.35,1.0,share))
	stand_material.set_shader_parameter("glow",_pick("soffit")*share)
	stand_material.set_shader_parameter("lamps",_pick("lamps")*share)
	crowd.light(Color(_pick("crowd_tone")),_pick("crowd")*1.5*share)
	glint_material.set_shader_parameter("power",[0.,.18,.55,.62,1.][weather]*share)

## Home supporters hold up coloured cards, 0 none and 1 all of them.
var cards := 0.0
func tifo(share: float) -> void:
	cards = share
	crowd.home.set_shader_parameter("card_a",colours[0])
	var second: Color = match_node.kits[host_side].trim if match_node else Color.WHITE
	crowd.home.set_shader_parameter("card_b",second if absf(second.get_luminance()-colours[0].get_luminance())>.18 else Color.WHITE)
	crowd.home.set_shader_parameter("cards",share)

func _process(dt: float) -> void:
	elapsed += dt
	if cards > 0 and match_node and match_node.get("opened"):
		cards = maxf(0,cards-dt*.12)
		crowd.home.set_shader_parameter("cards",cards)
	cheers = cheers.move_toward(Vector2.ZERO,dt*.2)
	board_material.set_shader_parameter("clock",elapsed)
	if crowd_level > 0:
		crowd.advance(dt)
		flag_material.set_shader_parameter("clock",elapsed)
	var lens := get_viewport().get_camera_3d()
	if lens: pitch.follow(lens.global_position,dt)
	air.advance(dt,lens)
	_ground_contacts(lens)
	var since := strings[2].position.x
	if since < 6.0 or swinging:
		swinging = since < 6.0
		for side in nets:
			nets[side].set_shader_parameter("hit",strings[0].position)
			nets[side].set_shader_parameter("pull",strings[1].position)
			nets[side].set_shader_parameter("age",since)

func _technical_area() -> void:
	# The player tunnel runs beneath the first five rows of the far stand.
	_box(Vector3(0,.015,-40.1),Vector3(5.5,.03,10),NAVY)
	_box(Vector3(0,3.14,-41.25),Vector3(5.5,.25,7.25),NAVY)
	_box(Vector3(0,1.5,-44.7),Vector3(5.5,3,.2),Color("#070915"))
	_box(Vector3(0,3.1,-37.55),Vector3(5.5,.75,.28),BLUE)
	_sign(Vector3(0,3.1,-37.39),PI,venue_name.to_upper(),.42*minf(1.0,15.0/maxf(1,venue_name.length())),WHITE)
	for i in 5:
		_box(Vector3(0,2.98,-38.2-i*1.48),Vector3(3,.06,.13),WHITE)
	for side: int in [-1,1]:
		var tint: Color = colours[0 if side < 0 else 1]
		_box(Vector3(2.55*side,1.5,-41.25),Vector3(.28,3,7.25),NAVY)
		_box(Vector3(2.55*side,1.5,-37.55),Vector3(.35,3,.3),tint)
		_box(Vector3(2.4*side,.85,-41.25),Vector3(.1,.12,7.25),tint)
		_box(Vector3(2.1*side,.034,-40.1),Vector3(.11,.015,10),LIME)
		var bench := Vector3(7.7*side,0,-39)
		_box(bench+Vector3.UP*.065,Vector3(8.8,.13,2.3),STEEL)
		_box(bench+Vector3(0,1.1,-1),Vector3(8.8,2.2,.16),NAVY)
		_box(bench+Vector3.UP*2.16,Vector3(8.8,.17,2.25),tint)
		_box(bench+Vector3(0,2.16,1.13),Vector3(8.8,.055,.035),WHITE)
		for end: int in [-1,1]:
			_box(bench+Vector3(4.35*end,1,0),Vector3(.11,2,2.2),NAVY)
			_box(bench+Vector3(4.35*end,1,1.1),Vector3(.13,2,.13),tint)
			_stripe(bench+Vector3(4.6*end,0,1.2),bench+Vector3(4.6*end,0,3.8),.075)
		for j in 12:
			var seat := bench+Vector3((j-5.5)*.67,.56,-.22)
			_box(seat,Vector3(.54,.14,.58),tint)
			_box(seat+Vector3(0,.42,-.29),Vector3(.54,.84,.11),tint)
			_box(seat+Vector3(0,-.25,0),Vector3(.24,.42,.39),NAVY)
			_box(seat+Vector3(0,.87,-.29),Vector3(.34,.12,.11),WHITE)
			var mark := bench+Vector3((j-5.5)*.76,0,3.8)
			_stripe(mark-Vector3.RIGHT*.23,mark+Vector3.RIGHT*.23,.075)
	_flush("Dugouts")
