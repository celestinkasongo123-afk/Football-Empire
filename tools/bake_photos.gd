extends SceneTree
## Shoots the picture library in the game's own stadiums. Shirts, seats, scarves
## and flags are marker pink and marker cyan, ui/photo_desk.gd puts the colours
## of a club in their place. Needs a display:
## FE_OUT=folder FE_PART=0 FE_PARTS=4 godot --rendering-driver opengl3 --script tools/bake_photos.gd
## tools/bake_photos.py then packs the pictures into art/photos.
const Stadium := preload("res://world/stadium.gd")
const Athlete := preload("res://world/athlete.gd")
const Lens := preload("res://world/lens.gd")
const Props := preload("res://world/props.gd")
const Desk := preload("res://ui/photo_desk.gd")
const ONE := Color("ff00ff")
const TWO := Color("00ffff")
const TYPES := {"Compact":0,"Terrace":1,"Pavilion":2,"Local":3,"Grand":4,"Halo":5}
const FAMOUS := {"Wall":"Signal Iduna Park","Kop":"Anfield","Gallery":"Santiago Bernabéu","Towers":"San Siro"}
const SUN := 0
const CLOUD := 1
const RAIN := 2
const DUSK := 3
const NIGHT := 4
var lens
var world: Node3D
var ground
var rng := RandomNumberGenerator.new()
var built := ""

func _initialize():
	run.call_deferred()

func jobs() -> Array:
	var out := []
	var views := {"wide":[Vector3(-20,9,38),Vector3(14,5,-14),60.0],"high":[Vector3(-54,24,36),Vector3(20,-6,-16),62.0],"end":[Vector3(-66,11,-6),Vector3(20,1,2),64.0]}
	for row in [["Compact",SUN,"high"],["Terrace",CLOUD,"wide"],["Pavilion",DUSK,"high"],["Local",CLOUD,"wide"],["Grand",SUN,"wide"],["Halo",DUSK,"end"],["Wall",NIGHT,"wide"],["Kop",NIGHT,"high"],["Gallery",NIGHT,"high"],["Towers",DUSK,"wide"]]:
		var v: Array = views[row[2]]
		out.append(["ground_"+row[0].to_lower(),row[0],row[1],{"from":v[0],"at":v[1],"fov":v[2],"focus":50.0,"room":600.0,"grain":.0},"",0])
	# Places where people are put in later. The camera is the one of the photo desk.
	for row in [["day","Grand",SUN,Vector3(18,0,4),0.0],["night","Compact",NIGHT,Vector3(-14,0,2),0.0],["dusk","Pavilion",DUSK,Vector3(12,0,0),0.0],["rain","Compact",RAIN,Vector3(10,0,4),0.0],["goal","Compact",SUN,Vector3(45.6,0,1.2),-PI*.5],["train","Training",SUN,Vector3(4,0,-14),0.0]]:
		for shot in ["full","half"]:
			if row[0] == "goal" and shot == "half": continue
			out.append(["%s_%s"%[shot,row[0]],row[1],row[2],_desk(shot,row[3],row[4]),"",0])
	out.append(["half_tunnel","Compact",NIGHT,_desk("half",Vector3(0,0,-39.6),PI),"tunnel",0])
	for name in ["wall","dressing","medical","office"]: out.append(["half_"+name,"Grand" if name == "office" else "",SUN,_desk("half",Vector3(0,14.0,34) if name == "office" else Vector3.ZERO,0.0).merged({"softness":1.7},true),name,0])
	# Details.
	out.append(["spot","Compact",SUN,{"from":Vector3(37.6,.34,1.7),"at":Vector3(41.6,.36,-.15),"fov":30.0,"focus":4.3,"room":.4},"ball",0])
	out.append(["corner","Pavilion",DUSK,{"from":Vector3(48.4,1.15,29.8),"at":Vector3(52.5,.98,34.0),"fov":25.0,"focus":5.6,"room":.6},"flag",0])
	out.append(["net","Compact",NIGHT,{"from":Vector3(57.2,.62,4.4),"at":Vector3(53.5,.74,1.3),"fov":34.0,"focus":4.6,"room":.7},"goal",0])
	out.append(["boots","Training",SUN,{"from":Vector3(4.9,.30,-11.9),"at":Vector3(4,.13,-14),"fov":20.0,"focus":2.3,"room":.35},"boots",0])
	out.append(["wet","Compact",RAIN,{"from":Vector3(-49,.6,29),"at":Vector3(10,5.5,-8),"fov":54.0,"focus":60.0,"room":600.0},"",0])
	# Supporters.
	var front := {"from":Vector3(-22,2.4,-33.6),"at":Vector3(-22,2.62,-41.6),"fov":17.0,"focus":7.6,"room":1.3}
	out.append(["fans_joy","Compact",SUN,front,"joy",11])
	out.append(["fans_scarves","Compact",NIGHT,front,"scarves",12])
	out.append(["fans_sing","Grand",SUN,front.merged({"from":Vector3(-20.6,2.5,-35.4),"at":Vector3(-22,2.62,-41.6),"fov":14.0,"focus":6.4,"room":.9},true),"sing",13])
	out.append(["fans_worry","Compact",CLOUD,front.merged({"from":Vector3(-23.2,2.5,-35.4),"at":Vector3(-22,2.60,-41.6),"fov":14.5,"focus":6.3,"room":.9},true),"worry",14])
	out.append(["fans_sad","Compact",RAIN,front.merged({"from":Vector3(-21,2.4,-35.6),"at":Vector3(-22,2.55,-41.6),"fov":15.5,"focus":6.1,"room":.8},true),"sad",15])
	out.append(["fans_flags","Pavilion",DUSK,front.merged({"fov":25.0,"at":Vector3(-22,3.3,-41.6)},true),"flags",16])
	out.append(["fans_back","Compact",NIGHT,{"from":Vector3(-20,5.7,-47.6),"at":Vector3(-16,2.0,-30),"fov":44.0,"focus":4.6,"room":1.4,"reach":11.0},"back",17])
	out.append(["fans_smoke","Wall",NIGHT,front.merged({"fov":24.0,"at":Vector3(-22,3.3,-41.6)},true),"smoke",18])
	out.append(["fans_seat","Grand",SUN,{"from":Vector3(24,6.1,-47.4),"at":Vector3(-2,-1.0,-4),"fov":56.0,"focus":40.0,"room":600.0},"seat",19])
	return out

func _desk(shot: String, at: Vector3, yaw: float) -> Dictionary:
	var view: Array = Desk.VIEWS[shot]
	var turn := Basis(Vector3.UP,yaw)
	return {"from":at+turn*view[0],"at":at+turn*view[1],"fov":view[2],"focus":view[0].distance_to(view[1]),"room":.9 if shot == "full" else .4,"reach":17.0 if shot == "full" else 22.0,"edge":.18,"grain":.0,"contrast":1.05}

func run():
	var out := OS.get_environment("FE_OUT")
	var part := int(OS.get_environment("FE_PART"))
	var parts := maxi(1,int(OS.get_environment("FE_PARTS")))
	var only := OS.get_environment("FE_ONLY")
	lens = Lens.new(Vector2i(1440,810))
	lens.bath.set_shader_parameter("taps",200)
	root.add_child(lens)
	lens.taken.connect(func(tag,picture): picture.save_png("%s/%s.png"%[out,tag]))
	var list := jobs()
	# Pictures of one ground belong to one process, so it is built once.
	list.sort_custom(func(a,b): return [a[1],a[2]] < [b[1],b[2]])
	for i in list.size():
		var job: Array = list[i]
		if only != "" and not Array(only.split(",")).any(func(k): return k in job[0]): continue
		if only == "" and i*parts/list.size() != part: continue
		rng.seed = 100+job[5]
		_build(job[1],job[2])
		if job[4] != "": call("_"+job[4],job)
		for k in 3: await process_frame
		var shot: Dictionary = job[3].duplicate()
		shot.reach = shot.get("reach",15.0)*1.5
		shot.contrast = shot.get("contrast",1.04)
		shot.colour = .97
		lens.shoot(job[0],root.world_3d,shot)
		while not lens.busy.is_empty(): await process_frame
		print("OUT ",job[0])
	quit()

## The same ground is used again, unless something was built into it.
func _build(kind: String, weather: int) -> void:
	if world:
		root.remove_child(world)
		world.free()
	world = Node3D.new()
	root.add_child(world)
	ground = null
	if kind == "":
		var env := Environment.new()
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color("10141c")
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color("dfe6f2")
		env.ambient_light_energy = .55
		env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		var node := WorldEnvironment.new()
		node.environment = env
		world.add_child(node)
		return
	ground = Stadium.new()
	ground.venue = 6 if kind == "Training" else 4
	ground.weather = weather
	if kind != "Training": ground.profile = {"name":FAMOUS.get(kind,"Empire Park"),"style":TYPES.get(kind,0),"roof":2 if kind == "Terrace" else 0,"rows":0,"stripe":0}
	if kind == "Terrace": ground.profile.style = 1
	ground.colours = [ONE,TWO]
	world.add_child(ground)
	ground.apply_visuals(2,2,2,2,2,weather)
	if kind != "Training":
		# Both ends belong to the home side here.
		ground.crowd.away.set_shader_parameter("excitement",0.0)

func _put(node: Node3D, at: Vector3, turn := Vector3.ZERO) -> Node3D:
	world.add_child(node)
	node.position = at
	node.rotation = turn
	return node

func _lamp(at: Vector3, power: float, reach: float, tone := Color.WHITE) -> void:
	var lamp := OmniLight3D.new()
	lamp.light_energy = power
	lamp.omni_range = reach
	lamp.light_color = tone
	_put(lamp,at)

# ---- rooms ----

func _wall(_job) -> void:
	# A sponsor wall. The badges are added for each club.
	_put(Props.box(Vector3(9,4,.1),ONE.darkened(.34),.8),Vector3(0,1.6,-1.25))
	for x in range(-6,7):
		for y in 7:
			if (x+y)%2: _put(Props.box(Vector3(.62,.36,.01),ONE.darkened(.27),.8),Vector3(x*.70,.1+y*.44,-1.195))
	_put(Props.box(Vector3(9,.05,.02),TWO,.5,.4),Vector3(0,2.42,-1.18))
	_lamp(Vector3(-1.6,3.2,1.6),1.5,8)
	_lamp(Vector3(2.2,2.8,1.2),.8,8,Color("dbe7ff"))

func _dressing(_job) -> void:
	_put(Props.box(Vector3(14,5,.2),Color("8d949e"),.9),Vector3(0,2,-4.2))
	_put(Props.box(Vector3(14,.1,9),Color("4a4f59"),.4),Vector3(0,-.05,0))
	_put(Props.box(Vector3(14,.5,.24),ONE,.7),Vector3(0,2.75,-4.1))
	_put(Props.box(Vector3(14,.10,.70),Color("b98d5c"),.5),Vector3(0,.48,-3.7))
	_put(Props.box(Vector3(14,.42,.10),Color("2a2f3a"),.7),Vector3(0,.22,-3.45))
	for i in 11:
		var x := -5.0+i
		_put(Props.box(Vector3(.05,2.1,.55),Color("b98d5c"),.6),Vector3(x-.5,1.45,-3.85))
		_shirt(Vector3(x,1.55,-3.72))
		_put(Props.box(Vector3(.34,.12,.26),Color("f4f5f7"),.9),Vector3(x,.60,-3.65))
	for x in [-3.0,0.0,3.0]:
		_put(Props.box(Vector3(1.8,.05,.3),Color.WHITE,.5,2.2),Vector3(x,3.15,-2.6))
		_lamp(Vector3(x,2.9,-2.3),.75,6,Color("fff4e2"))

func _shirt(at: Vector3) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outline := PackedVector2Array([Vector2(-.09,.33),Vector2(.09,.33),Vector2(.24,.27),Vector2(.37,.05),Vector2(.27,-.01),Vector2(.21,.10),Vector2(.22,-.38),Vector2(-.22,-.38),Vector2(-.21,.10),Vector2(-.27,-.01),Vector2(-.37,.05),Vector2(-.24,.27)])
	for n in Geometry2D.triangulate_polygon(outline):
		var p := outline[n]
		tool.set_color(ONE)
		tool.set_normal(Vector3(sin(p.x*26)*.35,0,1).normalized())
		tool.add_vertex(Vector3(p.x,p.y,.03*sin(p.x*20)))
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = Props.cloth()
	_put(node,at)
	_put(Props.box(Vector3(.17,.035,.02),TWO,.9),at+Vector3(0,.325,.02))
	for side in [-1,1]: _put(Props.box(Vector3(.125,.03,.02),TWO,.9),at+Vector3(side*.315,.03,.03),Vector3(0,0,side*.55))

func _medical(_job) -> void:
	_put(Props.box(Vector3(12,5,.2),Color("a9b9c1"),.9),Vector3(0,2,-3.4))
	_put(Props.box(Vector3(12,1.1,.05),Color("7fb7bd"),.8),Vector3(0,.55,-3.27))
	_put(Props.box(Vector3(12,.06,.06),ONE,.8),Vector3(0,1.14,-3.24))
	_put(Props.box(Vector3(2.3,.16,.85),Color("33465c"),.5),Vector3(1.1,.92,-2.2))
	for x in [-.9,.9]: _put(Props.box(Vector3(.07,.72,.7),Color("c9d0d6"),.3),Vector3(1.1+x,.48,-2.2))
	_put(Props.box(Vector3(1.3,1.1,.4),Color("f6f8fa"),.6),Vector3(-1.9,1.75,-3.1))
	for i in 3: _put(Props.box(Vector3(.38,.30,.02),Color("b7d9e6"),.2),Vector3(-2.32+i*.42,1.9,-2.88))
	for i in 5: _put(Props.box(Vector3(.10,.22,.10),[Color("ffffff"),TWO,Color("f08c4a"),Color("ffffff"),ONE][i],.5),Vector3(-2.3+i*.2,2.42,-3.0))
	_lamp(Vector3(0,3.2,.6),1.1,9,Color("f2f8ff"))
	_lamp(Vector3(2.4,2.6,-1.4),1.0,5)

func _office(_job) -> void:
	# A box in the main stand with a window over the pitch.
	var at := Vector3(0,14.0,34)
	# The window shows the pitch from above, so the ground is lowered and tipped.
	ground.position = Vector3(0,-9.0,0)
	ground.rotation.x = deg_to_rad(9.0)
	for side in [-1,1]: _put(Props.box(Vector3(3.2,5,.2),Color("e9e4da"),.9),at+Vector3(side*4.2,1.2,-2.6))
	_put(Props.box(Vector3(12,.9,.2),Color("e9e4da"),.9),at+Vector3(0,-.15,-2.6))
	_put(Props.box(Vector3(12,.9,.2),Color("e9e4da"),.9),at+Vector3(0,2.85,-2.6))
	for x in [-2.6,-.87,.87,2.6]: _put(Props.box(Vector3(.07,2.4,.12),Color("20262f"),.4),at+Vector3(x,1.35,-2.5))
	for y in [.32,2.38]: _put(Props.box(Vector3(5.3,.07,.12),Color("20262f"),.4),at+Vector3(0,y,-2.5))
	_put(Props.box(Vector3(.5,.7,.04),ONE,.5),at+Vector3(3.1,1.6,-2.45))
	_put(Props.box(Vector3(12,.1,7),Color("8c7a63"),.9),at+Vector3(0,-.05,0))
	_lamp(at+Vector3(0,2.6,1.0),1.2,7,Color("fff1da"))

func _tunnel(_job) -> void:
	for side in [-1,1]:
		for i in 6: _put(Props.box(Vector3(.05,.5,.9),TWO if i%2 else ONE,.6,.35),Vector3(side*2.36,1.7,-38.4-i*1.15))
	_lamp(Vector3(0,2.7,-42.6),1.6,6)

# ---- details ----

func _football(at: Vector3) -> void:
	_put(preload("res://world/ball.gd").new(),at,Vector3(.5,.7,.2))

func _ball(_job) -> void: _football(Vector3(41.5,.11,0))
func _goal(_job) -> void: _football(Vector3(53.7,.75,1.35))
func _flag(_job) -> void: _football(Vector3(52.2,.11,33.75))

func _boots(_job) -> void:
	_football(Vector3(3.62,.11,-14.3))
	# The boots of somebody who stands there.
	var p = Athlete.new()
	world.add_child(p)
	p.cinematic = true
	p.setup(0,8,1,1,3,{"id":77,"kit":{"shirt":ONE,"trim":TWO,"shorts":ONE,"socks":ONE,"pattern":"plain","plain":true},"boot_tone":4,"boot_accent":1},false)
	p.position = Vector3(4.05,0,-14.05)
	p.rotation.y = PI+.45
	p.animate(0,.1,false)

# ---- supporters ----

## Clears the painted crowd where people of flesh and bone are put.
func _clear(middle: Vector3, wide: float, deep := 3.4, high := 4.2) -> void:
	for batch: MultiMesh in ground.crowd.batches:
		var data := batch.buffer
		for i in batch.instance_count:
			var o := i*20
			if absf(data[o+3]-middle.x) < wide and absf(data[o+11]-middle.z) < deep and data[o+7] < high:
				data[o] = 0.0
				data[o+5] = 0.0
		batch.buffer = data

func _fan(at: Vector3, how: String, n: int, turn := 0.0) -> Node3D:
	var p = Athlete.new()
	world.add_child(p)
	p.cinematic = true
	var legs := Color(["151a26","2b3550","3a3a3e","22262e","4a4438","1b2338"][rng.randi()%6])
	var coat := Color(["1a1e27","2c313b","51565f","2a3d5c","5b4a3a","d6d9dd"][rng.randi()%6])
	var colours := rng.randf() < .74
	var kit := {"shirt":ONE if colours else coat,"trim":TWO if colours else coat.lightened(.12),"shorts":legs,"socks":legs,"pattern":"plain","plain":true}
	p.setup(0,2+n,[0,0,1,2,3,1,0][rng.randi()%7],rng.randi()%8,n%2,{"id":900+n*37+rng.randi()%900,"kit":kit,"accessory":0 if colours and rng.randf()<.5 else 2,"age":rng.randi_range(19,58),"height_cm":rng.randi_range(166,190),"weight_kg":rng.randi_range(64,98),"face":[0,4,3,0,5,2,6,0][rng.randi()%8],"spectator":true},false)
	p.position = at
	p.rotation.y = PI+turn
	for i in 12: p.animate(0,.05,false)
	var lift: float = rng.randf_range(-.06,.06)
	p.head.rotation += Vector3(lift,rng.randf_range(-.25,.25),rng.randf_range(-.06,.06))
	p.torso.rotation += Vector3(rng.randf_range(-.04,.08),rng.randf_range(-.18,.18),rng.randf_range(-.05,.05))
	var grin := 0.0
	var open := 0.0
	match how:
		"up":
			grin = .95
			open = rng.randf_range(.22,.50)
			var kind := n%4
			for i in 2:
				var side := i*2-1
				if kind == 0 or kind == 3 and i == 1: p._aim(i,Vector3(.15+rng.randf()*.09,.235,-.06),Vector3(rng.randf_range(-.07,.07),.265,-.03),1.0)
				elif kind == 1: p._aim(i,Vector3(.23,.13,-.05),Vector3(.09,.255,-.03),1.0)
				elif kind == 2: p._aim(i,Vector3(.13,.12,-.20),Vector3(-.13,.20,-.08),1.0)
				else: p._aim(i,Vector3(.10,-.22,-.12),Vector3(-.10,.06,-.24),1.0)
			p.fist = .9 if kind != 1 else 0.0
			p.position.y += rng.randf()*.12
		"scarf":
			grin = .55
			open = rng.randf_range(.15,.42)
			for i in 2: p._aim(i,Vector3(.19,.20,-.10),Vector3(.10,.25,-.02),1.0)
			p.fist = .9
		"sing":
			grin = .30
			open = rng.randf_range(.30,.55)
			for i in 2: p._aim(i,Vector3(.10,-.05,-.24),Vector3(-.125,.14,-.17),1.0)
			p.fist = 0.0
		"film":
			grin = .7
			open = .06
			for i in 2: p._aim(i,Vector3(.05,.06,-.25),Vector3(-.17,.17,-.12),1.0)
			p.fist = .5
		"head":
			grin = -.7
			open = rng.randf_range(.02,.14)
			for i in 2: p._aim(i,Vector3(.20,.15,-.07),Vector3(-.24,.13,.05),1.0)
			p.fist = 0.0
		"mouth":
			grin = -.6
			for i in 2: p._aim(i,Vector3(.02,-.17,-.19),Vector3(-.13,.225,-.05),1.0)
			p.fist = .2
		"fold":
			grin = -.6
			for i in 2: p._aim(i,Vector3(.04,-.235,-.10),Vector3(-.235,.03+.05*i,-.09),1.0)
		"low":
			grin = -.8
			p.head.rotation.x -= .30
			for i in 2: p._aim(i,Vector3(.05,-.255,-.05),Vector3(-.04,-.25,-.05),1.0)
	p._finish(0.0)
	p.face.set_blend_shape_value(1,maxf(0,grin))
	p.face.set_blend_shape_value(2,maxf(0,-grin))
	p.face.set_blend_shape_value(3,open)
	if p.beard:
		for shape in 3: p.beard.set_blend_shape_value(shape+1,p.face.get_blend_shape_value(shape+1))
	if how == "scarf":
		var hand := func(i: int) -> Vector3: return p.elbows[i].global_transform*Vector3(0,-.33,-.02)
		world.add_child(Props.held_scarf(hand.call(0),hand.call(1),[ONE,TWO]))
	elif how == "film":
		var phone := Props.phone()
		world.add_child(phone)
		phone.global_position = p.hands()+Vector3.UP*.05
		phone.rotation = Vector3(0,PI+turn,PI*.5)
	elif rng.randf() < .42: p.torso.add_child(Props.neck_scarf([ONE,TWO],rng))
	return p

## Rows of supporters at the front of the far stand.
func _crowd(hows: Array, rows := 3, wide := 3.0, gap := .60) -> void:
	var rise := .46
	_clear(Vector3(-22,0,-42),wide+1.4)
	var n := 0
	for r in rows:
		var count := int(wide*2/gap)+1
		for i in count:
			var x := -22-wide+i*gap+(gap*.5 if r%2 else 0.0)+rng.randf_range(-.06,.06)
			_fan(Vector3(x,1.02+r*rise,-41.3-r*.84),hows[rng.randi()%hows.size()],n)
			n += 1

func _joy(_job) -> void: _crowd(["up","up","up","film","up"],3,2.9)
func _scarves(_job) -> void: _crowd(["scarf","scarf","scarf","sing"],3,2.9,.72)
func _sing(_job) -> void: _crowd(["sing","sing","up"],3,1.9)
func _worry(_job) -> void: _crowd(["head","mouth","low","head"],3,2.0)
func _sad(_job) -> void: _crowd(["low","mouth","head","low"],3,2.0)
func _flags(_job) -> void:
	_crowd(["up","sing","up"],3,3.6)
	for i in 5: _put(Props.flag([ONE,TWO] if i%2 else [ONE,ONE,TWO],1.5,.95,i*1.7),Vector3(-25.2+i*1.55,2.15+.25*(i%2),-41.9-.4*(i%2)),Vector3(0,.2,-.18+.09*(i%4)))

func _back(_job) -> void:
	_clear(Vector3(-18.5,0,-46),8,8.0,9.0)
	for r in 3:
		for i in 9: _fan(Vector3(-22.4+i*.72+.3*(r%2),1.02+r*.46,-41.3-r*.84),["up","up","scarf"][rng.randi()%3],i+r*9)

func _seat(_job) -> void: _clear(Vector3(24,0,-46.4),3.0,1.3,9.0)

func _smoke(_job) -> void:
	_crowd(["up","sing","up","scarf"],3,3.4)
	var puff := GradientTexture2D.new()
	puff.fill = GradientTexture2D.FILL_RADIAL
	puff.fill_from = Vector2(.5,.5)
	puff.fill_to = Vector2(1,.5)
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(1,1,1,.34),Color(1,1,1,.16),Color(1,1,1,0)])
	ramp.offsets = PackedFloat32Array([0,.5,1])
	puff.gradient = ramp
	for k in 3:
		var foot := Vector3(-24.6+k*2.5,2.6,-42.6)
		_lamp(foot+Vector3(0,.4,.6),2.6,4.5,ONE)
		for i in 46:
			var t := i/46.0
			var node := MeshInstance3D.new()
			var quad := QuadMesh.new()
			quad.size = Vector2.ONE*lerpf(.35,2.6,t)
			node.mesh = quad
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_texture = puff
			m.albedo_color = Color(ONE.lerp(Color.WHITE,.22*rng.randf()).darkened(rng.randf()*.3),lerpf(.85,.30,t))
			node.material_override = m
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_put(node,foot+Vector3(rng.randf_range(-.5,.5)*t*2.6+t*1.1,t*4.2+rng.randf()*.2,-.3-t*.9+rng.randf()*.4),Vector3(0,0,rng.randf()*6))
