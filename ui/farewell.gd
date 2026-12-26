extends RefCounted
## The farewell on the pitch and the page on which it is planned.
##
## Scenes run over the stopped match: a guard of honour before kick-off, and after 85
## minutes the board, the way out, the speech, a flight into the air, a lap along the
## stand and the lights that go out. Any button moves on, back leaves all of it.

const Style = preload("res://ui/style.gd")
const Farewell = preload("res://career/farewell.gd")
const Story = preload("res://career/story.gd")
const Gear = preload("res://world/drill_kit.gd")
const Look = preload("res://world/athlete_look.gd")
const WHITE = Style.WHITE
const SOFT = Style.SOFT
const GOLD = Style.GOLD
static var LIME: Color:
	get: return Style.LIME
var STAR := 9
const PACE := 1.45
const SCENES := {"entrance":[["gate",5.2],["face",5.4]],
	"goodbye":[["board",4.2],["lane",7.0],["rows",5.2],["speech",0.0],["toss",8.4],["lap",9.0],["stand",5.4],["last",13.0]],
	"home":[["lap",8.6],["circle",6.0]]}
var scene := ""
var list := []	# shots of this scene
var shot := -1
var t := 0.0	# seconds in this shot
var clock := 0.0
var card: Control
var stage: Node3D
var after: Callable
var crew := []	# everybody but the player
var props := {}
var asking := ""	# "thanks" or "last" while the speech waits for an answer
var said := "fans"
var ending := 0
var lines := []
var line := -1
var line_time := 0.0
var gift := 0
var pictured := false
var dark := 0

# ---- scenes ----

func play(a, which: String, done: Callable) -> void:
	var g = a.game
	STAR = g.STAR
	g.turn_ends(false)
	scene = which
	after = done
	list = SCENES[which].duplicate()
	gift = Farewell.gift(a.career)
	if which == "goodbye" and gift < 2: list = list.filter(func(s): return s[0] != "stand")
	a.clear("goodbye")
	g.process_mode = Node.PROCESS_MODE_DISABLED
	g.sets.clear()
	g.sets.view = {}
	g.cursor.visible = false
	g.spot_ring.visible = false
	g.ball.visible = false
	g.officials.seen(false)
	crew = range(22).filter(func(i): return i != STAR and not g.stats[i].reds)
	for i in 22:
		g.players[i].visible = not g.stats[i].reds or i == STAR
		_calm(g.players[i])
	stage = Node3D.new()
	stage.process_mode = Node.PROCESS_MODE_ALWAYS
	g.add_child(stage)
	props = {}
	asking = ""
	lines = []
	line = -1
	pictured = false
	dark = 0
	clock = 0.0
	shot = -1
	card = a.paint(0,0,1920,1080,_titles.bind(a))
	a.home.footer(a,"",false,[["A","Next"],["B","Skip all"]],1006)
	g.box.flush()
	g.audio.react("clap",1.0)
	g.audio.singing = 40.0
	_cut(a,0)
	tick(a,0.0)

static func _calm(p) -> void:
	p.event = ""
	p.hoist = -1.0
	for key in ["joy","applaud","greet","aloft","mirth","talking"]: p.set(key,0.0)

func _cut(a, n: int) -> void:
	if n >= list.size():
		finish(a)
		return
	shot = n
	t = 0.0
	for key in props: if is_instance_valid(props[key]): props[key].visible = false
	var g = a.game
	for i in 22: _calm(g.players[i])
	match list[n][0]:
		"board":
			_board(g)
			g.audio.cue("whistle")
		"speech":
			_microphone()
			asking = "thanks"
			_ask(a)
		"toss":
			g.audio.cheer(true)
			_paper(a)
		"lap": g.audio.react("clap",2.0)
		"stand": g.audio.cheer(true)
		"last": g.audio.singing = 30.0
	card.queue_redraw()

func next(a) -> void:
	if t < .35: return
	if list[shot][0] == "speech" and asking == "" and line < lines.size()-1:
		_say(a,line+1)
		return
	_cut(a,shot+1)

func skip(a) -> void: finish(a)

func finish(a) -> void:
	var g = a.game
	if scene == "": return
	scene = ""
	asking = ""
	for i in 22:
		_calm(g.players[i])
		g.players[i].visible = not g.stats[i].reds
		g.players[i].basis = Basis(Vector3.UP,g.players[i].rotation.y)
		g.players[i].position.y = 0
	g.officials.seen(true)
	if is_instance_valid(stage): stage.queue_free()
	# Sun and lamps as they were.
	a.options.apply(a)
	after.call()

# ---- equipment ----

func _board(g) -> void:
	var node := Node3D.new()
	stage.add_child(node)
	props.board = node
	var box := BoxMesh.new()
	box.size = Vector3(.78,.46,.05)
	_mesh(node,box,Vector3.ZERO,Gear.paint(Color("12161d")))
	var rim := BoxMesh.new()
	rim.size = Vector3(.82,.05,.06)
	for y in [-.24,.24]: _mesh(node,rim,Vector3(0,y,0),Gear.paint(Color("ffcf2e")))
	_mesh(node,Gear.tube(.018,.018,.7,8),Vector3(0,-.58,0),Gear.paint(Color("b8c0ca")))
	for side in 2:
		var digits := Label3D.new()
		digits.text = str(g.lineup[STAR].get("shirt",10)) if side == 0 else "– –"
		digits.font = Style.DISPLAY
		digits.font_size = 140
		digits.pixel_size = .0026
		digits.outline_size = 0
		digits.shaded = false
		digits.modulate = Color("ff4334") if side == 0 else Color("3bf07a")
		digits.position = Vector3(-.19+side*.38,0,.031)
		node.add_child(digits)

func _mesh(host: Node3D, mesh: Mesh, at: Vector3, look: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = look
	node.position = at
	host.add_child(node)
	return node

func _microphone() -> void:
	var node := Node3D.new()
	stage.add_child(node)
	props.mic = node
	var steel := Gear.paint(Color("1a1e26"))
	_mesh(node,Gear.tube(.17,.15,.03,24),Vector3(0,.015,0),steel)
	_mesh(node,Gear.tube(.012,.012,1.30,8),Vector3(0,.66,0),steel)
	var arm := _mesh(node,Gear.tube(.017,.028,.17,12),Vector3(0,1.34,-.045),steel)
	arm.rotation.x = -.9
	var head := SphereMesh.new()
	head.radius = .036
	head.height = .078
	_mesh(node,head,Vector3(0,1.395,-.115),Gear.paint(Color("70787f")))

func _paper(a) -> void:
	var kit: Dictionary = a.game.kits[0]
	for side in [-1.0,1.0]:
		var cannon: CPUParticles3D = a.ceremony._paper(kit,240,6.0,stage)
		cannon.position = Vector3(side*6.5,.2,-3)
		cannon.direction = Vector3(-side*.4,1,.1)
		cannon.spread = 18
		cannon.initial_velocity_min = 9
		cannon.initial_velocity_max = 15
		cannon.explosiveness = .8
		cannon.damping_min = 2.0
		cannon.damping_max = 3.6
		cannon.one_shot = true
		cannon.emitting = true
	var shower: CPUParticles3D = a.ceremony._paper(kit,700,8.0,stage)
	shower.position = Vector3(0,9.5,0)
	shower.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	shower.emission_box_extents = Vector3(12,1.2,9)
	shower.spread = 180
	shower.initial_velocity_max = .7
	shower.emitting = true

# ---- every frame ----

func tick(a, dt: float) -> void:
	if scene == "": return
	var g = a.game
	clock += dt
	t += dt
	var id: String = list[shot][0]
	var long: float = list[shot][1]
	if long > 0 and t >= long:
		_cut(a,shot+1)
		if scene == "": return
		id = list[shot][0]
		long = list[shot][1]
	if id == "speech" and asking == "":
		line_time += dt
		if line_time > _reading(line):
			if line+1 < lines.size(): _say(a,line+1)
			else:
				_cut(a,shot+1)
				id = list[shot][0]
				long = list[shot][1]
	var fresh := t == 0.0 or t <= dt
	var step := .016 if fresh else dt
	var share := clampf(t/long,0,1) if long > 0 else 0.0
	var ease := smoothstep(0.0,1.0,share)
	var stadium = g.get_child(0)
	stadium.cheers = Vector2(1,0) if stadium.host_side == 0 else Vector2(0,1)
	stadium.set_atmosphere({"toss":1.0,"stand":1.0,"speech":.35,"last":.25,"board":.5}.get(id,.75))
	call("_"+id+"_shot",a,g,step,fresh,ease,share)
	if id in ["speech","toss","last"] or t < 1.0: card.queue_redraw()

func _put(p, at: Vector3, yaw: float, pace: float, step: float, fresh: bool) -> void:
	if fresh:
		p.position = at-Basis(Vector3.UP,yaw)*Vector3.FORWARD*pace*step
		p.basis = Basis(Vector3.UP,yaw)
		p.last_position = p.position
		p.last_yaw = yaw
		p.gait_speed = pace
		p.locomotion(false,false)
		p.watch = 0.0
		p.cradle = false
		p.shielding = false
		p.gaze = Vector3.INF
	p.basis = Basis(Vector3.UP,yaw)
	p.position = at
	p.animate(pace,step,false)

## Two rows that face each other, everybody clapping. `from` is the end the player starts at.
func _rows(g, start: float, way: float, step: float, fresh: bool, eyes: Vector3) -> void:
	for n in crew.size():
		var p = g.players[crew[n]]
		var side := -1.0 if n%2 else 1.0
		p.applaud = 1.0
		p.mirth = .55
		_put(p,Vector3(side*(1.42+.05*sin(n*2.3)),0,start+way*(n/2)*1.45),side*PI/2+.12*sin(n*1.9),0.0,step,fresh)
		p.gaze = eyes

func _gate_shot(a, g, step, fresh, ease, _share) -> void:
	var me := Vector3(0,0,-37.5+PACE*t)
	_rows(g,-33.0,1.0,step,fresh,me+Vector3.UP*1.6)
	_put(g.players[STAR],me,PI,PACE,step,fresh)
	g.players[STAR].mirth = .3
	# From the far end of the lane, between the hands.
	g.view.position = Vector3(lerpf(.55,-.15,ease),lerpf(2.7,1.65,ease),lerpf(-13.5,-19.5,ease))
	g.view.fov = lerpf(36,28,ease)
	g.view.look_at(me+Vector3(0,1.25,1.0))

func _face_shot(a, g, step, fresh, ease, _share) -> void:
	var me := Vector3(0,0,-30.0+PACE*t)
	_rows(g,-33.0,1.0,step,fresh,me+Vector3.UP*1.6)
	var man = g.players[STAR]
	man.mirth = .6
	man.greet = smoothstep(2.6,3.2,t)
	_put(man,me,PI,PACE,step,fresh)
	g.view.position = me+Vector3(lerpf(.5,-.35,ease),1.5,lerpf(3.9,3.1,ease))
	g.view.fov = 34
	g.view.look_at(me+Vector3(0,1.38,0))

func _board_shot(a, g, step, fresh, ease, _share) -> void:
	props.board.visible = true
	props.board.position = Vector3(-.36,lerpf(1.55,2.02,smoothstep(0,.7,t)),29.2)
	props.board.rotation = Vector3(0,.10,.03*sin(t*2.6))
	for n in crew.size():
		var p = g.players[crew[n]]
		p.applaud = smoothstep(1.2+.12*(n%7),1.7+.12*(n%7),t)
		_put(p,Vector3((n%7-3)*3.1+.8*sin(n*4.1),0,14.0-(n/7)*4.2),PI+.25*sin(n*2.7),0.0,step,fresh)
	var man = g.players[STAR]
	man.greet = smoothstep(2.3,2.9,t)
	man.mirth = .5
	_put(man,Vector3(1.25,0,20.5+PACE*.55*t),PI,PACE*.55,step,fresh)
	g.view.position = Vector3(lerpf(.05,.28,ease),1.86,31.6)
	g.view.fov = 36
	g.view.look_at(Vector3(lerpf(.0,.35,ease),1.72,25))

func _lane_shot(a, g, step, fresh, ease, _share) -> void:
	var me := Vector3(0,0,14.0-PACE*t)
	_rows(g,10.5,-1.0,step,fresh,me+Vector3.UP*1.6)
	var man = g.players[STAR]
	man.mirth = .55
	man.greet = smoothstep(3.4,4.0,t)*(1-smoothstep(5.8,6.4,t))
	_put(man,me,0.0,PACE,step,fresh)
	g.view.position = me+Vector3(lerpf(-.45,.55,ease),lerpf(1.35,1.62,ease),lerpf(-4.6,-3.5,ease))
	g.view.fov = 36
	g.view.look_at(me+Vector3(0,1.32,0))

func _rows_shot(a, g, step, fresh, ease, _share) -> void:
	var me := Vector3(0,0,7.0-PACE*t)
	_rows(g,10.5,-1.0,step,fresh,me+Vector3.UP*1.6)
	var man = g.players[STAR]
	man.mirth = .5
	_put(man,me,0.0,PACE,step,fresh)
	# Low along one row, the player passes behind the hands.
	g.view.position = Vector3(3.4,lerpf(1.1,1.5,ease),lerpf(4.6,1.0,ease))
	g.view.fov = 42
	g.view.look_at(Vector3(-.4,1.35,lerpf(6.2,-1.5,ease)))

func _arc(g, step: float, fresh: bool, eyes: Vector3, clap: float) -> void:
	for n in crew.size():
		var p = g.players[crew[n]]
		var row := n%2
		var turn := lerpf(-1.15,1.15,n/float(maxi(1,crew.size()-1)))
		var far := 5.2+row*1.1
		p.applaud = clap
		p.mirth = .3+.4*clap
		_put(p,Vector3(sin(turn)*far,0,-1.6-cos(turn)*(far-2.0)),PI+turn*.55,0.0,step,fresh)
		p.gaze = eyes

func _speech_shot(a, g, step, fresh, _ease, _share) -> void:
	props.mic.visible = true
	props.mic.position = Vector3(.04,0,1.08)
	var man = g.players[STAR]
	var me := Vector3(0,0,.62)
	var clap := 0.0
	if asking == "" and line >= 0: clap = smoothstep(_reading(line)-1.0,_reading(line)-.5,line_time) if line%2 == 1 or line == lines.size()-1 else 0.0
	_arc(g,step,fresh,me+Vector3.UP*1.6,clap)
	man.mirth = .35+.25*sin(clock*.7)
	_put(man,me,PI+.10*sin(clock*.6),0.0,step,fresh)
	man.talking = 1.0 if asking == "" and line >= 0 and line_time < _reading_of(lines[line])-1.2 else 0.0
	# A new angle for every sentence.
	var kind := maxi(0,line)%3 if asking == "" else 0
	var push := smoothstep(0,8,line_time if asking == "" else fmod(t,8.0))
	match kind:
		0:
			g.view.position = Vector3(lerpf(1.45,1.05,push),1.66,lerpf(4.3,3.6,push))
			g.view.fov = 33
			g.view.look_at(me+Vector3(0,1.36,0))
		1:
			g.view.position = Vector3(-3.3,1.45,lerpf(2.9,2.5,push))
			g.view.fov = 31
			g.view.look_at(me+Vector3(.25,1.42,-.1))
		2:
			# Over the shoulder into the main stand.
			g.view.position = Vector3(lerpf(1.7,1.2,push),2.05,-3.0)
			g.view.fov = 48
			g.view.look_at(Vector3(-.2,2.6,14))

func _toss_shot(a, g, step, fresh, ease, _share) -> void:
	# Three flights. They catch, bend a little and throw again.
	var beat := 1.55
	var n := int(t/beat)
	var part := fmod(t,beat)/beat
	var high := [.7,1.0,1.25,1.35,.8,.4][mini(5,n)] as float
	var y := 1.72+4*high*part*(1-part)*(1.0 if n < 5 else 0.0)
	var centre := Vector3(0,y,0)
	for k in crew.size():
		var p = g.players[crew[k]]
		if k < 9:
			var turn := TAU*k/9.0
			p.joy = 1.0
			p.mirth = 1.0
			_put(p,Vector3(sin(turn)*.92,-.07*exp(-part*9.0),cos(turn)*1.22),turn,0.0,step,fresh)
		else:
			var turn := TAU*k/12.0+.3
			p.joy = .85 if k%3 else 0.0
			p.applaud = 0.0 if k%3 else 1.0
			p.mirth = .9
			_put(p,Vector3(sin(turn)*(3.3+.6*(k%2)),absf(sin(t*4.6+k))*.13*(1 if k%3 else 0),cos(turn)*(3.4+.5*(k%2))),turn,0.0,step,fresh)
		p.gaze = centre
	var man = g.players[STAR]
	man.aloft = 1.0
	man.mirth = 1.0
	_put(man,Vector3.ZERO,0.0,0.0,step,fresh)
	man.basis = Basis(Vector3.UP,.18*sin(t*.8))*Basis(Vector3.RIGHT,PI/2+.16*sin(t*2.4))
	man.position = centre-man.basis*Vector3(0,.92,0)
	man.follow()
	var angle := lerpf(-.55,.75,ease)
	g.view.position = Vector3(sin(angle)*8.6,lerpf(1.0,2.0,ease),cos(angle)*8.6)
	g.view.fov = 40
	g.view.look_at(Vector3(0,2.15,0))
	if not pictured and t > beat*2.42:
		pictured = true
		var man_at_work = g.get_node_or_null("Photographer")
		if man_at_work: man_at_work.take("farewell",STAR,140)

func _lap_shot(a, g, step, fresh, ease, _share) -> void:
	# Along the front of the far stand, past the banner.
	for n in crew.size():
		var p = g.players[crew[n]]
		p.applaud = 1.0
		p.mirth = .5
		_put(p,Vector3(-3.0+(n%11)*1.6,0,-17.0+(n/11)*1.3),.12*sin(n*2.1),0.0,step,fresh)
	var man = g.players[STAR]
	var me := Vector3(-30.0+PACE*t,0,-34.6)
	var look := -PI/2
	# He turns to the stand now and then.
	var turn := smoothstep(3.0,3.8,t)*(1-smoothstep(7.4,8.2,t))
	man.greet = smoothstep(.6,1.2,t)
	man.mirth = .8
	_put(man,me,look+turn*1.1,PACE,step,fresh)
	g.view.position = me+Vector3(lerpf(3.6,1.6,ease),lerpf(1.35,1.75,ease),lerpf(5.2,6.4,ease))
	g.view.fov = 44
	g.view.look_at(me+Vector3(.4,2.05,-1.5))

func _circle_shot(a, g, step, fresh, ease, _share) -> void:
	_arc(g,step,fresh,Vector3(0,1.6,.6),1.0)
	var man = g.players[STAR]
	man.applaud = 1.0
	man.mirth = .7
	_put(man,Vector3(0,0,.6),PI,0.0,step,fresh)
	g.view.position = Vector3(lerpf(-1.4,1.2,ease),1.6,lerpf(5.4,4.4,ease))
	g.view.fov = 36
	g.view.look_at(Vector3(0,1.45,0))

func _stand_shot(a, g, step, fresh, ease, _share) -> void:
	var man = g.players[STAR]
	_arc(g,step,fresh,Vector3(0,6,-30),1.0)
	man.applaud = 1.0
	_put(man,Vector3(0,0,-6),0.0,0.0,step,fresh)
	var stadium = g.get_child(0)
	stadium.name_stand(Farewell.surname_of(a.career)+" STAND")
	var sign_at: Vector3 = stadium.stand_sign if stadium.stand_sign != Vector3.ZERO else Vector3(0,12,-46)
	g.view.position = Vector3(lerpf(-9,5,ease),lerpf(2.0,5.0,ease),lerpf(4,-2,ease))
	g.view.fov = lerpf(54,40,ease)
	g.view.look_at(Vector3(0,lerpf(4.0,sign_at.y*.80,smoothstep(0,.6,ease)),sign_at.z))

func _last_shot(a, g, step, fresh, ease, _share) -> void:
	for i in crew: g.players[i].visible = false
	var man = g.players[STAR]
	# A last look around, then to the tunnel.
	var go := maxf(0,t-4.2)
	var turned := smoothstep(3.0,4.2,t)
	_put(man,Vector3(0,0,-PACE*go),PI*(1-turned),PACE if go > 0 else 0.0,step,fresh)
	g.ball.visible = true
	g.ball.position = Vector3(.55,.11,.25)
	g.view.position = Vector3(lerpf(1.2,2.6,ease),lerpf(1.5,7.6,ease),lerpf(5.6,17.0,ease))
	g.view.fov = 42
	g.view.look_at(Vector3(0,1.2,-PACE*go*.6))
	# One bank of lamps after the other.
	var stadium = g.get_child(0)
	var now := clampi(int((t-4.6)/1.25)+1,0,5) if t > 4.6 else 0
	if now != dark:
		dark = now
		g.audio.cue("post")
		stadium.dim(1.0-dark*.165)

# ---- the speech ----

static func _reading_of(words: String) -> float: return 1.7+words.length()*.052
func _reading(n: int) -> float: return _reading_of(lines[n])+(1.1 if n%2 == 1 or n == lines.size()-1 else 0.0) if n in range(lines.size()) else 99.0

func _say(a, n: int) -> void:
	line = n
	line_time = 0.0
	if n == lines.size()-1 and asking == "" and ending < 0:
		# The last sentence is chosen when it is time for it.
		asking = "last"
		_ask(a)
	if n > 0 and n%2 == 0: a.game.audio.react("clap",0.0)
	card.queue_redraw()

func _ask(a) -> void:
	for b in a.canvas.get_children(): if b is Button: b.queue_free()
	a.first = null
	var rows := []
	if asking == "thanks":
		var all := Farewell.thanks()
		ending = -1
		for id in all: rows.append([all[id].name,all[id].icon,func():
			said = id
			lines = Farewell.speech(a.career,id,0)
			asking = ""
			_drop(a)
			_say(a,0)])
	else:
		for i in Farewell.words.last.size(): rows.append([Farewell.words.last[i].name,"talk",func():
			ending = i
			lines[-1] = Farewell.speech(a.career,said,i)[-1]
			asking = ""
			_drop(a)
			_say(a,lines.size()-1)])
	var wide := 1500.0/rows.size()
	var made := []
	for i in rows.size():
		var b = a.button(rows[i][0],892,rows[i][2],210+i*wide,wide-12,78)
		b.mark = rows[i][1]
		made.append(b)
	a.chain(made)
	made[0].grab_focus()

func _drop(a) -> void:
	for b in a.canvas.get_children(): if b is Button: b.queue_free()
	a.first = null

# ---- words on the screen ----

func _titles(s, a) -> void:
	if scene == "" or not is_instance_valid(a.game): return
	var c = a.career
	var name: String = c.squad()[9].name.to_upper()
	Style.fade(s,Rect2(0,760,1920,320),Style.blue("030c2200"),Style.blue("030c22e0"),true)
	var tone: Color = a.game.kits[0].shirt
	var f := Farewell.facts(c)
	match list[shot][0]:
		"gate": a.walkout._strap(s,"THE LAST MATCH","%s   •   %s"%[a.home_name,a.game.get_child(0).venue_name],tone)
		"face": a.walkout._strap(s,"%s   %s"%[f.number,name],"%s   •   %s   •   %s"%[f.seasons,f.matches,f.goals],tone)
		"board": a.walkout._strap(s,"%d′"%int(a.game.minute),"The board goes up, and everybody knows for whom",tone)
		"rows": a.walkout._strap(s,name,"Both teams have made a guard of honour",tone)
		"speech":
			if asking != "": Style.text(s,"WHOM DO YOU WANT TO THANK?" if asking == "thanks" else "AND THE LAST SENTENCE?",Rect2(210,826,1500,56),46,WHITE,true,Style.CENTRE)
			elif line >= 0:
				var words: String = lines[line]
				var show := words.left(ceili(words.length()*clampf(line_time/(_reading_of(words)-1.5),0,1)))
				Style.slab(s,Rect2(240,824,1440,150),Style.blue("0f2f63f0"),Style.blue("07193af6"),30)
				Style.slab(s,Rect2(240,824,10,150),tone)
				Style.prose(s,show,Rect2(290,842,1340,120),38,WHITE,3)
		"lap":
			if scene == "home": a.walkout._strap(s,"THE LAST HOME MATCH","Thank you, %s"%c.squad()[9].name,tone)
			elif gift == 0: a.walkout._strap(s,"A FRAMED SHIRT","From everybody at %s"%f.host,tone)
			else: a.walkout._strap(s,"NUMBER %s STAYS WITH YOU"%f.number,"Nobody at %s will wear it again"%f.host,tone)
		"circle": a.walkout._strap(s,name,"%s   •   %s"%[f.matches,f.goals],tone)
		"stand": a.walkout._strap(s,"A NEW NAME","The %s Stand, from today on"%Farewell.surname_of(c).capitalize(),tone)
		"last":
			var sum := Story.summary(c)
			var show := smoothstep(6.0,7.6,t)
			s.draw_rect(Rect2(0,0,1920,1080),Color(0,0,0,.62*smoothstep(10.6,12.8,t)))
			if show <= 0: return
			var years := "%d – %d"%[2025+(sum.clubs[0]["from"] if sum.clubs.size() else 1),2026+Story.of(c).get("goodbye",c.season)]
			Style.text(s,name,Rect2(160,330,1600,170),150,Color(WHITE,show),true,Style.CENTRE)
			Style.text(s,years,Rect2(160,500,1600,60),48,Color(GOLD,show),true,Style.CENTRE)
			Style.text(s,"%s     %s     %s"%[f.matches,f.goals,f.titles],Rect2(160,580,1600,50),36,Color(SOFT,smoothstep(7.4,8.8,t)),false,Style.CENTRE)

# ---- before it ----

const Flag = preload("res://ui/flag.gd")
const ROWS := ["Against","Where","The shirt","The money goes to"]

func crowd(a) -> int:
	var ground: Dictionary = a.game.get_meta("ground_profile",{})
	return roundi(a.game.get_child(0).attendance*{3:1.6,4:5.4,7:.1}.get(int(ground.get("style",1)),2.7))

func kits(a, f: Dictionary) -> Array:
	var c = a.career
	var own: Dictionary = a.Kits.season_set(f.home_id,f.shirt)[0].duplicate() if f.home_id >= 36 else a.Kits.strip(f.home_id,0)
	match f.kind:
		"nation": return a.Kits.separate(own,a.Kits.national(f.opponent))
		"world":
			var white: bool = a.Kits.distance(own.shirt,Color("f4f5f7")) > .7
			return a.Kits.keepers(own,{"shirt":Color("f4f5f7") if white else Color("141a2c"),"trim":Color("d8b24a"),"shorts":Color("f4f5f7") if white else Color("141a2c"),"socks":Color("f4f5f7") if white else Color("141a2c"),"pattern":"clean","club":0})
	for i in 3:
		var kit: Dictionary = a.Kits.strip(f.id,i)
		if a.Kits.distance(own.shirt,kit.shirt) >= .65: return a.Kits.keepers(own,kit)
	return a.Kits.separate(own,a.Kits.strip(f.id,0))

func plan(a) -> void:
	var c = a.career
	var p: Dictionary = c.squad()[9]
	var t := Farewell.plan(c)
	var rivals := Farewell.opponents(c)
	var places := Farewell.grounds(c)
	var level := Farewell.gift(c)
	var early := Farewell.first_year(c)
	a.clear("testimonial")
	a.header("Farewell match    /    %s says thank you"%Farewell.called(c,Farewell.host(c)),"Main menu")
	var f := Farewell.fixture(c)
	a.stand(kits(a,f)[0],94,214,400,698,.12,p)
	a.paint(94,214,400,698,func(s):
		Style.fade(s,Rect2(2,540,396,156),Style.blue("04102a00"),Style.blue("04102af0"),true)
		Style.text(s,p.name.to_upper(),Rect2(24,590,356,50),42,WHITE,true)
		Style.text(s,"Number %d, one last time"%Farewell.number(c),Rect2(25,640,356,32),24,GOLD))
	var made := []
	var values := [[rivals[t.against].name,rivals[t.against].note],[places[t.ground].name,places[t.ground].note],
		["This season's shirt" if t.shirt == 0 or early == c.season else "The shirt of %d–%02d"%[2025+early,(2026+early)%100],"As your team mates know you" if t.shirt == 0 or early == c.season else "The one you began with here"],
		[Farewell.CAUSES[t.cause][0],"What the tickets bring in"]]
	for i in 4:
		var b = a.button(ROWS[i],214+i*116,func(): _step(1,a,i),512,760,106)
		b.nudge = func(by): _step(by,a,i)
		b.sideways = true
		b.content = func(s,ink,active):
			Style.text(s,ROWS[i],Rect2(24,8,240,34),23,ink if active else LIME)
			match i:
				0:
					if rivals[t.against].kind == "club": a.home.paint_crest(s,rivals[t.against].id,Rect2(30,42,48,54))
					elif rivals[t.against].kind == "nation": Flag.paint(s,Rect2(26,50,56,38),rivals[t.against].name)
					else: Style.icon(s,"globe",Vector2(54,70),46,ink if active else GOLD)
				1: Style.icon(s,"stadium",Vector2(54,70),46,ink if active else GOLD)
				2: Style.icon(s,"shirt",Vector2(54,70),46,ink if active else GOLD)
				3: Style.icon(s,Farewell.CAUSES[t.cause][1],Vector2(54,70),46,ink if active else GOLD)
			s.stepper(130,736,62,ink if active else LIME,11)
			Style.text(s,values[i][0],Rect2(158,24,550,44),36,ink,true,Style.CENTRE)
			Style.text(s,values[i][1],Rect2(158,66,550,30),22,ink if active else SOFT,false,Style.CENTRE)
		made.append(b)
	a.panel(512,690,760,222,"What the club has in mind",Farewell.GIFTS[level][0],GOLD)
	a.paint(512,750,760,162,func(s):
		for i in 3:
			var on := i <= level
			Style.icon(s,["file","shirt","stadium"][i],Vector2(60+i*245,40),46,GOLD if on else Style.MUTE)
			Style.text(s,["Framed shirt","Your number","Your stand"][i],Rect2(92+i*245,18,160,44),25,WHITE if on else Style.MUTE)
		Style.prose(s,Farewell.GIFTS[level][1],Rect2(28,84,704,70),25,SOFT,2))
	var guests := Farewell.people(c)
	a.panel(1290,214,536,698,"Guests","%d of %d come"%[guests.filter(func(g): return g.id not in t["away"]).size(),guests.size()])
	if guests.is_empty(): a.paint(1290,280,536,200,func(s): Style.prose(s,"Both teams come as they are.",Rect2(30,60,476,80),27,SOFT,2))
	var known := []
	for i in guests.size():
		var guest: Dictionary = guests[i]
		var on: bool = guest.id not in t["away"]
		var flip := func():
			if on: t["away"].append(guest.id)
			else: t["away"].erase(guest.id)
			c._save()
			plan(a)
			for other in a.canvas.get_children(): if other is Button and not other.is_queued_for_deletion() and other.has_meta("guest") and other.get_meta("guest") == guest.id: other.grab_focus()
		var b = a.row("%s, %s"%[guest.name,guest.who],1306,286+i*98,504,90,flip,func(s,ink,active):
			a.Face.paint(s,Rect2(6,2,86,86),a.faces,guest.player,kits(a,f)[0 if guest["with"] else 1])
			Style.person(s,guest.name,Rect2(104,8,330,40),28,ink if on or active else Style.MUTE)
			Style.text(s,guest.who+("" if guest["with"] else ", for the others"),Rect2(104,46,340,32),21,ink if active else GOLD if on else Style.MUTE)
			Style.check(s,Vector2(468,45),on,15))
		b.set_meta("guest",guest.id)
		a.follow_faces(b)
		known.append(b)
	var again := func():
		Story.play_on(c)
		a.hub()
	var hand := func():
		Farewell.quiet(c)
		a.hub()
	var foot := [a.button("Main menu",930,a.title,94,240,72),a.button("One more year",930,again,344,270,72),a.button("No match, only a handshake",930,hand,624,460,72)]
	var go = a.button("To the match",930,func(): a.start_game("player",true,Farewell.fixture(c)),1386,440,72)
	go.strong = true
	foot.append(go)
	a.chain(foot)
	for i in made.size():
		if known.size(): made[i].focus_neighbor_right = made[i].get_path_to(known[mini(i,known.size()-1)])
	a.first = go
	go.grab_focus()

func _step(by: int, a, i: int) -> void:
	var c = a.career
	var t := Farewell.plan(c)
	match i:
		0: t.against = posmod(t.against+by,Farewell.opponents(c).size())
		1: t.ground = posmod(t.ground+by,Farewell.grounds(c).size())
		2: t.shirt = 0 if Farewell.first_year(c) == c.season else 1-t.shirt
		3:
			var all: Array = Farewell.CAUSES.keys()
			t.cause = all[posmod(all.find(t.cause)+by,all.size())]
	c._save()
	plan(a)
	for b in a.canvas.get_children(): if b is Button and not b.is_queued_for_deletion() and b.text == ROWS[i]: b.grab_focus()

## The board is up. The score stands, whatever it is.
func depart(a) -> void:
	var g = a.game
	g.over = true
	var done := func(): a.result(g.home,g.away,g.goals,g.assists)
	if OS.has_environment("FE_TEST") and not OS.has_environment("FE_CEREMONY"): done.call()
	else: play(a,"goodbye",done)
