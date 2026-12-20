extends RefCounted

var active = false
var time = 0.0
var aim = 0
var dive = 0
var saved = false
var miss = false
var keeper = 0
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
	var other = rng.randi_range(0,2)
	aim = choice if side==0 else other
	dive = other if side==0 else choice
	var skill = g.attributes[taker()].finishing
	miss = rng.randf()<clampf(0.10+(70-skill)*0.003,0.03,0.25)
	saved = not miss and choice==other and rng.randf()<0.79
	var scored = not miss and not saved
	var result = "Goal" if scored else "Over" if miss and aim==1 else "Wide" if miss else "Saved"
	last = "%s    •    %s    •    %s"%[g.lineup[taker()].name,["Left","Centre","Right"][aim],result]
	active = true
	time = 0.0
	app.clear("kick")
	app.rect(60,54,770,76,app.INK)
	app.home.type(app,"%s    %d – %d    %s"%[app.home_name,scores[0],scores[1],app.rival],78,66,31,730,app.PAPER,true,HORIZONTAL_ALIGNMENT_CENTER)
	app.rect(60,913,745,72,app.INK)
	app.home.type(app,("SHOOT    /    " if side==0 else "SAVE    /    ")+g.lineup[taker()].name,84,925,30,690,app.LIME,true)

func tick(app,dt):
	if not active: return
	var g = app.game
	var previous = time
	time += dt
	var striker = g.players[taker()]
	var goalie = g.players[keeper]
	var run = minf(1,time/CONTACT)
	striker.position = Vector3(38.0+3.05*run,0,-1.0+1.0*run)
	striker.animate(3.2 if run<1.0 else 0.0,dt,false)
	if previous<CONTACT and time>=CONTACT: g.gesture(taker(),"instep")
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
		if previous<=CONTACT+FLIGHT: g.audio.cue("save" if saved else "whistle" if miss else "crowd")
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

func panel(app):
	app.clear("shootout")
	var g = app.game
	keeper = 11*(1-side)
	if g.stats[keeper].reds: keeper = order[1-side].back()
	g.cursor.visible = false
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
	g.view.position = Vector3(33,2.15,0.55)
	g.view.fov = 32
	g.view.look_at(Vector3(48,0.46,0))
	app.rect(60,54,1800,116,app.INK)
	app.home.type(app,app.home_name,96,64,37,610,app.PAPER,true)
	app.home.type(app,app.rival,1190,64,38,630,app.PAPER,true,HORIZONTAL_ALIGNMENT_RIGHT)
	app.home.type(app,"%d   –   %d"%scores,700,72,52,520,app.LIME,true,HORIZONTAL_ALIGNMENT_CENTER)
	for t in 2:
		var start = maxi(0,attempts[0].size()-5)
		for k in 5:
			var idx = start+k
			var colour = Color("385471")
			if idx<attempts[t].size(): colour = app.LIME if attempts[t][idx] else Color("fc605c")
			app.rect(98+t*1210+k*105,136,91,10,colour)
	var phase = "SUDDEN DEATH" if attempts[1].size()>=5 else "KICK %d OF 5"%(attempts[side].size()+1)
	app.rect(0,814,1920,266,app.INK)
	app.home.type(app,phase+"   /   "+app.game.lineup[taker()].name+("   •   Choose your shot" if side==0 else "   •   Choose your dive"),110,827,32,1690,app.LIME,true,HORIZONTAL_ALIGNMENT_CENTER)
	for i in 3:
		var b = app.button(["Left","Centre","Right"][i],889,kick.bind(app,i),392+i*390,355,76)
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		if i==1: b.grab_focus()
	app.home.type(app,last if last!="" else "Five kicks each   •   Sudden death if level",100,987,28,1720,app.DIM,false,HORIZONTAL_ALIGNMENT_CENTER)
