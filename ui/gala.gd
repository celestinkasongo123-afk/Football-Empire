extends RefCounted
## An award night on a stage. A host reads out the winners one by one, and each of them
## comes up alone. For the great prize the last three sit in the front row until the
## envelope is open; then one of them stands up and takes the stage. A winner says a
## few words and goes over to the photographers.

const Style = preload("res://ui/style.gd")
const Flag = preload("res://ui/flag.gd")
const Hall = preload("res://world/gala.gd")
const Trophy = preload("res://world/trophy.gd")
const Prizes = preload("res://career/prizes.gd")
const Life = preload("res://career/life.gd")
const Box = preload("res://game/commentary.gd")
const Sound = preload("res://game/audio.gd")
const Album = preload("res://career/album.gd")
const Athlete = preload("res://world/athlete.gd")
const Poses = preload("res://ui/poses.gd")
const WHITE = Style.WHITE
const SOFT = Style.SOFT
const NAVY = Style.NAVY
const OWN := 10
# What the host says, by the rule of an award.
const SAY := {"keeper":"gala.keeper","clean":"gala.keeper","ratio":"gala.keeper","cup_keeper":"gala.keeper","goals":"gala.scorer","scorer":"gala.scorer","cup_goals":"gala.scorer","shoe":"gala.shoe","assists":"gala.assists","young":"gala.young","rookie":"gala.young","cup_young":"gala.young",
	"coach":"gala.coach","club":"gala.club","eleven":"gala.team","goal":"gala.goal","defender":"gala.defender","midfielder":"gala.midfielder","forward":"gala.forward"}
const WORDS := [["Thank you to everybody who ran for me, passed to me and shouted at me. This belongs to all of you.",{"mates":5.0,"fans":3.0,"trust":3}],
	["I told you when I was sixteen. Some of you laughed. I remember who.",{"fans":4.0,"press":5.0,"mates":-1.5}],
	["Next year somebody else will stand here. Unless I work harder than all of them. So good night, I have training tomorrow.",{"press":4.0,"fans":2.5,"trust":2}]]
const POSES := [["show","Hold it"],["point","Point at it"],["face","Next to your face"],["kiss","Kiss it"],["lift","Lift it"]]
const SPOT := Vector3(.95,0,1.15)	# where a winner stands
const FIRST := [5,2,4]	# seats of the last three
var GOLD := Style.GOLD
var app
var hall
var stage: SubViewport
var board: SubViewport
var canvas: Control
var overlay: Control
var night := {}
var show_id := "ballon"
var season := 1
var acts := []		# [award, nominees]
var steps := []
var step := 0
var clock := 0.0
var spoken := false
var shown := false
var host
var finalists := []	# in the front row, in the order of the votes
var guests := []	# everybody else who can be recognized
var winners := {}	# act -> the athlete who comes up
var cups := {}		# act -> trophy
var waiting := []	# people who still have to be dressed
var walked := 0.0
var said := -1
var style := 0
var was := 0
var turn := 1.0		# how far the arms are on their way to a new pose
var photo := false
var shots := 0
var solo := false	# only the photo wall

# ---- before the curtain ----

func open(a, show := "") -> void:
	app = a
	var c = a.career
	season = c.season-1
	show_id = show if show != "" else Prizes.tonight(c)
	night = Prizes.night(c,season,show_id) if show_id != "" else {}
	if night.is_empty():
		a.awards_ui.show(a)
		return
	acts = Prizes.open_rows(c,season,show_id).filter(func(act): return act[1].size() > 0)
	solo = false
	_plan()
	_enter()

## Only the photographers: for a prize that comes without an evening.
func picture(a, id: String, year: int) -> void:
	app = a
	season = year
	show_id = "league" if Prizes.info(id).get("show","") == "league" else {"best":"best","uefa":"uefa"}.get(Prizes.info(id).get("show",""),"ballon")
	var row := {"id":OWN,"name":a.career.squad()[9].name,"club":a.career.club,"won":true,"position":a.career.squad()[9].position}
	night = {"title":Prizes.info(id).name,"city":"","open":false}
	acts = [[id,[row]]]
	solo = true
	steps = [{"id":"wall","long":0.0,"say":""}]
	_enter()

func _plan() -> void:
	steps = [{"id":"open","long":6.6,"say":"gala.open" if show_id == "ballon" else "gala.open."+show_id}]
	for i in acts.size()-1:
		var a := Prizes.info(acts[i][0])
		var say: String = SAY.get(a.rule,"gala.players" if a.get("votes","") == "players" else "gala.player")
		var at: float = {"goal":5.2,"eleven":1.0,"coach":4.4,"club":3.0}.get(a.rule,3.6)
		steps.append({"id":"act","act":i,"long":at+({"eleven":6.6,"coach":3.6,"club":3.6}.get(a.rule,4.8)),"at":at,"say":say})
	if acts[-1][1].size() > 10: steps.append({"id":"list","long":13.0,"say":"gala.list"})
	steps.append({"id":"three","long":8.1 if acts[-1][1].size() > 2 else 5.4,"say":"gala.three"})
	steps.append({"id":"envelope","long":6.6,"say":"gala.envelope" if show_id == "ballon" else "gala.envelope.main"})
	steps.append({"id":"name","long":9.4,"say":""})
	steps.append({"id":"hand","long":9.6,"say":"gala.hand"})
	if _mine(acts[-1]): steps.append({"id":"speech","long":0.0,"say":"gala.speech"})
	if app.career.mode == "player" and acts.any(_mine): steps.append({"id":"wall","long":0.0,"say":"gala.photo"})
	steps.append({"id":"close","long":4.0,"say":"gala.close"})

func _mine(act: Array) -> bool: return Prizes.winners(act[1]).any(func(r): return r.id == OWN and (app.career.mode == "player" or r.get("coach",false)))

func _enter() -> void:
	var a = app
	step = 0
	clock = 0.0
	said = -1
	walked = 0.0
	style = 0
	was = 0
	turn = 1.0
	photo = false
	shots = 0
	finalists = []
	guests = []
	winners = {}
	cups = {}
	waiting = []
	a.clear("gala")
	var room := SubViewportContainer.new()
	room.stretch = true
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	a.put(room,0,0,1920,1080)
	stage = SubViewport.new()
	stage.own_world_3d = true
	stage.msaa_3d = Viewport.MSAA_4X
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	room.add_child(stage)
	board = SubViewport.new()
	board.size = Vector2i(1280,720)
	board.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	board.disable_3d = true
	stage.add_child(board)
	canvas = Panel_.new()
	canvas.job = _screen
	canvas.size = Vector2(1280,720)
	board.add_child(canvas)
	hall = Hall.new()
	stage.add_child(hall)
	hall.build(board.get_texture(),show_id,[a.brand.get("accent",Style.LIME),a.brand.get("base",Style.NAVY)] if show_id == "league" else [])
	GOLD = hall.accent if show_id != "ballon" else Style.GOLD
	var paper := SubViewport.new()
	paper.size = Vector2i(2496,1404)
	paper.render_target_update_mode = SubViewport.UPDATE_ONCE
	paper.disable_3d = true
	stage.add_child(paper)
	var print_ := Panel_.new()
	print_.job = _wallpaper
	print_.size = Vector2(2496,1404)
	paper.add_child(print_)
	hall.backdrop.albedo_texture = paper.get_texture()
	if solo:
		_winner(0)
		_trophies()
	else:
		host = _person_on({"id":4711,"name":"Host","number":1,"age":54,"position":"CB","skin":1,"hair":0,"height_cm":183,"weight_kg":80,"kit":{"suit":{"cut":1,"neck":0,"cloth":1,"lapel":1,"square":1},"plain":true,"names":false}},Hall.DESK,.42)
		_seat_people()
		hall.present(Prizes.info(acts[-1][0]).trophy)
	# Every face of the evening is drawn while the camera is still outside.
	for act in acts:
		for row in act[1].slice(0,30):
			var who: Dictionary = a.Newsroom.person(a.career,row.id)
			if not who.is_empty(): a.faces.portrait(who,a.news_ui.Pictures.colours(a,row.club).kit)
	overlay = a.paint(0,0,1920,1080,_front)
	a.home.footer(a,"",false,[["A","Next"],["B","Skip to the results" if not solo else "Back"]],1016)
	_begin()
	tick(a,0.0)

class Panel_ extends Control:
	var job: Callable
	func _process(_dt: float) -> void: queue_redraw()
	func _draw() -> void: job.call(self)

func _person_on(person: Dictionary, at: Vector3, yaw: float, near := true):
	var p = Athlete.new()
	hall.add_child(p)
	p.cinematic = near
	var chosen := person.has("skin")
	var kit: Dictionary = person.kit if person.has("kit") and person.kit.has("suit") else Hall.suit(person)
	p.setup(0,int(person.get("number",10)),int(person.skin) if chosen else -1,int(person.get("hair",0)) if chosen else -1,-1,person.merged({"kit":kit},true),false)
	p.position = at
	p.rotation.y = yaw+PI
	p.last_position = at
	p.last_yaw = p.rotation.y
	return p

## The person behind a row. Managers without a face stay off the stage.
func _person(row: Dictionary) -> Dictionary:
	var c = app.career
	if row.get("coach",false) or row.get("club_prize",false):
		if row.id != OWN: return {}
		return {"id":absi(hash(c.manager_name)),"name":row.name,"number":1,"age":48,"position":"CB","height_cm":182,"weight_kg":82,"suit":app.career.Office.suit_of(app.career)}
	var who: Dictionary = app.Newsroom.person(c,row.id)
	return who.duplicate(true)

func _seat(index: int) -> Vector3: return hall.seats[index][0]

func _seat_people() -> void:
	var main: Array = acts[-1][1]
	for i in mini(3,main.size()):
		var who := _person(main[i])
		if who.is_empty(): who = {"id":main[i].id,"name":main[i].name,"position":"CM","age":27}
		var p = _person_on(who,_seat(FIRST[i]),PI)
		p.set_meta("place",i)
		finalists.append(p)
	# The other chairs belong to nominees of the evening. They are dressed one by one.
	var known := main.slice(0,3).map(func(r): return r.id)
	var chairs := []
	for i in hall.seats.size(): if i not in FIRST.slice(0,finalists.size()): chairs.append(i)
	for act in acts:
		for row in act[1]:
			if chairs.is_empty() or row.id in known or row.get("coach",false) or row.get("club_prize",false): continue
			known.append(row.id)
			waiting.append(["seat",row,chairs.pop_front()])
	for i in acts.size()-1: waiting.insert(mini(i*2,waiting.size()),["act",i])

func _dress_next() -> void:
	if waiting.is_empty(): return
	var job: Array = waiting.pop_front()
	if job[0] == "act": _winner(job[1])
	else:
		var who := _person(job[1])
		if who.is_empty(): return
		var p = _person_on(who,_seat(job[2]),PI,false)
		p.visible = true
		guests.append(p)

## Whoever comes up for a small prize, with the trophy.
func _winner(i: int) -> void:
	if winners.has(i): return
	winners[i] = null
	var a := Prizes.info(acts[i][0])
	if a.rule in ["eleven","club"] and not (a.rule == "eleven" and _mine(acts[i])): return
	var first := Prizes.winners(acts[i][1])
	var row: Dictionary = first[0]
	for r in first: if r.id == OWN: row = r
	var who := _person(row)
	if who.is_empty(): return
	var p = _person_on(who,SPOT,0.0)
	p.visible = solo
	winners[i] = p
	var cup = Trophy.make(a.trophy,[],str(row.get("shirt",who.get("shirt",who.get("number","")))) if a.trophy == "shirt" else "")
	cup.scale = Vector3.ONE*Hall.size_of(cup)
	cup.visible = solo
	cup.set_meta("held",true)
	hall.add_child(cup)
	cups[i] = cup

# ---- the course of the evening ----

func _now() -> Dictionary: return steps[step]

func _begin() -> void:
	clock = 0.0
	spoken = false
	shown = false
	var now := _now()
	for node in app.canvas.get_children(): if node.has_meta("choice"): node.queue_free()
	for i in winners:
		if winners[i] != null and now.id != "wall": winners[i].visible = false
		if cups.has(i) and now.id != "wall": cups[i].visible = false
	if now.id == "act": _winner(now.act)
	match now.id:
		"speech": _answers()
		"wall": _photographers()
		_: _plain_button()
	if now.id == "name": walked = 0.0
	if now.id == "hand" and is_instance_valid(hall.prize): hall.prize.set_meta("held",true)

func _plain_button() -> void:
	var next = app.button("",0,advance,0,1,1)
	next.modulate.a = 0.0
	next.set_meta("choice",true)
	app.first = next
	next.grab_focus()

func advance() -> void:
	var now := _now()
	if now.id == "speech" and said < 0: return
	# A result that is not on the screen yet comes first.
	if now.has("at") and clock < now.at:
		clock = now.at
		return
	if step+1 >= steps.size():
		finish(app)
		return
	step += 1
	_begin()

func finish(a) -> void:
	var c = a.career
	Box.hush(a)
	if not solo:
		Prizes.close(c,season,show_id)
		c._save()
	var on := func():
		if solo: a.awards_ui.show(a,"Awards",acts[0][0])
		else: a.awards_ui.show(a,"Evenings",season)
	# The world hears about the winner while the hall is still being swept.
	if not solo and (not OS.has_environment("FE_TEST") or OS.has_environment("FE_SAGA")) and a.cinema.due(a,on): return
	on.call()

func tick(a, dt: float) -> void:
	clock += dt
	var now := _now()
	hall.tick(dt)
	if int(hall.clock*4.0) != int((hall.clock-dt)*4.0): _dress_next()
	if not spoken and clock > .5:
		spoken = true
		_speak(now)
	if now.has("at") and not shown and clock >= now.at:
		shown = true
		_clap(-7.0)
	if now.id == "name" and not shown and clock > .25:
		shown = true
		var row: Dictionary = Prizes.winners(acts[-1][1])[0]
		if Box.recite(a,"gala.winner",row.name) <= 0.0: Box.recite(a,"gala.winner.plain")
		_clap(0.0)
		for p in hall.paper: p.emitting = true
	if now.long > 0 and clock >= now.long:
		advance()
		if a.page != "gala": return
		now = _now()
	_people(dt,now)
	_look(now)
	overlay.queue_redraw()

func _speak(now: Dictionary) -> void:
	if now.say == "": return
	var who := ""
	if now.id == "act":
		var first := Prizes.winners(acts[now.act][1])
		if first.size() == 1 and not first[0].get("coach",false): who = first[0].name
	Box.recite(app,now.say,who)
	if now.id == "act" and Prizes.info(acts[now.act][0]).rule == "goal":
		var here := step
		app.get_tree().create_timer(now.at-.4).timeout.connect(func(): if app.page == "gala" and step == here: Box.recite(app,"gala.goal.win",who))

func _clap(volume: float) -> void:
	if Sound.silent(): return
	Sound._play(app,"clap",randf_range(.96,1.04),volume,&"Crowd")
	if volume > -3: Sound._play(app,"swell",1.0,-9.0,&"Crowd")

## Height of the floor between the front row and the stage.
static func _floor_at(z: float) -> float: return lerpf(0.0,Hall.GROUND,clampf((z-2.85)/1.30,0,1))

func _people(dt: float, now: Dictionary) -> void:
	var id: String = now.id
	if id == "wall":
		_at_the_wall(dt)
		return
	var applause: bool = (id == "act" and shown and Prizes.info(acts[now.act][0]).rule != "eleven") or id in ["name","hand"] or id == "speech" and said >= 0
	host.mirth = .25
	host.talking = 1.0 if id in ["open","act","three","envelope"] and clock > .5 and clock < 3.4 else 0.0
	host.animate(0.0,dt,false)
	for p in guests:
		p.animate(0.0,dt,false)
		p.mirth = .35 if applause else .1
		p.sit(0.0,1.0 if applause else 0.0)
	for i in finalists.size():
		var p = finalists[i]
		if i == 0 and (id in ["name","hand","speech","close"]): continue
		p.mirth = (.45 if applause else .12)
		p.animate(0.0,dt,false)
		p.sit(0.0,1.0 if applause else 0.0)
	if id == "act" and winners.get(now.act) != null:
		var p = winners[now.act]
		p.visible = shown
		cups[now.act].visible = shown
		if shown:
			p.mirth = .85
			p.animate(0.0,dt,false)
			Poses.prize(p,cups[now.act],"face" if clock-now.at > 2.6 else "show","show",(clock-now.at-2.6)/.8)
	if finalists.is_empty(): return
	var star = finalists[0]
	var cup = hall.prize
	match id:
		"name": _walk(star,dt)
		"hand":
			star.position = SPOT
			star.rotation.y = PI-.05
			star.mirth = 1.0
			star.animate(0.0,dt,false)
			# The host brings the prize over from the plinth and goes back.
			var bring := smoothstep(.2,2.2,clock)
			var away := smoothstep(3.5,5.6,clock)
			var meet := SPOT+Vector3(-.82,0,.05)
			var before: Vector3 = host.position
			host.position = Hall.DESK.lerp(meet,bring).lerp(Hall.DESK,away)
			var speed: float = host.position.distance_to(before)/maxf(dt,.001)
			# Turning takes a moment, nobody snaps round.
			var way: float = -PI/2 if away <= 0.0 and bring < 1.0 else PI/2 if away > 0.0 and away < .97 else (-PI/2-.25 if away <= 0.0 else PI+.42)
			host.rotation.y = lerp_angle(host.rotation.y,way,1-exp(-5.0*dt))
			host.last_position = before
			host.animate(clampf(speed,0,1.7),dt,false)
			if clock < 2.6: Poses.prize(host,cup,"show")
			elif clock < 3.3:
				# Two pairs of hands for a moment.
				Poses.prize(host,cup,"show")
				var from: Transform3D = cup.global_transform
				Poses.prize(star,cup,"show")
				cup.global_transform = from.interpolate_with(cup.global_transform,smoothstep(2.6,3.3,clock))
			else: Poses.prize(star,cup,"lift","show",(clock-5.4)/.8)
		"speech":
			star.position = SPOT
			star.rotation.y = PI-.05
			star.mirth = .6
			star.talking = 1.0 if said >= 0 and clock < 4.0 else 0.0
			star.animate(0.0,dt,false)
			Poses.prize(star,cup,"show")
		"close":
			star.animate(0.0,dt,false)
			Poses.prize(star,cup,"show")

## Up from the chair, along the aisle, over the steps and to the middle of the stage.
func _walk(p, dt: float) -> void:
	var seat := _seat(FIRST[0])
	if clock < 1.5:
		p.mirth = 1.0
		p.animate(0.0,dt,false)
		p.sit(0.0,0.0)
		return
	if clock < 2.7:
		p.mirth = 1.0
		p.animate(0.0,dt,false)
		p.sit((clock-1.5)/1.2,0.0)
		p.position = seat+Vector3(0,0,-.34*smoothstep(1.7,2.7,clock))
		return
	var path := [seat+Vector3(0,0,-.34),Vector3(.25,Hall.GROUND,seat.z-.72),Vector3(.20,Hall.GROUND,4.2),Vector3(.45,0,2.7),SPOT]
	walked += dt*1.62*smoothstep(2.7,3.3,clock)
	var left := walked
	var at: Vector3 = path[-1]
	var way := Vector3.ZERO
	for i in path.size()-1:
		var a := Vector3(path[i].x,0,path[i].z)
		var b := Vector3(path[i+1].x,0,path[i+1].z)
		var long := a.distance_to(b)
		if left < long:
			at = a.lerp(b,left/long)
			way = (b-a)/long
			break
		left -= long
	at.y = _floor_at(at.z)
	p.position = at
	p.mirth = .9
	if way != Vector3.ZERO:
		p.rotation.y = lerp_angle(p.rotation.y,atan2(-way.x,-way.z),1.0-exp(-7.0*dt))
		p.animate(1.55,dt,false)
	else:
		p.rotation.y = lerp_angle(p.rotation.y,PI-.05,1.0-exp(-5.0*dt))
		p.animate(0.0,dt,false)

# ---- cameras ----

func _view(from: Vector3, to: Vector3, lens: float) -> void:
	hall.view.fov = lens
	hall.view.position = from
	hall.view.look_at(to)

func _look(now: Dictionary) -> void:
	var t := clock
	match now.id:
		"open":
			var k := smoothstep(0.0,7.0,t)
			_view(Vector3(lerpf(-6.5,1.5,k),lerpf(5.4,2.9,k),lerpf(19.5,11.5,k)),Vector3(0,2.6,-3),42)
		"act":
			var a := Prizes.info(acts[now.act][0])
			if t < minf(1.9,now.at): _view(Hall.DESK+Vector3(1.0+t*.05,1.72,4.3),Hall.DESK+Vector3(.42,1.50,0),27)
			elif t < now.at+.7 or winners.get(now.act) == null: _view(Vector3(lerpf(-.8,.5,smoothstep(2.0,8.0,t)),2.75,6.9-.05*t),Vector3(0,3.45,-4.6),34)
			else:
				var s: float = t-now.at-.7
				_view(SPOT+Vector3(-.75+s*.12,1.50,2.85-s*.10),SPOT+Vector3(.0,1.36,0),30)
		"list": _view(Vector3(sin(t*.18)*.6,2.9,6.6-.10*t),Vector3(0,3.5,-4.6),31)
		"three":
			var i := clampi(int(t/2.7),0,finalists.size()-1)
			var order := _seats_order()
			var p = finalists[order[i]]
			var s := fmod(t,2.7)
			_view(p.position+Vector3(lerpf(.40,.10,s/2.7),1.30,-2.25),p.position+Vector3(0,1.17,0),24)
		"envelope":
			if t < 2.4: _view(Hall.DESK+Vector3(.9,1.66,3.9),Hall.DESK+Vector3(.30,1.48,0),25)
			elif t < 4.4: _view(Vector3(.75-(t-2.4)*.10,.52,2.35),Vector3(.75,.33,5.1),34)
			else: _view(Hall.PLINTH+Vector3(-.9+(t-4.4)*.2,1.62,2.1),Hall.PLINTH+Vector3(0,1.27,0),24-(t-4.4)*2.0)
		"name":
			var p = finalists[0]
			if t < 2.9: _view(_seat(FIRST[0])+Vector3(-.35+t*.10,1.35,-2.5),_seat(FIRST[0])+Vector3(0,1.15+.30*smoothstep(1.6,2.7,t),0),28)
			elif t < 6.2: _view(Vector3(-2.7,1.75,1.7),p.position+Vector3(0,1.15,0),34)
			else: _view(Vector3(2.6-(t-6.2)*.25,1.70,5.6),p.position+Vector3(0,1.25,0),32)
		"hand":
			if t < 3.4: _view(SPOT+Vector3(-.40,1.52,3.5),SPOT+Vector3(-.36,1.28,0),29)
			elif t < 7.6: _view(SPOT+Vector3(lerpf(-1.3,.3,smoothstep(3.4,7.6,t)),lerpf(1.2,1.5,smoothstep(3.4,7.6,t)),lerpf(3.5,3.9,smoothstep(3.4,7.6,t))),SPOT+Vector3(0,1.58,0),33)
			else: _view(Vector3(2.4-(t-7.6)*.5,2.4,8.4+(t-7.6)*.9),Vector3(.6,2.2,-1.5),40)
		"speech": _view(Vector3(SPOT.x-.70,1.58,4.7),Vector3(SPOT.x-.62,1.34,1.1),26)
		"wall":
			var wide: bool = POSES[style][0] == "lift"
			_view(Hall.WALL+Vector3(0,1.42,2.62 if not wide else 3.30),Hall.WALL+Vector3(-.62,1.26 if not wide else 1.42,0),34)
		"close": _view(Vector3(2.5+t*.3,3.4+t*.25,13.0+t*.8),Vector3(0,2.4,-3),42)

## From left to right as the camera sees them, so that nobody can guess.
func _seats_order() -> Array:
	var order := range(finalists.size())
	order.sort_custom(func(x,y): return finalists[x].position.x > finalists[y].position.x)
	return order

# ---- a few words ----

func _answers() -> void:
	var a = app
	for i in WORDS.size():
		var b = a.button(WORDS[i][0],0,_say.bind(i),96,1100,96)
		b.position.y = 640+i*112
		b.content = func(s,ink,active):
			Style.icon(s,["heart","star","talk"][i],Vector2(48,48),38,ink if active else GOLD)
			Style.prose(s,"“%s”"%WORDS[i][0],Rect2(92,16,984,70),26,ink,2)
		b.set_meta("speech",true)
		b.set_meta("choice",true)
		if i == 0:
			a.first = b
			b.grab_focus()

func _say(i: int) -> void:
	if said >= 0: return
	said = i
	var c = app.career
	if c.mode == "player":
		Life.of(c)[Life.TONES[i]] += 1
		Life.shift(c,WORDS[i][1].duplicate(),"The speech at the gala")
	_clap(-4.0)
	step += 1
	_begin()

# ---- the photographers ----

## Everything the player has won tonight. The greatest prize is held, the others stand
## on small columns next to the wall.
func _trophies() -> void:
	var mine := []
	for i in acts.size(): if _mine(acts[i]): mine.append(i)
	if mine.is_empty(): return
	var held: int = mine[-1]
	var others := mine.slice(0,-1).slice(-3)
	for k in others.size():
		var i: int = others[k]
		var cup = cups.get(i)
		if cup == null:
			var kind: Dictionary = Prizes.info(acts[i][0])
			cup = Trophy.make(kind.trophy,[],str(app.career.squad()[9].get("shirt",10)) if kind.trophy == "shirt" else "")
			cup.scale = Vector3.ONE*Hall.size_of(cup)
			hall.add_child(cup)
			cups[i] = cup
		var x := .78+.42*k
		var tall := .82-.10*k
		var column := MeshInstance3D.new()
		column.mesh = Trophy.lathe([Vector2(0,0),Vector2(.17,0),Vector2(.17,.03),Vector2(.13,.05),Vector2(.13,tall-.04),Vector2(.17,tall-.02),Vector2(.17,tall),Vector2(0,tall)],6,true)
		column.material_override = Hall.Props.plain(Color("12141d"),.3)
		column.position = Hall.WALL+Vector3(x,0,-.12+.16*k)
		hall.add_child(column)
		cup.transform = Transform3D(Basis(Vector3.UP,-.25).scaled(cup.scale),column.position+Vector3.UP*tall)
		cup.visible = true
	var star = winners.get(held) if held != acts.size()-1 or solo else null
	if star == null and not finalists.is_empty() and _mine(acts[-1]): star = finalists[0]
	if star == null: for i in winners: if winners[i] != null and i in mine: star = winners[i]
	if star == null: star = _person_on(_person({"id":OWN}),Hall.WALL,0.0)
	var cup = cups.get(held)
	if cup == null:
		cup = hall.prize if held == acts.size()-1 and is_instance_valid(hall.prize) else Trophy.make(Prizes.info(acts[held][0]).trophy,[],str(app.career.squad()[9].get("shirt",10)))
		if cup.get_parent() == null:
			cup.scale = Vector3.ONE*Hall.size_of(cup)
			hall.add_child(cup)
	cup.set_meta("held",true)
	cup.visible = true
	star.visible = true
	star.position = Hall.WALL+Vector3(0,0,.35)
	star.rotation.y = PI
	star.last_position = star.position
	star.last_yaw = PI
	winners["wall"] = star
	cups["wall"] = cup

func _photographers() -> void:
	var a = app
	if not winners.has("wall"): _trophies()
	var pick := func(i: int):
		if i == style and turn >= 1.0: return
		was = style
		style = i
		turn = 0.0
	for i in POSES.size():
		var b = a.button(POSES[i][1],0,func(): pick.call(i),96,420,72)
		b.position.y = 392+i*84
		b.focus_entered.connect(func(): pick.call(i))
		b.set_meta("choice",true)
		if i == 0:
			a.first = b
			b.grab_focus()
	var snap = a.button("Take the picture",0,_snap,96,420,80)
	snap.position.y = 822
	snap.strong = true
	snap.set_meta("choice",true)
	var on = a.button("Continue",0,advance,96,420,64)
	on.position.y = 914
	on.set_meta("choice",true)

func _at_the_wall(dt: float) -> void:
	var p = winners.get("wall")
	if p == null: return
	turn = minf(1.0,turn+dt*2.2)
	p.mirth = .85 if POSES[style][0] != "kiss" else .2
	p.animate(0.0,dt,false)
	Poses.prize(p,cups.wall,POSES[style][0],POSES[was][0],turn)

## One picture for the album, taken without buttons and words in front of it.
func _snap() -> void:
	hall.shoot()
	if not Sound.silent(): Sound._play(app,"click",1.0,-4.0,&"Crowd")
	shots += 1
	var a = app
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		if a.page != "gala": return
	var c = a.career
	var image: Image = stage.get_texture().get_image() if DisplayServer.get_name() != "headless" else null
	if image != null:
		# The player stands to the right of the buttons.
		var size := image.get_size()
		var wide := int(size.y*1.02)
		var left := clampi(int(size.x*.665)-wide/2,0,size.x-wide)
		image = image.get_region(Rect2i(left,0,wide,size.y))
		image.resize(816,800,Image.INTERPOLATE_LANCZOS)
	var mine := acts.filter(_mine)
	var award: String = Prizes.info(mine[-1][0]).name if mine.size() else ""
	var rows := Album.store(c,[{"image":image,"kind":"prize","weight":96,"who":OWN,"name":c.squad()[9].name,"club":c.club}],{"match":"%s %d"%[award,Prizes.year(season)]})
	photo = true
	if rows.size():
		if image != null: a.desk.keep("file:"+Album.path(c,rows[0].file),image.duplicate())
		Prizes.pictured(c,mine.map(func(act): return act[0]),season,rows[0].file)
		if solo: c._save()

# ---- in front of the picture ----

func _front(s) -> void:
	var now := _now()
	Style.fade(s,Rect2(0,860,1920,220),Style.blue("04070f00"),Style.blue("04070fe0"),true)
	match now.id:
		"open":
			var k := smoothstep(.6,1.6,clock)*(1.0-smoothstep(5.6,6.5,clock))
			Style.text(s,night.title.to_upper(),Rect2(96,740,1500,120),110,Color(GOLD,k),true)
			Style.text(s,"%s%d"%[night.city+"   •   " if night.city != "" else "",Prizes.year(season)],Rect2(100,856,1200,50),40,Color(WHITE,k))
		"act":
			var a := Prizes.info(acts[now.act][0])
			if shown and clock > now.at+.8 and winners.get(now.act) != null:
				var first := Prizes.winners(acts[now.act][1])
				var row: Dictionary = first[0]
				for r in first: if r.id == OWN: row = r
				_strap(s,row,a.name,Prizes.figures(a.id,row))
		"three":
			var order := _seats_order()
			var row: Dictionary = acts[-1][1][order[clampi(int(clock/2.7),0,order.size()-1)]]
			_strap(s,row,row.club,Prizes.figures(acts[-1][0],row))
		"name":
			if clock > .8:
				var row: Dictionary = Prizes.winners(acts[-1][1])[0]
				var k := smoothstep(.8,1.3,clock)
				Style.text(s,Prizes.label(row).to_upper(),Rect2(96,730-20*(1-k),1500,130),116,Color(WHITE,k),true)
				Style.text(s,"%s %d   •   %s"%[Prizes.info(acts[-1][0]).name,Prizes.year(season),_votes(row)],Rect2(100,856,1500,50),40,Color(GOLD,k))
		"hand":
			if clock > 5.6:
				var row: Dictionary = Prizes.winners(acts[-1][1])[0]
				Style.text(s,Prizes.label(row).to_upper(),Rect2(96,730,1500,130),116,WHITE,true)
				Style.text(s,"%s %d"%[Prizes.info(acts[-1][0]).name,Prizes.year(season)],Rect2(100,856,1500,50),40,GOLD)
		"speech":
			Style.slab(s,Rect2(62,552,1176,474),Color(NAVY,.86),Color(NAVY,.66),26)
			Style.text(s,"YOUR SPEECH",Rect2(100,568,700,56),48,GOLD,true)
		"wall":
			Style.fade(s,Rect2(0,0,900,1080),Style.blue("04070fd8"),Style.blue("04070f00"))
			Style.slab(s,Rect2(62,176,676,838),Color(NAVY,.84),Color(NAVY,.62),26)
			Style.text(s,"OVER HERE, PLEASE!",Rect2(96,196,760,76),66,WHITE,true)
			var mine := acts.filter(_mine).map(func(act): return Prizes.info(act[0]).name)
			Style.prose(s,"You have won: %s."%Prizes.Youth._list(mine),Rect2(98,276,600,96),26,GOLD,3)
			if shots > 0: Style.text(s,"%d picture%s in the album"%[shots,"" if shots == 1 else "s"],Rect2(540,838,420,44),26,Style.LIME)

func _votes(row: Dictionary) -> String:
	if not row.has("votes"): return row.club
	return "%d votes"%row.votes if acts[-1][0] == "ballon" else "%d%% of the votes"%row.votes

func _strap(s, row: Dictionary, line: String, more: String) -> void:
	Style.slab(s,Rect2(96,800,900,120),Color(NAVY,.92),Color(NAVY,.70),0,30)
	s.draw_rect(Rect2(96,800,8,120),GOLD)
	var x := 232
	if row.get("nation","") != "": Flag.paint(s,Rect2(128,834,78,52),row.nation)
	else: x = 136
	Style.text(s,Prizes.label(row).to_upper(),Rect2(x,812,740,58),52,WHITE,true)
	Style.text(s,line+"   •   "+more,Rect2(x+2,868,740,38),26,SOFT)

# ---- the screen on the stage ----

func _face(s, row: Dictionary, area: Rect2) -> void:
	Style.slab(s,area,Color("1b2547"),Color("0b1128"),area.size.x*.08)
	if row.get("coach",false) or row.get("club_prize",false):
		var at: int = app.Newsroom.locate(app.career,row.club)
		if at >= 0: app.home.paint_crest(s,at,Rect2(area.position+area.size*.16,area.size*.68))
		return
	var who: Dictionary = app.Newsroom.person(app.career,row.id)
	if not who.is_empty(): app.Face.paint(s,area,app.faces,who,app.news_ui.Pictures.colours(app,row.club).kit)

func _screen(s) -> void:
	Style.fade(s,Rect2(0,0,1280,720),hall.base.lightened(.10) if show_id != "ballon" else Color("10183a"),hall.base.darkened(.25) if show_id != "ballon" else Color("060a1a"),true)
	for i in 14:
		var x := fposmod(i*117.0+clock*9.0,1500.0)-110.0
		s.draw_line(Vector2(x,0),Vector2(x-190,720),Color(GOLD,.035+.02*(i%3)),18.0)
	var now := _now()
	match now.id:
		"open","close","speech":
			Style.text(s,night.title.to_upper(),Rect2(40,230,1200,170),150,GOLD,true,Style.CENTRE)
			Style.text(s,str(Prizes.year(season)),Rect2(40,390,1200,110),96,WHITE,true,Style.CENTRE)
		"act": _award(s,acts[now.act][0],acts[now.act][1],clock >= now.at)
		"list": _countdown(s)
		"wall": pass
		_: _rays(s,.26 if now.id in ["name","hand"] else .10)

func _award(s, id: String, rows: Array, out: bool) -> void:
	var a := Prizes.info(id)
	match a.rule:
		"goal":
			Style.text(s,a.name.to_upper(),Rect2(40,24,1200,70),62,GOLD,true,Style.CENTRE)
			for i in mini(3,rows.size()):
				var g: Dictionary = rows[i]
				var won := out and i == 0
				var x := 50+i*400
				Style.slab(s,Rect2(x,120,380,540),Color(GOLD,.30) if won else Color("ffffff14"),Color(GOLD,.06) if won else Color("ffffff08"),20)
				if won: Style.frame(s,Rect2(x,120,380,540),GOLD,4,20)
				if g.get("photo","") != "": app.news_ui.Pictures.paint(app,s,app.news_ui.Pictures.from_file(app.career,g.photo),Rect2(x+14,134,352,250))
				else: _face(s,g,Rect2(x+65,134,250,250))
				Style.text(s,g.name.to_upper(),Rect2(x+16,400,348,56),44,WHITE,true,Style.CENTRE)
				Style.text(s,g.club,Rect2(x+16,452,348,36),26,SOFT,false,Style.CENTRE)
				Style.prose(s,g.what.left(1).to_upper()+g.what.substr(1)+(" against %s"%g.against if g.get("against","") != "" else "")+".",Rect2(x+24,500,332,130),27,WHITE,4)
		"eleven":
			Style.text(s,a.name.to_upper(),Rect2(40,12,1200,64),56,GOLD,true,Style.CENTRE)
			paint_team(s,Rect2(60,84,1160,624),rows,clampi(int((clock-1.0)*2.2),0,11),_face)
		_:
			Style.text(s,a.name.to_upper(),Rect2(40,24,1200,70),62,GOLD,true,Style.CENTRE)
			if out:
				var first := Prizes.winners(rows)
				if first.size() > 1:
					# They share it.
					var many := mini(3,first.size())
					for i in many:
						var x := 640-many*200+i*400
						_face(s,first[i],Rect2(x+50,130,300,300))
						Style.text(s,first[i].name.to_upper(),Rect2(x+10,446,380,60),48,WHITE,true,Style.CENTRE)
						Style.text(s,first[i].club,Rect2(x+10,500,380,38),28,SOFT,false,Style.CENTRE)
					Style.text(s,Prizes.figures(id,first[0]),Rect2(40,570,1200,60),46,GOLD,false,Style.CENTRE)
					return
				_face(s,first[0],Rect2(70,140,460,460))
				var name: String = first[0].name if not first[0].get("coach",false) or first[0].id == OWN else first[0].club
				Style.text(s,name.to_upper(),Rect2(570,220,670,110),92,WHITE,true)
				Style.text(s,first[0].club if name != first[0].club else "The manager" if first[0].get("coach",false) else "Club of the year",Rect2(574,326,660,54),42,SOFT)
				if not first[0].get("coach",false) and not first[0].get("club_prize",false): Style.prose(s,Prizes.figures(id,first[0]),Rect2(574,392,660,120),40,GOLD,2)
				return
			# The nominees, in the order of the alphabet.
			var list := rows.slice(0,5)
			list.sort_custom(func(x,y): return x.name+x.club < y.name+y.club)
			var wide := 245
			for i in list.size():
				var x := 640-list.size()*wide/2+i*wide+8
				_face(s,list[i],Rect2(x,190,230,230))
				Style.text(s,(list[i].name if not list[i].get("coach",false) else Style.brief(list[i].club)).to_upper(),Rect2(x-4,432,238,50),36,WHITE,true,Style.CENTRE)
				Style.text(s,"The manager" if list[i].get("coach",false) else "" if list[i].get("club_prize",false) else list[i].club,Rect2(x,478,230,34),22,SOFT,false,Style.CENTRE)

## Slow rays, a background for people.
func _rays(s, strong: float) -> void:
	var middle := Vector2(640,330)
	for i in 18:
		var a := i*TAU/18+clock*.10
		s.draw_colored_polygon(PackedVector2Array([middle,middle+Vector2.from_angle(a)*1100,middle+Vector2.from_angle(a+.16)*1100]),Color(GOLD,strong*(.45+.35*(i%2))))
	Style.text(s,Prizes.info(acts[-1][0]).name.to_upper(),Rect2(40,20,1200,130),112,Color(GOLD,.9),true,Style.CENTRE)
	Style.text(s,str(Prizes.year(season)),Rect2(40,128,1200,70),58,Color(WHITE,.8),true,Style.CENTRE)

const SPOTS := {"GK":Vector2(.5,.90),"RB":Vector2(.84,.70),"CB":Vector2(.37,.74),"LB":Vector2(.16,.70),"CM":Vector2(.24,.46),"DM":Vector2(.5,.54),"AM":Vector2(.76,.46),"RW":Vector2(.82,.20),"ST":Vector2(.5,.13),"LW":Vector2(.18,.20)}

## Eleven faces on a pitch. ui/awards.gd uses it as well.
static func paint_team(s, area: Rect2, team: Array, count: int, face: Callable) -> void:
	Style.slab(s,area,Color("14402c"),Color("0b2a1d"),20)
	for k in 6: if k%2 == 0: s.draw_rect(Rect2(area.position+Vector2(0,area.size.y*k/6.0),Vector2(area.size.x,area.size.y/6.0)),Color("ffffff08"))
	s.draw_line(area.position+Vector2(20,area.size.y*.03),area.position+Vector2(area.size.x-20,area.size.y*.03),Color("ffffff40"),2)
	s.draw_arc(area.position+Vector2(area.size.x*.5,area.size.y*.03),area.size.y*.13,0,PI,32,Color("ffffff40"),2)
	var second := false
	var tall := area.size.y*.155
	for i in mini(count,team.size()):
		var row: Dictionary = team[i]
		var at: Vector2 = SPOTS.get(row.get("place",""),Vector2(.5,.5))
		if row.get("place","") == "CB":
			if second: at.x = 1.0-at.x
			second = true
		var spot := area.position+at*area.size
		face.call(s,row,Rect2(spot-Vector2(tall*.5,tall*.62),Vector2(tall,tall)))
		var ink: Color = Style.LIME if row.id == OWN else WHITE
		Style.person(s,row.name.to_upper(),Rect2(spot.x-area.size.x*.12,spot.y+tall*.38,area.size.x*.24,tall*.32),int(tall*.27),ink,true,Style.CENTRE)

func _countdown(s) -> void:
	var list: Array = acts[-1][1]
	if clock < 6.4:
		# Twenty names on two pages.
		var from := 20 if clock < 3.2 else 10
		Style.text(s,"%d – %d"%[from+10,from+1],Rect2(40,20,1200,64),56,GOLD,true,Style.CENTRE)
		for i in 10:
			var place := from+10-i
			if place > list.size() or fmod(clock,3.2)*5.5 < i: continue
			var row: Dictionary = list[place-1]
			var box := Rect2(50+(i%2)*600,100+(i/2)*118,580,106)
			var mine: bool = row.id == OWN
			Style.slab(s,box,Color(Style.LIME,.35) if mine else Color("ffffff16"),Color("ffffff08"),14)
			Style.text(s,place,Rect2(box.position+Vector2(8,0),Vector2(84,106)),60,GOLD,true,Style.CENTRE)
			_face(s,row,Rect2(box.position+Vector2(98,8),Vector2(90,90)))
			Style.person(s,row.name.to_upper(),Rect2(box.position+Vector2(204,14),Vector2(366,48)),38,WHITE,true)
			Style.text(s,row.club,Rect2(box.position+Vector2(205,58),Vector2(366,34)),25,SOFT)
		return
	# Ten to four, one after another.
	var place := clampi(10-int((clock-6.4)/.93),4,10)
	if place > list.size(): return
	var row: Dictionary = list[place-1]
	Style.text(s,place,Rect2(50,190,320,320),300,GOLD,true,Style.CENTRE)
	_face(s,row,Rect2(390,150,380,380))
	Style.text(s,row.name.to_upper(),Rect2(800,220,460,100),76,Style.LIME if row.id == OWN else WHITE,true)
	Style.text(s,row.club,Rect2(804,316,450,50),38,SOFT)
	Style.text(s,Prizes.figures("ballon",row),Rect2(804,370,450,46),30,GOLD)

# ---- the wall for the photographs ----

func _wallpaper(s) -> void:
	var tone: Color = hall.base.lightened(.16) if show_id != "ballon" else Color("16305c")
	s.draw_rect(Rect2(0,0,2496,1404),tone)
	var name: String = (Prizes.brief(acts[0][0]) if solo else night.title).to_upper()
	for row in 11:
		for i in 9:
			var at := Vector2(i*330-(150 if row%2 else 0),row*142+18)
			if (i+row)%2 == 0:
				Style.icon(s,"trophy",at+Vector2(120,44),64,Color(GOLD,.85))
				Style.text(s,"FOOTBALL EMPIRE",Rect2(at.x+10,at.y+82,220,28),22,Color(WHITE,.85),true,Style.CENTRE)
			else:
				Style.text(s,name,Rect2(at.x-20,at.y+22,280,46),34,Color(WHITE,.92),true,Style.CENTRE)
				Style.text(s,str(Prizes.year(season)),Rect2(at.x-20,at.y+62,280,40),32,Color(GOLD,.95),true,Style.CENTRE)
