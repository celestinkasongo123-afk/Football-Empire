extends RefCounted
## The trophy is handed over on the pitch after a final has been won or a league
## has been decided. Four shots: the trophy, the wait, the lift and the crane.
## Any button moves on to the result.

const Style = preload("res://ui/style.gd")
const Trophy = preload("res://world/trophy.gd")
const Walkout = preload("res://ui/walkout.gd")
const CUTS := [0.0,4.6,9.0,14.4,21.0]
const LIFT := 7.9	# when it goes up
const STEP := .22	# height of the stage
const MIDDLE := Vector3(0,STEP,-4.0)
var clock := 0.0
var shot := -1
var prize := {}
var stage: Node3D
var cup: Node3D
var plinth: Node3D
var bursts := []
var hero := 9
var crew := []	# player and place of everybody else
var strap: Control
var lifted := false
var pictured := false

## What was won with this match, or {}. `season` is the one before the result was booked.
func earned(a, season: int) -> Dictionary:
	var g = a.game
	var c = a.career
	var f: Dictionary = a.cup_fixture
	if f.has("open"): return f.get("prize",{})
	if g.mode=="quick" or a.drill: return {}
	if f.is_empty():
		if c.season==season or c.season_log.is_empty() or c.season_log.back().rank!=1: return {}
		var name: String = a.global_ui.short_title(c.league_id)
		return {"kind":"league","name":name,"title":name.to_upper()+" CHAMPIONS","season":season}
	if f.get("winner","")!=a.home_name or f.get("academy",false): return {}
	if f.has("young"):
		return {"kind":"World Cup" if "World Cup" in f.key else "nations" if f.has("country") else "youth","name":f.key,"title":f.key.to_upper()+" WINNERS","season":season} if f.final else {}
	if f.get("final",false):
		return {"kind":f.tour if a.cups_ui.Tour.PLANS.has(f.tour) else "cup","name":f.key,"title":f.key.to_upper()+" WINNERS","season":season}
	if a.matchday.round_label(a)=="FINAL":
		return {"kind":"World Cup" if f.key=="World Cup" else "nations" if f.has("country") else f.key if f.key=="Champions League" else "cup",
			"name":f.key,"title":("NATIONAL CUP" if f.key==c.competition_key else f.key.to_upper())+" WINNERS","season":season}
	return {}

func open(a, won: Dictionary) -> void:
	var g = a.game
	prize = won
	g.turn_ends(false)
	a.clear("ceremony")
	g.process_mode = Node.PROCESS_MODE_DISABLED
	g.sets.clear()
	g.sets.view = {}
	g.cursor.visible = false
	g.spot_ring.visible = false
	g.ball.visible = false
	g.officials.seen(false)
	clock = 0.0
	shot = -1
	lifted = false
	pictured = false
	crew = []
	hero = g.STAR if g.mode=="player" and not g.stats[g.STAR].reds else Walkout._best(g,0)
	for i in 22: g.players[i].visible = i<11 and not g.stats[i].reds
	var n := 0
	for i in 11:
		if i==hero or g.stats[i].reds: continue
		var row := 0 if n<4 else 1
		var x: float = [-2.25,-1.18,1.18,2.25][n] if row==0 else (n-6.5)*.92
		crew.append([i,MIDDLE+Vector3(x,0,.25-row*.95-.10*absf(x))])
		n += 1
	_build(a)
	strap = a.paint(0,0,1920,1080,_titles.bind(a))
	a.home.footer(a,"",false,[["A","Skip"]],1006)
	g.box.flush()
	g.box.speak("trophy.wait",{"side":0},5,.6,4)
	g.audio.react("clap",2.0)
	tick(a,0.0)

func _build(a) -> void:
	var g = a.game
	var accent: Color = a.brand.get("accent",Style.LIME)
	var deep: Color = a.brand.get("base",Color("0a1430"))
	var kit: Dictionary = g.kits[0]
	stage = Node3D.new()
	stage.process_mode = Node.PROCESS_MODE_ALWAYS
	g.add_child(stage)
	var plain := func(tint: Color, glow := 0.0) -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = tint
		m.roughness = .55
		if glow>0:
			m.emission_enabled = true
			m.emission = tint
			m.emission_energy_multiplier = glow
		return m
	var add := func(mesh: Mesh, m: Material, at: Vector3) -> MeshInstance3D:
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = m
		node.position = at
		stage.add_child(node)
		return node
	add.call(Trophy.lathe([Vector2(0,0),Vector2(4.5,0),Vector2(4.5,0),Vector2(4.5,STEP),Vector2(4.5,STEP),Vector2(0,STEP)],72),plain.call(deep.lightened(.06)),MIDDLE-Vector3.UP*STEP)
	add.call(Trophy.lathe([Vector2(4.505,.06),Vector2(4.53,.07),Vector2(4.53,.15),Vector2(4.505,.16)],72),plain.call(accent,1.5),MIDDLE-Vector3.UP*STEP)
	add.call(Trophy.lathe([Vector2(3.9,STEP+.002),Vector2(3.9,STEP+.004),Vector2(3.96,STEP+.004),Vector2(3.96,STEP+.002)],72),plain.call(accent,.9),MIDDLE-Vector3.UP*STEP)
	# The wall behind the team with the name of the competition.
	var wall := BoxMesh.new()
	wall.size = Vector3(9.4,2.6,.16)
	add.call(wall,plain.call(deep.lightened(.03)),MIDDLE+Vector3(0,3.50,-3.1))
	for y in [2.24,4.76]:
		var bar := BoxMesh.new()
		bar.size = Vector3(9.4,.09,.2)
		add.call(bar,plain.call(accent,1.4),MIDDLE+Vector3(0,y,-3.08))
	for x in [-4.5,4.5]:
		var post := BoxMesh.new()
		post.size = Vector3(.2,4.8,.2)
		add.call(post,plain.call(deep.lightened(.10)),MIDDLE+Vector3(x,2.38,-3.14))
	for line in [["CHAMPIONS" if prize.kind=="league" else "WINNERS",150,3.90,Color.WHITE],[prize.name.to_upper(),64,2.86,accent]]:
		var label := Label3D.new()
		label.text = line[0]
		label.font = Style.DISPLAY
		label.font_size = line[1]
		label.pixel_size = .0078
		label.outline_size = 0
		label.modulate = line[3]
		label.position = MIDDLE+Vector3(0,line[2],-3.0)
		label.shaded = false
		label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		stage.add_child(label)
	plinth = add.call(Trophy.lathe([Vector2(0,0),Vector2(.30,0),Vector2(.30,.04),Vector2(.17,.08),Vector2(.15,.80),Vector2(.24,.86),Vector2(.24,.90),Vector2(0,.90)],40),plain.call(deep.lightened(.14)),MIDDLE+Vector3(0,0,2.1))
	cup = Trophy.make(prize.kind,[kit.shirt,kit.trim])
	stage.add_child(cup)
	cup.position = plinth.position+Vector3.UP*.90
	# Paper in the club colours: two cannons and what comes down from the roof.
	bursts = []
	for side in [-1.0,1.0]:
		var cannon := _paper(kit,260,5.5)
		cannon.position = MIDDLE+Vector3(side*4.9,.3,-1.4)
		cannon.direction = Vector3(-side*.42,1,.16)
		cannon.spread = 17
		cannon.initial_velocity_min = 8.5
		cannon.initial_velocity_max = 14.5
		cannon.explosiveness = .86
		cannon.damping_min = 2.0
		cannon.damping_max = 3.6
		bursts.append(cannon)
	var shower := _paper(kit,900,8.0)
	shower.position = MIDDLE+Vector3(0,9.5,1.5)
	shower.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	shower.emission_box_extents = Vector3(11,1.2,8)
	shower.spread = 180
	shower.initial_velocity_max = .7
	bursts.append(shower)
	for side in [-1.0,1.0]:
		for z in [1.9,-2.3]:
			var jet := CPUParticles3D.new()
			jet.amount = 130
			jet.lifetime = .8
			jet.emitting = false
			var dot := QuadMesh.new()
			dot.size = Vector2(.016,.085)
			var glow := StandardMaterial3D.new()
			glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			glow.albedo_color = Color("ffd98a")
			glow.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
			glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			glow.vertex_color_use_as_albedo = true
			dot.material = glow
			jet.mesh = dot
			jet.direction = Vector3.UP
			jet.spread = 9
			jet.initial_velocity_min = 5.0
			jet.initial_velocity_max = 7.6
			jet.gravity = Vector3(0,-9,0)
			var fade := Gradient.new()
			fade.set_color(0,Color(1,.95,.8,1))
			fade.set_color(1,Color(1,.6,.2,0))
			jet.color_ramp = fade
			jet.position = MIDDLE+Vector3(side*4.1,.02,z)
			stage.add_child(jet)
			bursts.append(jet)

func _paper(kit: Dictionary, amount: int, life: float, host: Node3D = stage) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.emitting = false
	var sheet := QuadMesh.new()
	sheet.size = Vector2(.095,.062)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = .4
	m.emission_enabled = true
	m.emission = Color(.16,.16,.16)
	sheet.material = m
	p.mesh = sheet
	p.gravity = Vector3(.15,-1.35,0)
	p.particle_flag_rotate_y = true
	p.angle_min = -180
	p.angle_max = 180
	p.angular_velocity_min = -420
	p.angular_velocity_max = 420
	var tones := Gradient.new()
	var list := [kit.shirt,kit.trim,Color("ffd35c"),kit.shirt,Color.WHITE]
	tones.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	tones.offsets = PackedFloat32Array([0,.28,.5,.68,.88])
	tones.colors = PackedColorArray(list)
	p.color_initial_ramp = tones
	host.add_child(p)
	return p

func tick(a, dt: float) -> void:
	clock += dt
	var g = a.game
	if clock>=CUTS[4]:
		finish(a)
		return
	var now := 0
	for i in 4: if clock>=CUTS[i]: now = i
	var fresh := now!=shot
	if fresh:
		shot = now
		strap.queue_redraw()
	var t: float = clock-CUTS[shot]
	var share: float = t/(CUTS[shot+1]-CUTS[shot])
	var ease := smoothstep(0.0,1.0,share)
	var step := .016 if fresh else dt
	if clock>=LIFT and not lifted:
		lifted = true
		for p in bursts: p.emitting = true
		g.audio.cheer(true)
		g.audio.singing = 25.0
		g.box.flush()
		g.box.speak("trophy.lift",{"side":0,"i":hero},6,.15,2)
		g.box.chip_in("yell.goal",.9)
		g.box.speak("chat:trophy",{"side":0,"i":hero},3,2.2,9)
	if clock>LIFT+1.1 and not pictured:
		pictured = true
		var man_at_work = g.get_node_or_null("Photographer")
		if man_at_work: man_at_work.take("trophy",hero,130)
	if lifted: for p in bursts.slice(0,2): if clock>LIFT+2.2: p.emitting = false
	# Cannons fire once, the rest keeps going.
	var stadium = g.get_child(0)
	stadium.cheers = Vector2(1,0) if stadium.host_side==0 else Vector2(0,1)
	stadium.set_atmosphere(1.0 if lifted else .62)
	var held := clock>=CUTS[1]
	var up := smoothstep(LIFT-.35,LIFT+.42,clock)
	plinth.visible = not held
	_stand(g.players[hero],MIDDLE+Vector3(0,0,1.15) if held else MIDDLE+Vector3(.0,0,.55),0.0,step,fresh)
	var man = g.players[hero]
	man.hoist = up if held else -1.0
	man.joy = 0.0
	man.mirth = .6+.4*up
	if lifted: man.position.y += absf(sin((clock-LIFT)*5.0))*.13*smoothstep(0,.3,clock-LIFT)
	man.animate(0.0,step,false)
	for n in crew.size():
		var p = g.players[crew[n][0]]
		var spot: Vector3 = crew[n][1]
		_stand(p,spot,-spot.x*.10,step,fresh)
		# They hold back until it goes up, each a moment after the other.
		var late := LIFT+.05+.07*((n*5)%7)
		p.joy = maxf(.0,smoothstep(late,late+.35,clock))
		p.mirth = .45+.55*p.joy
		if p.joy>0: p.position.y += absf(sin((clock-late)*(5.2+.5*(n%3))+n))*(.16+.05*(n%4))*p.joy
		p.animate(0.0,step,false)
	if held:
		# Both hands at the waist of the cup.
		cup.position = man.hands()-Vector3.UP*lerpf(cup.grip,cup.height*.20,up)+Vector3(0,0,.03*(1-up))
		cup.rotation = Vector3(0,sin(clock*2.2)*.12*up,sin(clock*3.1)*.05*up)
	else: cup.rotation.y = -.75+clock*.30
	_look(g.view,ease,share)
	if shot in [1,2]: strap.queue_redraw()

func _stand(p, at: Vector3, yaw: float, step: float, fresh: bool) -> void:
	if fresh:
		p.event = ""
		p.position = at
		p.basis = Basis.looking_at(Vector3.BACK).rotated(Vector3.UP,yaw)
		p.last_position = p.position
		p.last_yaw = p.rotation.y
		p.gait_speed = 0.0
		p.locomotion(false,false)
		p.watch = 0.0
		p.cradle = false
		p.shielding = false
	p.position = at
	p.gaze = Vector3.INF

func _look(view: Camera3D, ease: float, share: float) -> void:
	match shot:
		0:
			# Round the trophy, close and low.
			var angle := lerpf(-.62,.34,ease)
			var target: Vector3 = cup.position+Vector3.UP*cup.height*.52
			view.position = target+Vector3(sin(angle)*2.15,lerpf(-.10,.16,ease),cos(angle)*2.15)
			view.fov = 32
			view.look_at(target)
		1:
			var target := MIDDLE+Vector3(0,1.42,1.15)
			view.position = target+Vector3(lerpf(.85,.35,ease),lerpf(-.12,-.30,ease),lerpf(3.3,3.75,ease))
			view.fov = lerpf(34,38,ease)
			view.look_at(target+Vector3.UP*.46*smoothstep(.55,.95,share))
		2:
			view.position = MIDDLE+Vector3(lerpf(-.6,.8,ease),lerpf(.55,1.25,ease),lerpf(5.4,9.4,ease))
			view.fov = 44
			view.look_at(MIDDLE+Vector3(0,lerpf(1.75,2.05,ease),0))
		3:
			var angle := lerpf(.95,-.70,ease)
			view.position = MIDDLE+Vector3(sin(angle)*13.5,lerpf(2.4,6.6,ease),cos(angle)*13.5)
			view.fov = 40
			view.look_at(MIDDLE+Vector3(0,2.0,-.6))

func finish(a) -> void:
	var g = a.game
	for i in 22:
		var p = g.players[i]
		p.hoist = -1.0
		p.joy = 0.0
		p.mirth = 0.0
		p.visible = not g.stats[i].reds
	if is_instance_valid(stage): stage.queue_free()
	bursts = []
	a._trophy_picture()
	a.result_screen()

func _titles(s, a) -> void:
	var g = a.game
	if not is_instance_valid(g): return
	Style.fade(s,Rect2(0,780,1920,300),Style.blue("030c2200"),Style.blue("030c22d0"),true)
	var years := "%d–%02d"%[2025+prize.season,(2026+prize.season)%100]
	match shot:
		0: _band(s,a,prize.title,"%s   •   %s"%[a.home_name,years])
		1:
			var t: float = clock-CUTS[1]
			if t<.3 or clock>LIFT-.2 or g.lineup.size()!=22: return
			_band(s,a,g.lineup[hero].name.to_upper(),"Waiting for this moment" if g.mode=="player" else "First to lift it")
		3: _band(s,a,a.home_name.to_upper(),"%s %s   •   %s"%[prize.name,"champions" if prize.kind=="league" else "winners",years],true)

func _band(s, a, title: String, note: String, badge := false) -> void:
	var tone: Color = a.game.kits[0].shirt
	var room := 150 if badge else 0
	var wide := maxf(Style.measure(title,70,true),Style.measure(note,30))+170+room
	var lean := 138*Style.SLANT
	var x := (1920-wide)*.5
	Style.slab(s,Rect2(x,812,wide,138),Style.blue("0f2f63f4"),Style.blue("07193af8"),0,lean)
	Style.slab(s,Rect2(x,812,26+lean,138),tone,tone.darkened(.2),0,lean)
	Style.slab(s,Rect2(x+wide-26-lean,812,26+lean,138),Style.GOLD,Style.GOLD.darkened(.2),0,lean)
	if badge: a.matchday.emblem(a,s,0,Rect2(x+88,824,108,114))
	Style.text(s,title,Rect2(x+80+room,820,wide-160-room,78),70,Style.WHITE,true,Style.CENTRE)
	Style.text(s,note,Rect2(x+80+room,894,wide-160-room,40),30,Style.SOFT,false,Style.CENTRE)
