extends RefCounted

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
	if complete: return
	var g = app.game
	var other = rng.randi_range(0,2)
	var aim = choice if side==0 else other
	var skill = g.attributes[taker()].finishing
	var miss = rng.randf()<clampf(0.10+(70-skill)*0.003,0.03,0.25)
	var saved = choice==other and rng.randf()<0.79
	var scored = not miss and not saved
	var result = "Goal" if scored else "Wide" if miss else "Saved"
	last = "%s    •    %s    •    %s"%[g.lineup[taker()].name,["Left","Centre","Right"][aim],result]
	record(scored)
	if complete:
		app.result(g.home,g.away,g.goals,g.assists)
	else:
		panel(app)

func panel(app):
	app.clear("shootout")
	app.header("Penalty shootout")
	app.home.type(app,app.home_name,110,232,39,645,app.PAPER,true)
	app.home.type(app,app.rival,1155,232,39,646,app.PAPER,true,HORIZONTAL_ALIGNMENT_RIGHT)
	app.home.type(app,"%d   –   %d"%scores,700,216,56,520,app.LIME,true,HORIZONTAL_ALIGNMENT_CENTER)
	for t in 2:
		var start = maxi(0,attempts[1].size()-4) if attempts[0].size()>5 else 0
		for k in 5:
			var idx = start+k
			var colour = Color("385471")
			if idx<attempts[t].size(): colour = app.LIME if attempts[t][idx] else Color("fc605c")
			app.rect(112+t*1170+k*106,322,94,12,colour)
	var phase = "SUDDEN DEATH" if attempts[1].size()>=5 else "KICK %d OF 5"%(attempts[side].size()+1)
	app.home.type(app,phase+"     /     "+app.game.lineup[taker()].name,110,378,32,1690,app.LIME,true,HORIZONTAL_ALIGNMENT_CENTER)
	app.home.type(app,"Choose where to shoot" if side==0 else "Choose where to dive",110,432,44,1690,app.PAPER,true,HORIZONTAL_ALIGNMENT_CENTER)
	app.rect(345,548,1230,292,app.PAPER)
	app.rect(355,558,1210,282,app.INK)
	for i in 30: app.rect(357+i*41,558,2,282,Color("315071"))
	for i in 7: app.rect(355,560+i*41,1210,2,Color("315071"))
	for i in 3:
		var b = app.button(["Left","Centre","Right"][i],640,kick.bind(app,i),392+i*390,355,104)
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		if i==1: b.grab_focus()
	app.home.type(app,last if last!="" else "Five kicks each   •   Sudden death if level",100,900,32,1720,app.DIM,false,HORIZONTAL_ALIGNMENT_CENTER)
