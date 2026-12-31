extends RefCounted
## Before the titles: both teams come out of the tunnel, line up and the camera
## passes along the faces. Any button moves on. Nothing here touches the match,
## the players take their kick-off places afterwards.

const Style = preload("res://ui/style.gd")
const Rivals = preload("res://career/rivals.gd")
const Emblem = preload("res://ui/emblem.gd")
const SPEED := 1.42
const MIDDLE := 1.86	# where each row begins, beside the officials
# Seconds at which each of the three shots begins, and the end.
const CUTS := [0.0,4.6,9.0,15.4]
var clock := 0.0
var shot := -1
var order := [[],[]]
var card: Control
var hero := -1
var places := []	# where everyone stood before the scene

func open(a) -> void:
	var g = a.game
	a.clear("walkout")
	g.process_mode = Node.PROCESS_MODE_DISABLED
	g.cursor.visible = false
	g.spot_ring.visible = false
	g.ball.visible = false
	if places.is_empty(): places = g.players.map(func(p): return p.transform)
	clock = 0.0
	shot = -1
	hero = 9 if g.mode=="player" else _best(g,0)
	for t in 2:
		order[t] = range(t*11,t*11+11)
		# The keeper follows the first man out. A player career puts you up front.
		var lead: int = hero if t==0 else _best(g,1)
		order[t].erase(lead)
		order[t].push_front(lead)
	var stadium = g.get_child(0)
	if a.story.get("heat",0)>=2 or a.story.get("stakes","")=="final": stadium.tifo(1.0)
	card = a.paint(0,0,1920,1080,_titles.bind(a))
	a.home.footer(a,"",false,[["A","Skip"]],1006)
	g.box.intro()
	tick(a,0.0)

static func _best(g, team: int) -> int:
	var pick := team*11+9
	for i in range(team*11+1,team*11+11):
		if float(g.lineup[i].get("rating",0) if g.lineup.size()==22 else 0) > float(g.lineup[pick].get("rating",0) if g.lineup.size()==22 else 0): pick = i
	return pick

func tick(a, dt: float) -> void:
	clock += dt
	var g = a.game
	if clock>=CUTS[3]:
		finish(a)
		return
	var now := 2 if clock>=CUTS[2] else 1 if clock>=CUTS[1] else 0
	var fresh := now!=shot
	if fresh:
		shot = now
		card.queue_redraw()
	var t: float = clock-CUTS[shot]
	var step := .016 if fresh else dt
	for team in 2:
		for n in 11:
			var i: int = order[team][n]
			var p = g.players[i]
			var side := -1.0 if team==0 else 1.0
			var pace := SPEED
			var at: Vector3
			var look := Vector3.BACK
			if shot<2:
				# Two files from the tunnel towards the centre circle.
				var head := -38.9 if shot==0 else -29.5
				at = Vector3(side*(1.05+.10*sin(i*2.4)),0,head-n*1.32-.18*sin(i*1.7)+SPEED*t)
			else:
				# Shoulder to shoulder, facing the main stand.
				at = Vector3(side*(MIDDLE+n*.92),0,-8.0-.05*sin(i*3.1))
				look = Vector3.FORWARD
				pace = 0.0
			if fresh:
				p.event = ""
				p.position = at-look*SPEED*step*signf(pace)
				p.basis = Basis.looking_at(look)
				p.last_position = p.position
				p.last_yaw = p.rotation.y
				p.gait_speed = pace
				p.locomotion(false,false)
				p.watch = 0.0
				if shot==0: p.phase = fposmod(i*1.37,TAU)
			p.position = at
			p.animate(pace,step,false)
	# The referee leads them out with the assistants, and stands in the middle later.
	for k in 3:
		var aside: float = [0.0,-.88,.88][k]
		if shot<2:
			var from := Vector3(aside*.8,0,(-38.9 if shot==0 else -29.5)+(2.05 if k==0 else 1.55)+SPEED*t)
			g.officials.stand(k,from,from+Vector3.BACK,SPEED,step,fresh)
		else: g.officials.stand(k,Vector3(aside,0,-8.0),Vector3(aside,0,-20),0.0,step,fresh)
	var view: Camera3D = g.view
	var ease := smoothstep(0.0,1.0,t/(CUTS[shot+1]-CUTS[shot]))
	match shot:
		0:
			view.position = Vector3(lerpf(2.7,1.9,ease),1.34,lerpf(-28.2,-26.4,ease))
			view.fov = lerpf(31,27,ease)
			view.look_at(Vector3(0,1.42,-38))
		1:
			# Low and close beside the files, with the stand rising behind them.
			view.position = Vector3(lerpf(6.4,5.2,ease),.95,lerpf(-23.6,-20.0,ease))
			view.fov = 44
			view.look_at(Vector3(-1.2,2.35,-31.0+SPEED*t))
		2:
			var x := lerpf(-10.6,10.2,ease)
			view.position = Vector3(x,1.58,-12.1)
			view.fov = 33
			view.look_at(Vector3(x+.55,1.46,-8))
	if shot==2: card.queue_redraw()

func finish(a) -> void:
	var g = a.game
	g.ball.visible = true
	for i in 22:
		g.players[i].event = ""
	a.matchday.preview(a)

## Back to the kick-off places, once the titles are gone.
func restore(a) -> void:
	for i in places.size():
		var p = a.game.players[i]
		p.transform = places[i]
		p.last_position = p.position
		p.last_yaw = p.rotation.y
	a.game.officials.gather()
	places = []

func _titles(s, a) -> void:
	var g = a.game
	if not is_instance_valid(g): return
	Style.fade(s,Rect2(0,0,1920,150),Style.blue("030c22a0"),Style.blue("030c2200"),true)
	Style.fade(s,Rect2(0,780,1920,300),Style.blue("030c2200"),Style.blue("030c22e0"),true)
	var story: Dictionary = a.story
	match maxi(shot,0):
		0:
			var place: String = g.get_child(0).venue_name.to_upper()
			Emblem.paint(s,a.brand,Vector2(960,150),190)
			_strap(s,place,a.matchday.competition(a)+("   •   "+a.matchday.round_label(a) if a.matchday.round_label(a)!="" else ""),Style.LIME)
		1:
			var y := 806.0
			var tall := 124.0
			var lean := tall*Style.SLANT
			Style.slab(s,Rect2(260,y,1400,tall),Style.blue("0f2f63f4"),Style.blue("07193af8"),0,lean)
			var tone: Array = a.matchday.tones(g)
			Style.slab(s,Rect2(260,y,60+lean,tall),tone[0],tone[0].darkened(.25),0,lean)
			Style.slab(s,Rect2(1600-lean,y,60+lean,tall),tone[1],tone[1].darkened(.25),0,lean)
			Style.slab(s,Rect2(884,y,152,tall),Style.HOT,Style.WARM,0,lean)
			Style.text(s,"V",Rect2(896,y,128,tall),84,Style.NAVY,true,Style.CENTRE)
			a.matchday.emblem(a,s,0,Rect2(364,y+14,92,98))
			a.matchday.emblem(a,s,1,Rect2(1464,y+14,92,98))
			Style.text(s,a.home_name.to_upper(),Rect2(474,y,400,tall),50,Style.WHITE,true)
			Style.text(s,a.rival.to_upper(),Rect2(1050,y,396,tall),50,Style.WHITE,true,Style.RIGHT)
			if story.get("derby_name","")!="":
				var words: String = story.derby_name.to_upper()
				var wide := Style.measure(words,34,true)+64
				Style.chip(s,Rect2(960-wide*.5,y-54,wide,48),words,Style.GOLD,Style.NAVY,34,true)
		2:
			# The strap belongs to whoever the camera is passing.
			var x: float = g.view.position.x+.55
			var team := 0 if x<0 else 1
			if absf(x) < MIDDLE-.46 and g.officials.on():
				_strap(s,"MATCH OFFICIALS","Referee and assistants",Style.LIME)
				return
			var n := clampi(roundi((absf(x)-MIDDLE)/.92),0,10)
			var i: int = order[team][n]
			if g.lineup.size()!=22: return
			var p: Dictionary = g.lineup[i]
			var facts: String = str(p.get("position",""))
			if i==g.STAR and g.mode=="player" and story.get("facts","")!="": facts = story.facts
			elif p.has("rating"): facts += "   •   %d overall"%roundi(p.rating)
			_strap(s,"%s   %s"%[a.matchday.shirt_number(g,i),p.name.to_upper()],facts,g.kits[team].shirt)

func _strap(s, title: String, note: String, tone: Color) -> void:
	var wide := maxf(Style.measure(title,62,true),Style.measure(note,28))+150
	var lean := 126*Style.SLANT
	Style.slab(s,Rect2(94,806,wide,126),Style.blue("0f2f63f4"),Style.blue("07193af8"),0,lean)
	Style.slab(s,Rect2(94,806,26+lean,126),tone,tone.darkened(.2),0,lean)
	Style.text(s,title,Rect2(176,814,wide-90,70),62,Style.WHITE,true)
	Style.text(s,note,Rect2(178,880,wide-90,36),28,Style.SOFT)
