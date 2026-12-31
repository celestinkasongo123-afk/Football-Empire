extends RefCounted
## Several rounds in one go. It stops by itself when something happens that needs the player:
## an injury, an offer, an award night, the summer, or the end of the season.

const Style = preload("res://ui/style.gd")
const Agenda = preload("res://career/agenda.gd")
static var LIME: Color:
	get: return Style.LIME
const WHITE = Style.WHITE
const SOFT = Style.SOFT
const PAUSE := .14	# seconds between two rounds, so that the scores can be followed

var left := 0
var wait := 0.0
var rows := []
var reason := ""
var before := {}

func open(a) -> void:
	var c = a.career
	left = 0
	rows = []
	a.clear("onward")
	a.header("Simulate    /    How far?")
	var rest: int = c.rounds()-c.week+1
	var items := [["ONE ROUND","As from the career hub",1,"forward"],["THREE ROUNDS","About three weeks",3,"forward"],["FIVE ROUNDS","More than a month",5,"forward"],
		["TO THE HALF OF THE SEASON","Round %d"%(c.rounds()/2+1),maxi(0,c.rounds()/2-c.week+1),"calendar"],["REST OF THE SEASON","%d round%s"%[rest,"" if rest == 1 else "s"],rest,"flag"]].filter(func(i): return i[2] > 0)
	for i in items.size():
		var row = a.home.tile(a,94,214+i*140,840,128,run.bind(a,items[i][2]))
		row.title = items[i][0]
		row.note = items[i][1]
		row.mark = items[i][3]
		row.px = 40
		if i == 0:
			a.first = row
			row.grab_focus()
	a.panel(952,214,874,698,"It stops on its own")
	a.paint(952,274,874,630,func(s):
		var lines := [["heart","You are injured"],["transfer","A club makes an offer"],["star","An award night is due"],["globe","The tournaments of the summer begin"],["flag","The season is over"]]
		if c.mode != "player": lines = [["warning","The board loses patience"],["transfer","A bid for one of your players"],["flag","The season is over"]]
		for i in lines.size():
			Style.icon(s,lines[i][0],Vector2(66,52+i*84),44,LIME)
			Style.text(s,lines[i][1],Rect2(112,20+i*84,720,64),32,WHITE)
		Style.prose(s,"Your week plan, training and cup nights are worked out as usual. Rounds you play yourself are worth more.",Rect2(42,474,790,120),27,SOFT,3))
	a.button("Back",930,a.hub.bind("Results"),94,330,72)

## What is watched while the rounds go by.
func _state(c) -> Dictionary:
	var p: Dictionary = c.squad()[9]
	return {"season":c.season,"hurt":c.Medical.injured(p) if c.mode == "player" else false,"offers":c.offers.size(),"bids":c.Office.of(c).bids.size() if c.mode == "manager" else 0,
		"board":c.Office.of(c).confidence < c.Office.WARN if c.mode == "manager" else false,"goals":c.goals,"assists":c.assists,"club":c.club_id}

func run(a, count: int) -> void:
	left = count
	rows = []
	reason = ""
	wait = .05
	before = _state(a.career)
	_draw(a)

func _draw(a) -> void:
	var c = a.career
	a.clear("onward")
	a.header("Simulate    /    "+("%d to go"%left if left > 0 else reason if reason != "" else "Done"))
	a.panel(94,214,1732,698,"Rounds")
	if rows.is_empty(): a.home.type(a,"Round %d is being played."%c.week,122,300,32,1200,SOFT)
	a.paint(94,276,1732,630,func(s):
		var shown := rows.slice(-9)
		for i in shown.size():
			var r: Dictionary = shown[shown.size()-1-i]
			var y := 4+i*68
			if i%2 == 0: s.draw_rect(Rect2(16,y,1700,66),Color("ffffff0c"))
			Style.text(s,r.week,Rect2(28,y,70,66),30,SOFT,true,Style.CENTRE)
			var tone: Color = {"W":LIME,"D":Style.GOLD,"L":Style.CORAL}[r.how]
			Style.slab(s,Rect2(116,y+13,54,40),tone,tone.darkened(.12),0,10)
			Style.text(s,r.how,Rect2(116,y+13,54,40),29,Style.NAVY,true,Style.CENTRE)
			Style.text(s,r.score,Rect2(196,y,120,66),38,WHITE,true)
			if r.get("nation",false): preload("res://ui/flag.gd").paint(s,Rect2(330,y+16,50,33),r.other)
			elif r.index >= 0: a.home.paint_crest(s,r.index,Rect2(330,y+9,48,48))
			Style.text(s,r.other+("" if r.home else "  (away)"),Rect2(396,y,560,66),30,WHITE)
			Style.text(s,r.mine,Rect2(980,y,540,66),28,SOFT,false,Style.RIGHT)
			if r.rating > 0: Style.text(s,"%.1f"%r.rating,Rect2(1560,y,130,66),38,Style.score(r.rating),true,Style.CENTRE))
	if left > 0:
		var stop = a.button("Stop here",930,_stop.bind(a),94,330,72)
		a.first = stop
		stop.grab_focus()
		return
	var on = a.button("Career hub",930,a.hub,94,330,72)
	on.strong = true
	a.first = on
	on.grab_focus()
	a.button("Simulate more",930,open.bind(a),442,330,72)
	a.button("Results",930,a.hub.bind("Results"),790,330,72)

func _stop(a) -> void:
	left = 0
	reason = "Stopped"
	_draw(a)

func tick(a, delta: float) -> void:
	if left <= 0: return
	wait -= delta
	if wait > 0: return
	wait = PAUSE
	_round(a)
	_draw(a)

func _round(a) -> void:
	var c = a.career
	if not a.Nations.summer(c).is_empty() and a.summer_ui.wanted(c):
		_end("The summer begins")
		return
	var academy: bool = c.mode == "player" and a.Academy.active(c)
	# In the academy the match of the week is that of the youth team.
	var end: Dictionary = Agenda.last(c)
	var pair: Array = c.fixtures()[0]
	var other: int = end.club if academy else c.opponent_id()
	var row := {"week":c.week,"home":end.home if academy else pair[0] == c.club_id,"other":c.CLUBS[other]+(" U18" if academy else ""),"index":a.home.index_of(a,other),"mine":"","rating":0.0,"how":"D","score":""}
	var goals: int = c.goals
	var assists: int = c.assists
	var minutes: int = c.match_plan().minutes
	var season: int = c.season
	var week: int = c.week
	c.simulate()
	for done in c.archive.slice(-c.CLUBS.size()):
		if done[0] == season and done[1] == week and before.club in [done[2],done[3]]:
			var k := 0 if done[2] == before.club else 1
			row.score = "%d – %d"%[done[4+k],done[5-k]]
			row.how = "W" if done[4+k] > done[5-k] else "L" if done[4+k] < done[5-k] else "D"
	if c.mode == "player":
		var bits := []
		if c.goals > goals: bits.append("%d goal%s"%[c.goals-goals,"" if c.goals-goals == 1 else "s"])
		if c.assists > assists: bits.append("%d assist%s"%[c.assists-assists,"" if c.assists-assists == 1 else "s"])
		if academy:
			var own: Array = a.Academy.record(c).history.filter(func(h): return h.season == season and h.week == week and not h.get("cup",false))
			if own.size():
				row.score = "%d – %d"%[own[0].gf,own[0].ga]
				row.how = ["L","D","W"][signi(own[0].gf-own[0].ga)+1]
				bits = []
				for part in [["goals","goal"],["assists","assist"]]: if own[0][part[0]]: bits.append("%d %s%s"%[own[0][part[0]],part[1],"" if own[0][part[0]] == 1 else "s"])
				row.rating = own[0].get("rating",0.0)
				row.mine = "Did not play" if not own[0].fit else "Academy League"+(": "+", ".join(bits) if bits.size() else "")
		elif minutes == 0: row.mine = "Did not play"
		else: row.mine = ", ".join(bits) if bits.size() else "%d minutes"%minutes
		if minutes > 0 and not academy: row.rating = c.last_mark
	rows.append(row)
	left -= 1
	# Cup nights, internationals and youth matches of the same round.
	if c.season == season: for m in Agenda.played(c): if m.week == week and m.icon != "ball":
		var bits := []
		for part in [["goals","goal"],["assists","assist"]]: if int(m.line.get(part[0],0)): bits.append("%d %s%s"%[m.line[part[0]],part[1],"" if int(m.line[part[0]]) == 1 else "s"])
		rows.append({"week":"","home":true,"other":m.other,"index":-1 if m.nation else a.Newsroom.locate(c,m.other),"nation":m.nation,"mine":Agenda.brief(m.name)+(": "+", ".join(bits) if bits.size() else ""),"rating":float(m.line.get("rating",0.0)),"how":["L","D","W"][signi(m.score[0]-m.score[1])+1],"score":"%d – %d"%m.score,"extra":true})
	var now := _state(c)
	if now.season != before.season: _end("The season is over")
	elif now.club != before.club: _end("A new club")
	elif now.hurt and not before.hurt: _end("You are injured")
	elif now.offers > before.offers: _end("An offer has arrived")
	elif now.bids > before.bids: _end("A bid for one of your players")
	elif now.board and not before.board: _end("The board is losing patience")
	elif c.mode == "player" and a.Prizes.tonight(c) != "": _end("An award night is due")
	elif c.mode == "player" and c.Contract.unattached(c): _end("You are without a club")
	before = now

func _end(why: String) -> void:
	left = 0
	reason = why
