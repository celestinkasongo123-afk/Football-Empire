extends RefCounted
## The night of the great prizes, on a stage. A host reads out the winners, thirty
## names are counted down, three stand in the light, and one of them goes home with
## the ball. If that is the player, a few words are expected.

const Style = preload("res://ui/style.gd")
const Flag = preload("res://ui/flag.gd")
const Hall = preload("res://world/gala.gd")
const Awards = preload("res://career/awards.gd")
const Life = preload("res://career/life.gd")
const Box = preload("res://game/commentary.gd")
const Sound = preload("res://game/audio.gd")
const Athlete = preload("res://world/athlete.gd")
const Poses = preload("res://ui/poses.gd")
const WHITE = Style.WHITE
const SOFT = Style.SOFT
const GOLD = Style.GOLD
const NAVY = Style.NAVY
# Step, seconds, line of the host, seconds until the result is shown.
const STEPS := [["open",7.0,"gala.open",0.0],["keeper",8.0,"gala.keeper",3.6],["shoe",7.5,"gala.shoe",3.4],["goal",9.5,"gala.goal",5.6],["team",8.0,"gala.team",1.2],
	["list",13.0,"gala.list",0.0],["three",9.0,"gala.three",0.0],["envelope",7.4,"gala.envelope",0.0],["winner",9.0,"",0.0],["speech",0.0,"gala.speech",0.0],["close",4.0,"gala.close",0.0]]
const WORDS := [["Thank you to everybody who ran for me, passed to me and shouted at me. This belongs to all of you.",{"mates":5.0,"fans":3.0,"trust":3}],
	["I told you when I was sixteen. Some of you laughed. I remember who.",{"fans":4.0,"press":5.0,"mates":-1.5}],
	["Next year somebody else will stand here. Unless I work harder than all of them. So good night, I have training tomorrow.",{"press":4.0,"fans":2.5,"trust":2}]]
var app
var hall
var stage: SubViewport
var board: SubViewport
var canvas: Control
var overlay: Control
var night := {}
var step := 0
var clock := 0.0
var spoken := false
var shown := false
var host
var stars := []		# the three on the stage, best last
var hero := -1		# which of them has won
var raised := false
var said := -1

func open(a) -> void:
	app = a
	var c = a.career
	night = Awards.edition(c,c.season-1)
	if night.is_empty():
		a.awards_ui.show(a,"Gala")
		return
	step = 0
	clock = 0.0
	said = -1
	raised = false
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
	hall.build(board.get_texture())
	host = _guest({"id":4711,"name":"Host","number":1,"age":54,"position":"CB","skin":1,"hair":0,"height_cm":183,"weight_kg":80},Hall.DESK,.42)
	stars = []
	for i in 3:
		var row: Dictionary = night.ball[2-i]
		stars.append(_guest(_person(c,row),Vector3(-1.35+i*1.35,0,.55),(1-i)*.16))
	# Nobody can tell from the places who has won.
	var order := [0,1,2]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([night.season,night.ball[0].name])
	for i in 2:
		var j := rng.randi_range(i,2)
		var swap = order[i]
		order[i] = order[j]
		order[j] = swap
	for i in 3:
		stars[i].position = Vector3(-1.35+order[i]*1.35,0,.55)
		stars[i].visible = false
	hero = 2
	# Every face of the evening is drawn while the camera is still outside.
	for rows in [night.keeper,night.shoe,night.goal,night.team,night.ball]:
		for row in rows:
			var who: Dictionary = a.Newsroom.person(c,row.id)
			if not who.is_empty(): a.faces.portrait(who,a.news_ui.Pictures.colours(a,row.club).kit)
	overlay = a.paint(0,0,1920,1080,_front)
	a.home.footer(a,"",false,[["A","Next"],["B","Skip to the results"]],1016)
	var next = a.button("",0,advance,0,1,1)
	next.modulate.a = 0.0
	a.first = next
	next.grab_focus()
	_begin()
	tick(a,0.0)

class Panel_ extends Control:
	var job: Callable
	func _process(_dt: float) -> void: queue_redraw()
	func _draw() -> void: job.call(self)

## A guest of the evening in a dark suit.
func _guest(person: Dictionary, at: Vector3, yaw: float):
	var p = Athlete.new()
	hall.add_child(p)
	p.cinematic = true
	p.setup(0,int(person.get("number",10)),int(person.skin) if person.has("skin") else -1,int(person.get("hair",0)) if person.has("skin") else -1,-1,person.merged({"kit":Hall.suit([Color("14151b"),Color("12182c"),Color("1a1a1e")][int(person.get("id",0))%3])},true),false)
	p.position = at
	p.basis = Basis.looking_at(Vector3.BACK).rotated(Vector3.UP,yaw)
	p.last_position = at
	return p

func _person(c, row: Dictionary) -> Dictionary:
	var who: Dictionary = app.Newsroom.person(c,row.id)
	if who.is_empty(): who = {"id":row.id,"name":row.name,"nation":row.nation,"position":row.position,"number":9,"age":28}
	return who.duplicate(true)

# ---- the course of the evening ----

func _begin() -> void:
	clock = 0.0
	spoken = false
	shown = false
	var id: String = STEPS[step][0]
	if id == "three": for p in stars: p.visible = true
	if id == "speech":
		if night.ball[0].id != 10 or app.career.mode != "player":
			step += 1
			_begin()
			return
		_answers()

func advance() -> void:
	if STEPS[step][0] == "speech" and said < 0: return
	# A result that is not on the screen yet comes first.
	var wait: float = STEPS[step][3]
	if wait > 0 and clock < wait:
		clock = wait
		return
	if step+1 >= STEPS.size():
		finish(app)
		return
	step += 1
	_begin()

func finish(a) -> void:
	var c = a.career
	Box.hush(a)
	Awards.close(c,night.season)
	c._save()
	a.awards_ui.show(a,"Gala")

func tick(a, dt: float) -> void:
	clock += dt
	var now: Array = STEPS[step]
	hall.tick(dt)
	if not spoken and clock > .5:
		spoken = true
		_speak(a,now)
	if now[3] > 0 and not shown and clock >= now[3]:
		shown = true
		_clap(a,-8.0)
	if now[0] == "winner" and not raised:
		raised = true
		var row: Dictionary = night.ball[0]
		if Box.recite(a,"gala.winner",row.name) <= 0.0: Box.recite(a,"gala.winner.plain")
		_clap(a,-1.0)
		for p in hall.paper: p.emitting = true
	if now[1] > 0 and clock >= now[1]:
		advance()
		if a.page != "gala": return
		now = STEPS[step]
	_people(dt)
	_look(now[0])
	overlay.queue_redraw()

func _speak(a, now: Array) -> void:
	if now[2] == "": return
	var who: String = {"keeper":night.keeper[0].name if night.keeper.size() else "","shoe":night.shoe[0].name if night.shoe.size() else ""}.get(now[0],"")
	Box.recite(a,now[2],who)
	if now[0] == "goal": a.get_tree().create_timer(now[3]-.4).timeout.connect(func(): if a.page == "gala" and STEPS[step][0] == "goal" and night.goal.size(): Box.recite(a,"gala.goal.win",night.goal[0].name))

func _clap(a, volume: float) -> void:
	if Sound.silent(): return
	Sound._play(a,"clap",randf_range(.96,1.04),volume,&"Crowd")
	if volume > -3: Sound._play(a,"swell",1.0,-9.0,&"Crowd")

func _people(dt: float) -> void:
	var id: String = STEPS[step][0]
	host.mirth = .25
	host.animate(0.0,dt,false)
	for i in stars.size():
		var p = stars[i]
		if not p.visible: continue
		var won: bool = i == hero and raised
		if won:
			var up := smoothstep(1.3,2.0,clock) if id == "winner" else 1.0 if id == "winner" else 0.0
			var goal := Vector3(1.30,0,1.15)
			p.position = p.position.move_toward(goal,dt*1.5) if p.position.distance_to(goal) > .02 else goal
			p.basis = Basis.looking_at(Vector3.BACK).rotated(Vector3.UP,.10)
			p.hoist = -1.0
			p.mirth = 1.0
			p.animate(0.0,dt,false)
			# Both palms at the sides of the ball, first before the chest, then high up.
			for k in 2: p._aim(k,Vector3(.055,-.215,-.145).lerp(Vector3(.030,.262,-.075),up),Vector3(-.130,.045,-.225).lerp(Vector3(-.085,.250,-.050),up),1.0)
			p._finish(0.0)
			var palms: Vector3 = (Poses.hand(p,0)+Poses.hand(p,1))*.5
			hall.prize.scale = Vector3.ONE*1.22
			hall.prize.position = palms-Vector3.UP*.232*1.22+Vector3(0,.01,.02)
		else:
			p.hoist = -1.0
			p.mirth = .15 if not raised else .5
			p.animate(0.0,dt,false)
			if raised and id in ["winner","speech"]:
				# The others clap.
				var beat := .055*absf(sin(hall.clock*8.5+i))
				# They make room and leave the front to the winner.
				var place := Vector3(-1.75 if i == (hero+1)%3 else -.62,0,.30)
				p.position = p.position.move_toward(place,dt*.7)
				for k in 2: p._aim(k,Vector3(.075,-.215,-.14),Vector3(-.135+beat,.085,-.205),1.0)
				p._finish(0.0)

func _look(id: String) -> void:
	var view: Camera3D = hall.view
	var t := clock
	match id:
		"open":
			var k := smoothstep(0.0,7.0,t)
			view.fov = 42
			view.position = Vector3(lerpf(-6.5,1.5,k),lerpf(5.2,2.7,k),lerpf(19.5,11.5,k))
			view.look_at(Vector3(0,2.6,-3))
		"keeper","shoe","goal","team":
			var wait: float = STEPS[step][3]
			if t < minf(2.4,wait):
				# The host speaks.
				view.fov = 27
				view.position = Hall.DESK+Vector3(1.0+t*.05,1.72,4.3)
				view.look_at(Hall.DESK+Vector3(.42,1.50,0))
			else:
				view.fov = 34
				view.position = Vector3(lerpf(-.8,.5,smoothstep(2.0,8.0,t)),2.75,6.9-.05*t)
				view.look_at(Vector3(0,3.45,-4.6))
		"list":
			view.fov = 31
			view.position = Vector3(sin(t*.18)*.6,2.9,6.6-.10*t)
			view.look_at(Vector3(0,3.5,-4.6))
		"three":
			var i := clampi(int(t/3.0),0,2)
			var order := range(3)
			order.sort_custom(func(x,y): return stars[x].position.x < stars[y].position.x)
			var p = stars[order[i]]
			view.fov = 25
			view.position = p.position+Vector3(lerpf(.35,-.05,fmod(t,3.0)/3.0),1.62,3.0)
			view.look_at(p.position+Vector3(0,1.50,0))
		"envelope":
			if t < 3.2:
				view.fov = 25
				view.position = Hall.DESK+Vector3(.9,1.66,3.9)
				view.look_at(Hall.DESK+Vector3(.30,1.48,0))
			elif t < 5.4:
				view.fov = 30
				view.position = Vector3(2.0-(t-3.2)*.25,1.75,4.6)
				view.look_at(Vector3(.3,1.35,.5))
			else:
				view.fov = 24-(t-5.4)*2.2
				view.position = Hall.PLINTH+Vector3(-.9+(t-5.4)*.2,1.62,2.1)
				view.look_at(Hall.PLINTH+Vector3(0,1.27,0))
		"winner":
			if t < 1.5:
				var p = stars[hero]
				view.fov = 26
				view.position = p.position+Vector3(-.3,1.62,2.9)
				view.look_at(p.position+Vector3(0,1.52,0))
			elif t < 5.0:
				var k := smoothstep(1.5,5.0,t)
				view.fov = 34
				view.position = Vector3(1.55+lerpf(-1.5,.4,k),lerpf(1.1,1.5,k),lerpf(5.0,4.3,k))
				view.look_at(Vector3(1.45,1.62,1.1))
			else:
				var k := smoothstep(5.0,9.5,t)
				view.fov = 40
				view.position = Vector3(lerpf(3.0,-1.5,k),lerpf(2.2,3.8,k),lerpf(8.0,13.0,k))
				view.look_at(Vector3(.6,2.3,-1.5))
		"speech":
			view.fov = 24
			view.position = Vector3(1.05,1.62,4.6)
			view.look_at(Vector3(.86,1.40,1.1))
		"close":
			view.fov = 42
			view.position = Vector3(2.5+t*.3,3.4+t*.25,13.0+t*.8)
			view.look_at(Vector3(0,2.4,-3))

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
		if i == 0:
			a.first = b
			b.grab_focus()

func _say(i: int) -> void:
	if said >= 0: return
	said = i
	var c = app.career
	Life.of(c)[Life.TONES[i]] += 1
	Life.shift(c,WORDS[i][1].duplicate(),"The speech at the gala")
	_clap(app,-4.0)
	for node in app.canvas.get_children(): if node.has_meta("speech"): node.queue_free()
	app.first = null
	step += 1
	_begin()
	for node in app.canvas.get_children():
		if node is Button and not node.is_queued_for_deletion():
			app.first = node
			node.grab_focus()

# ---- in front of the picture ----

func _front(s) -> void:
	var id: String = STEPS[step][0]
	Style.fade(s,Rect2(0,860,1920,220),Style.blue("04070f00"),Style.blue("04070fe0"),true)
	if id == "open":
		var k := smoothstep(.6,1.6,clock)*(1.0-smoothstep(6.0,6.9,clock))
		Style.text(s,Awards.BALL.to_upper(),Rect2(96,740,1200,120),120,Color(GOLD,k),true)
		Style.text(s,"%s   •   %d"%[night.city,Awards.year(night.season)],Rect2(100,856,1200,50),40,Color(WHITE,k))
	elif id == "three" and stars.size() == 3:
		var order := range(3)
		order.sort_custom(func(x,y): return stars[x].position.x < stars[y].position.x)
		_strap(s,night.ball[2-order[clampi(int(clock/3.0),0,2)]])
	elif id == "winner" and clock > .9:
		var row: Dictionary = night.ball[0]
		var k := smoothstep(.9,1.4,clock)
		Style.text(s,row.name.to_upper(),Rect2(96,730-20*(1-k),1500,130),116,Color(WHITE,k),true)
		Style.text(s,"%s %d   •   %d votes"%[Awards.BALL,Awards.year(night.season),row.votes],Rect2(100,856,1500,50),40,Color(GOLD,k))
	elif id == "speech": Style.text(s,"YOUR SPEECH",Rect2(100,574,700,56),48,GOLD,true)

func _strap(s, row: Dictionary) -> void:
	Style.slab(s,Rect2(96,800,760,120),Color(NAVY,.92),Color(NAVY,.70),0,30)
	s.draw_rect(Rect2(96,800,8,120),GOLD)
	Flag.paint(s,Rect2(128,834,78,52),row.nation)
	Style.text(s,row.name.to_upper(),Rect2(232,812,600,58),52,WHITE,true)
	Style.text(s,"%s   •   %s"%[row.club,figures(row)],Rect2(234,868,600,38),26,SOFT)

static func figures(row: Dictionary) -> String:
	return "%d clean sheets"%row.clean if row.position == "GK" else "%d goals, %d assists"%[row.goals,row.assists]

# ---- the screen on the stage ----

func _face(s, row: Dictionary, area: Rect2) -> void:
	var who: Dictionary = app.Newsroom.person(app.career,row.id)
	Style.slab(s,area,Color("1b2547"),Color("0b1128"),area.size.x*.08)
	if not who.is_empty(): app.Face.paint(s,area,app.faces,who,app.news_ui.Pictures.colours(app,row.club).kit)

func _screen(s) -> void:
	Style.fade(s,Rect2(0,0,1280,720),Color("10183a"),Color("060a1a"),true)
	for i in 14:
		var x := fposmod(i*117.0+clock*9.0,1500.0)-110.0
		s.draw_line(Vector2(x,0),Vector2(x-190,720),Color(GOLD,.035+.02*(i%3)),18.0)
	var id: String = STEPS[step][0]
	var out: bool = clock >= STEPS[step][3]
	match id:
		"open","close":
			Style.text(s,Awards.BALL.to_upper(),Rect2(40,230,1200,170),150,GOLD,true,Style.CENTRE)
			Style.text(s,str(Awards.year(night.season)),Rect2(40,390,1200,110),96,WHITE,true,Style.CENTRE)
		"keeper": _five(s,"GOALKEEPER OF THE YEAR",night.keeper,out,func(r): return "%d clean sheets"%r.clean)
		"shoe": _five(s,"GOLDEN SHOE",night.shoe,out,func(r): return "%d goals   •   %s points"%[r.goals,str(snappedf(r.points,.5)).trim_suffix(".0")])
		"goal":
			Style.text(s,"GOAL OF THE YEAR",Rect2(40,24,1200,70),62,GOLD,true,Style.CENTRE)
			for i in night.goal.size():
				var g: Dictionary = night.goal[i]
				var won: bool = out and i == 0
				var x: int = 50+i*400
				Style.slab(s,Rect2(x,120,380,540),Color(GOLD,.30) if won else Color("ffffff14"),Color(GOLD,.06) if won else Color("ffffff08"),20)
				if won: Style.frame(s,Rect2(x,120,380,540),GOLD,4,20)
				if g.get("photo","") != "":
					var view: Dictionary = app.news_ui.Pictures.from_file(app.career,g.photo)
					app.news_ui.Pictures.paint(app,s,view,Rect2(x+14,134,352,250))
				else: _face(s,g,Rect2(x+65,134,250,250))
				Style.text(s,g.name.to_upper(),Rect2(x+16,400,348,56),44,WHITE,true,Style.CENTRE)
				Style.text(s,g.club,Rect2(x+16,452,348,36),26,SOFT,false,Style.CENTRE)
				Style.prose(s,g.what.left(1).to_upper()+g.what.substr(1)+(" against %s"%g.against if g.get("against","") != "" else "")+".",Rect2(x+24,500,332,130),27,WHITE,4)
		"team": _eleven(s)
		"list": _countdown(s)
		"three","envelope": _rays(s,.10)
		"winner","speech":
			_rays(s,.26)

## Slow golden rays, a background for people.
func _rays(s, strong: float) -> void:
	var middle := Vector2(640,330)
	for i in 18:
		var a := i*TAU/18+clock*.10
		s.draw_colored_polygon(PackedVector2Array([middle,middle+Vector2.from_angle(a)*1100,middle+Vector2.from_angle(a+.16)*1100]),Color(GOLD,strong*(.45+.35*(i%2))))
	Style.text(s,Awards.BALL.to_upper(),Rect2(40,20,1200,130),112,Color(GOLD,.9),true,Style.CENTRE)
	Style.text(s,str(Awards.year(night.season)),Rect2(40,128,1200,70),58,Color(WHITE,.8),true,Style.CENTRE)

func _five(s, title: String, rows: Array, out: bool, words: Callable) -> void:
	Style.text(s,title,Rect2(40,24,1200,70),62,GOLD,true,Style.CENTRE)
	if rows.is_empty(): return
	if out:
		_face(s,rows[0],Rect2(70,140,460,460))
		Style.text(s,rows[0].name.to_upper(),Rect2(570,230,670,110),92,WHITE,true)
		Style.text(s,rows[0].club,Rect2(574,334,660,54),42,SOFT)
		Style.text(s,words.call(rows[0]),Rect2(574,398,660,54),42,GOLD)
		return
	# The nominees, in the order of the alphabet.
	var list := rows.duplicate()
	list.sort_custom(func(x,y): return x.name < y.name)
	for i in list.size():
		var x := 34+i*245
		_face(s,list[i],Rect2(x,190,230,230))
		Style.text(s,list[i].name.to_upper(),Rect2(x-4,432,238,50),36,WHITE,true,Style.CENTRE)
		Style.text(s,list[i].club,Rect2(x,478,230,34),22,SOFT,false,Style.CENTRE)

const SPOTS := {"GK":Vector2(.5,.90),"RB":Vector2(.84,.70),"CB":Vector2(.37,.74),"LB":Vector2(.16,.70),"CM":Vector2(.24,.46),"DM":Vector2(.5,.54),"AM":Vector2(.76,.46),"RW":Vector2(.82,.20),"ST":Vector2(.5,.13),"LW":Vector2(.18,.20)}

func _eleven(s) -> void:
	Style.text(s,"TEAM OF THE YEAR",Rect2(40,12,1200,64),56,GOLD,true,Style.CENTRE)
	paint_team(s,Rect2(60,84,1160,624),night.team,clampi(int((clock-1.0)*2.2),0,11),_face)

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
		var at: Vector2 = SPOTS.get(row.place,Vector2(.5,.5))
		if row.place == "CB":
			if second: at.x = 1.0-at.x
			second = true
		var spot := area.position+at*area.size
		face.call(s,row,Rect2(spot-Vector2(tall*.5,tall*.62),Vector2(tall,tall)))
		var ink: Color = Style.LIME if row.id == 10 else WHITE
		Style.text(s,row.name.to_upper(),Rect2(spot.x-area.size.x*.12,spot.y+tall*.38,area.size.x*.24,tall*.32),int(tall*.27),ink,true,Style.CENTRE)

func _countdown(s) -> void:
	var list: Array = night.ball
	if clock < 6.4:
		# Twenty names on two pages.
		var from := 20 if clock < 3.2 else 10
		Style.text(s,"%d – %d"%[from+10,from+1],Rect2(40,20,1200,64),56,GOLD,true,Style.CENTRE)
		for i in 10:
			var place := from+10-i
			if place > list.size() or fmod(clock,3.2)*5.5 < i: continue
			var row: Dictionary = list[place-1]
			var box := Rect2(50+(i%2)*600,100+(i/2)*118,580,106)
			var mine: bool = row.id == 10
			Style.slab(s,box,Color(Style.LIME,.35) if mine else Color("ffffff16"),Color("ffffff08"),14)
			Style.text(s,place,Rect2(box.position+Vector2(8,0),Vector2(84,106)),60,GOLD,true,Style.CENTRE)
			_face(s,row,Rect2(box.position+Vector2(98,8),Vector2(90,90)))
			Style.text(s,row.name.to_upper(),Rect2(box.position+Vector2(204,14),Vector2(366,48)),38,WHITE,true)
			Style.text(s,row.club,Rect2(box.position+Vector2(205,58),Vector2(366,34)),25,SOFT)
		return
	# Ten to four, one after another.
	var place := clampi(10-int((clock-6.4)/.93),4,10)
	if place > list.size(): return
	var row: Dictionary = list[place-1]
	Style.text(s,place,Rect2(50,190,320,320),300,GOLD,true,Style.CENTRE)
	_face(s,row,Rect2(390,150,380,380))
	Style.text(s,row.name.to_upper(),Rect2(800,220,460,100),76,Style.LIME if row.id == 10 else WHITE,true)
	Style.text(s,row.club,Rect2(804,316,450,50),38,SOFT)
	Style.text(s,figures(row),Rect2(804,370,450,46),34,GOLD)
