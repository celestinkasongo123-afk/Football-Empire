extends RefCounted
## Penalty shootout: order of takers, scoring, the ball in flight and its display.

const Style = preload("res://ui/style.gd")

var active = false
var time = 0.0
var aim = 0
var dive = 0
var saved = false
var miss = false
var keeper = 0
var corner = -1	# where the other side will shoot, decided before you choose
var glance = -1	# and where the taker seems to look, only a goalkeeper sees it
var kept = 0	# penalties saved by the user's goalkeeper
const CONTACT = 1.0
const FLIGHT = 0.51
var scores = [0,0]
var attempts = [[],[]]
var order = [[],[]]
var side = 0
var complete = false
var last = ""
var rng = RandomNumberGenerator.new()

func setup(g):
	rng.randomize()
	g.turn_ends(false)
	for t in 2:
		for slot in [9,8,6,10,7,5,1,2,3,4,0]:
			var i = slot+11*t
			if not g.stats[i].reds: order[t].append(i)
	var count = mini(order[0].size(),order[1].size())
	for team in order:
		while team.size()>count: team.remove_at(team.size()-2 if team.size()>1 else 0)

func taker():
	return order[side][attempts[side].size()%order[side].size()]

func record(scored):
	if complete: return
	attempts[side].append(scored)
	if scored: scores[side]+=1
	var a = attempts[0].size()
	var b = attempts[1].size()
	if a<=5 and b<=5:
		complete = scores[0]>scores[1]+5-b or scores[1]>scores[0]+5-a
	else:
		complete = a==b and scores[0]!=scores[1]
	side = 1-side

func kick(app,choice):
	if complete or active: return
	var g = app.game
	var mine = side==1 and g.STAR==0 and g.mode=="player"
	var other = corner if side==1 and corner>=0 else rng.randi_range(0,2)
	corner = -1
	aim = choice if side==0 else other
	dive = other if side==0 else choice
	var skill = g.attributes[taker()].finishing
	miss = rng.randf()<clampf(0.10+(70-skill)*0.003,0.03,0.25)
	saved = not miss and choice==other and rng.randf()<(.68+.27*g.gloves.skill("diving") if mine else .79)
	if mine and saved: kept += 1
	var scored = not miss and not saved
	var result = "Goal" if scored else "Over" if miss and aim==1 else "Wide" if miss else "Saved"
	last = "%s    •    %s    •    %s"%[g.lineup[taker()].name,["Left","Centre","Right"][aim],result]
	active = true
	time = 0.0
	app.clear("kick")
	_board(app)
	_taker_plate(app,"SHOOT" if side==0 else "SAVE")

func tick(app,dt):
	if not active: return
	var g = app.game
	var previous = time
	time += dt
	var striker = g.players[taker()]
	var goalie = g.players[keeper]
	_attend(g,dt)
	var run = minf(1,time/CONTACT)
	striker.position = Vector3(38.0+3.05*run,0,-1.0+1.0*run)
	striker.animate(3.2 if run<1.0 else 0.0,dt,false)
	if previous<CONTACT-.24 and time>=CONTACT-.24:
		# The leg swings so that it meets the ball in time.
		if striker.has_method("prepare"): striker.prepare("instep",CONTACT-time,(1-aim)*.26)
		else: g.gesture(taker(),"instep")
	if previous<CONTACT and time>=CONTACT: g.audio.cue("kick")
	if previous<1.10 and time>=1.10: g.gesture(keeper,"catch" if dive==1 else "dive",1-dive)
	goalie.position.z = (dive-1)*1.78*smoothstep(1.1,1.54,time)
	goalie.animate(0.0,dt,false)
	var t = maxf(0,time-CONTACT)
	var reach = 10.45 if saved else 11.0
	var height = 3.15 if miss and aim==1 else 1.05 if saved else 1.64
	var lateral = (aim-1)*(4.3 if miss else 2.65 if saved else 3.14)
	var u = minf(1,t/FLIGHT)
	var ball = Vector3(41.5+reach*u,0.11+(height-0.11)*u+4.905*FLIGHT*FLIGHT*u*(1-u),lateral*u)
	if t>FLIGHT:
		var after = t-FLIGHT
		if previous<=CONTACT+FLIGHT:
			if saved: g.audio.cue("save")
			if saved or miss: g.audio.react("ooh",0.0 if (side==g.audio.host) else -7.0)
			else: g.audio.cheer(side==g.audio.host)
			g.box.speak("shootout.save" if saved else "shootout.miss" if miss else "shootout.score",{"i":taker(),"side":side},4,.05,1.0)
		ball.x+= -5.0*after if saved else minf(6.0,after*18) if miss else 1.32*(1-exp(-after*16))
		ball.y=maxf(0.11,height-4.905*after*after)
		if saved: ball.z+=after*(aim-1)*2.0
		if not saved and not miss: ball.x-=maxf(0,after-0.24)*1.35
	g.ball.position = ball
	if t>0: g.ball.rotate_z(-dt*18)
	if time<2.48: return
	active = false
	record(not miss and not saved)
	if complete:
		app.result(g.home,g.away,g.goals,g.assists)
	else:
		panel(app)

# The referee beside the area, an assistant on the goal line.
func _attend(g, dt: float, fresh := false) -> void:
	g.officials.seen(false)
	g.officials.stand(0,Vector3(44.6,0,7.2),Vector3(47,0,0),0.0,dt,fresh)
	g.officials.stand(1,Vector3(52.3,0,-8.6),Vector3(50,0,0),0.0,dt,fresh)

func panel(app):
	app.clear("shootout")
	var g = app.game
	keeper = 11*(1-side)
	if g.stats[keeper].reds: keeper = order[1-side].back()
	g.cursor.visible = false
	g.spot_ring.visible = false
	for i in 22:
		var p = g.players[i]
		p.visible = i==taker() or i==keeper
		if not p.visible: continue
		p.event = ""
		p.locomotion(false,i==keeper)
		p.position = Vector3(52.2,0,0) if i==keeper else Vector3(38,0,-1)
		p.rotation = Vector3(0,PI/2 if i==keeper else -PI/2,0)
		p.animate(0,0.016,false)
	g.ball.position = Vector3(41.5,0.11,0)
	_attend(g,.016,true)
	# High and tilted down, so the ball and the taker clear the buttons.
	g.view.position = Vector3(29.8,2.9,.75)
	g.view.fov = 32
	g.view.look_at(Vector3(52.5,-.62,-.1))
	_board(app)
	glance = -1
	if side==1:
		if corner<0: corner = [0,0,1,2,2][rng.randi()%5]
		if g.STAR==0 and g.mode=="player":
			var honest = lerpf(.42,.72,g.gloves.skill("positioning"))+.2*g.perk(0,"mind")
			glance = corner if rng.randf()<honest else rng.randi_range(0,2)
	var sudden = attempts[1].size()>=5
	app.paint(0,0,1920,1080,func(s):
		Style.fade(s,Rect2(0,760,1920,320),Style.blue("030c2200"),Style.blue("030c22f2"),true)
		Style.text(s,"CHOOSE YOUR SHOT" if side==0 else "CHOOSE YOUR DIVE",Rect2(560,812,800,60),56,Style.WHITE,true,Style.CENTRE)
		if glance>=0: Style.chip(s,Rect2(790,768,340,38),["A GLANCE TO THE LEFT","EYES ON THE BALL","A GLANCE TO THE RIGHT"][glance],Style.GOLD,Style.NAVY,26,true)
		Style.text(s,last if last!="" else "Five kicks each, then sudden death",Rect2(360,868,1200,36),26,Style.SOFT,false,Style.CENTRE))
	_taker_plate(app,"SUDDEN DEATH" if sudden else "KICK %d OF 5"%(attempts[side].size()+1))
	for i in 3:
		var b = app.button(["Left","Centre","Right"][i],912,kick.bind(app,i),560+i*272,256,84)
		b.centred = true
		b.px = 40
		b.accessibility_name = ["Left","Centre","Right"][i]
		if i==1: b.grab_focus()
	var bar = app.home.Prompts.new()
	bar.items = [["DPAD","Aim"],["A","Shoot" if side==0 else "Dive"]]
	app.put(bar,780,1014,380,44)

## Score, names and the last five kicks of each side.
func _board(app):
	var g = app.game
	app.paint(480,40,960,150,func(s):
		var lean = 92*Style.SLANT
		Style.slab(s,Rect2(0,0,960,92),Style.blue("0f2f63f4"),Style.blue("07193af8"),0,lean)
		Style.slab(s,Rect2(384,0,192,92),Style.HOT,Style.WARM,0,lean)
		Style.text(s,"%d – %d"%scores,Rect2(384,0,192,92),70,Style.NAVY,true,Style.CENTRE)
		for t in 2:
			app.matchday.emblem(app,s,t,Rect2(34 if t==0 else 860,12,64,68))
			Style.text(s,[app.home_name,app.rival][t].to_upper(),Rect2(112 if t==0 else 592,0,256,92),38,Style.WHITE,true,Style.LEFT if t==0 else Style.RIGHT)
			Style.slab(s,Rect2(0 if t==0 else 562,92,398,6),g.kits[t].shirt,null,0,6*Style.SLANT)
			var start = maxi(0,attempts[0].size()-5) if attempts[0].size()>5 else 0
			for k in 5:
				var at = Vector2((70 if t==0 else 646)+k*62,126)
				var idx = start+k
				if idx>=attempts[t].size():
					s.draw_circle(at,16,Style.blue("07193ad0"),true,-1,true)
					s.draw_arc(at,16,0,TAU,32,Color("ffffff80"),2.4,true)
				elif attempts[t][idx]:
					s.draw_circle(at,17,Color("49c96d"),true,-1,true)
					s.draw_polyline(PackedVector2Array([at+Vector2(-8,1),at+Vector2(-2,7),at+Vector2(8,-7)]),Color.WHITE,4,true)
				else:
					s.draw_circle(at,17,Color("e8584f"),true,-1,true)
					for way in [-1,1]: s.draw_line(at+Vector2(-7,-7*way),at+Vector2(7,7*way),Color.WHITE,4,true))
	app.paint(60,56,380,60,func(s): Style.chip(s,Rect2(0,0,Style.measure("PENALTIES",36,true)+66,56),"PENALTIES",Style.LIME,Style.NAVY,36,true))

func _taker_plate(app,heading):
	var g = app.game
	var i = taker()
	var card = app.paint(60,846,470,180,func(s):
		var kit = g.kits[i/11]
		Style.slab(s,Rect2(0,60,470,120),Style.blue("0f2f63f4"),Style.blue("07193af8"),0,120*Style.SLANT)
		Style.slab(s,Rect2(0,60,176,120),kit.shirt,kit.shirt.darkened(.25),0,120*Style.SLANT)
		app.Face.paint(s,Rect2(-4,10,170,170),app.faces,g.lineup[i],kit)
		Style.text(s,heading,Rect2(192,72,250,34),27,Style.LIME,true)
		Style.text(s,g.lineup[i].name.to_upper(),Rect2(188,100,256,46),40,Style.WHITE,true)
		Style.text(s,"Finishing %d"%g.attributes[i].finishing,Rect2(186,142,240,30),23,Style.SOFT))
	app.follow_faces(card)
