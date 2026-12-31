extends RefCounted
## Club and national competitions: tables, matchdays, the way to the final and
## the best scorers, with the career's own club marked everywhere.

const Style = preload("res://ui/style.gd")
const Flag = preload("res://ui/flag.gd")
const History = preload("res://ui/legacy.gd")
const Cups = preload("res://career/cups.gd")
## Rules and results behind the pages. ui/youth.gd puts career/youth.gd here.
var Tour = preload("res://career/tournaments.gd")
const WHITE = Style.WHITE
const SOFT = Style.SOFT
const GOLD = Style.GOLD
const VIEWS = ["Table","Matches","Knockout","Scorers"]
static var LIME: Color:
	get: return Style.LIME
var app
var league := ""
var year := 1
var key := ""
var view := ""
var step := -1

## `what` is a competition of career/tournaments.gd, a league id for its national
## cup, or a tournament of national teams.
func open(a, place: String, season := 0, what := "", tab := "", day := -1):
	app = a
	var c = a.career
	league = place
	year = c.season if season==0 else season
	if what=="": what = _first(c)
	if what in c.Universe.ids: what = Tour.country(what)
	key = what
	var national: bool = key in Cups.NATIONAL
	var t: Dictionary = Tour.edition(c,year).get(key,{})
	view = tab
	step = day
	var views = _views(t)
	if view not in views: view = _start(c,t) if not t.is_empty() else ""
	a.clear("global")
	if key in a.LeagueStyle.CUPS: a.wear(a.LeagueStyle.tournament(key))
	a.home.base(a,true)
	a.home.footer(a,"",false,a.global_ui.PROMPTS)
	var places = c.world.keys()
	places.push_front(c.competition_key)
	a.global_ui._strip(a,maxi(0,places.find(league)),"CUPS")
	_list(a,c,national)
	var name = _name(key)
	a.panel(532,214,1294,734,name,"Season %d–%02d"%[2025+year,(2026+year)%100],GOLD)
	var old: Dictionary = c.cups.get(year,{})
	if national or t.is_empty():
		# Tournaments of national teams, and club cups drawn before 0.20.0.
		var id = key if national or key=="Champions League" else _league_of(c,key)
		if not old.has(id):
			_empty(a,"The draw takes place after round %d."%(5 if national else 1))
			return
		a.paint(532,214,1294,734,a.global_ui._bracket.bind(a,old[id],national,2 if key=="World Cup" else 0))
		if year==c.season:
			var f = Cups.fixture(c,id)
			if not f.is_empty(): _play(a,c,f)
		return
	for i in views.size():
		var b = a.home.tile(a,850+i*168,221,164,44,open.bind(a,league,year,key,views[i]))
		b.caption = views[i].to_upper()
		b.tab = true
		b.current = views[i]==view
		b.accessibility_name = views[i]
	match view:
		"Table":
			if t.groups.is_empty(): _table(a,c,t)
			else: _groups(a,c,t)
		"Matches": _matches(a,c,t)
		"Knockout": a.paint(532,272,1294,676,_ladder.bind(c,t))
		"Scorers": _scorers(a,c,t)
	if year==c.season:
		var f = Tour.fixture(c,key)
		if not f.is_empty(): _play(a,c,f)

func _first(c) -> String:
	for f in Tour.due(c): return f.tour
	var me = Tour.own(c)
	for name in Tour.edition(c): if Tour.PLANS.has(name) and me in Tour.edition(c)[name].clubs: return name
	return Tour.country(league)

func _name(what: String) -> String:
	return what if what in Cups.NATIONAL else Tour.title(what)

func _league_of(c, code: String) -> String:
	for id in [c.competition_key]+c.world.keys(): if Tour.country(id)==code: return id
	return code

func _views(t: Dictionary) -> Array:
	if t.is_empty(): return []
	var out = []
	if not t.days.is_empty() or t.has("standing"): out.append("Table")
	if not t.has("top"): out.append("Matches")
	out.append_array(["Knockout","Scorers"])
	return out

## The page somebody wants to see first.
func _start(c, t: Dictionary) -> String:
	if not Tour.PLANS.has(t.key): return "Knockout" if t.has("top") or t.rounds.size()>0 and t.rounds.back().ties.size()<=8 else "Matches"
	return "Knockout" if not t.rounds.is_empty() else "Table"

func _list(a, c, national: bool):
	a.panel(94,214,420,734,"Competitions")
	var flip = a.button("National teams" if not national else "Clubs",272,a.nations_ui.show.bind(a,"Competitions") if not national and not c.cups.get(year,{}).has("World Cup") else open.bind(a,league,year,"World Cup" if not national else Tour.country(league)),108,392,54)
	flip.mark = "globe" if not national else "trophy"
	var items = Cups.NATIONAL.keys() if national else (Tour.PLANS.keys() if Tour.real(c) else [])+[Tour.country(league)]
	var me = Tour.own(c)
	for i in items.size():
		var id = items[i]
		var t: Dictionary = Tour.edition(c,year).get(id,{})
		var inside = me!="" and not t.is_empty() and me in t.clubs
		var b = a.row(_name(id),108,336+i*59,392,54,open.bind(a,league,year,id),func(s,ink,active):
			if id==Tour.country(league) and Flag.paint(s,Rect2(18,15,36,24),a.global_ui.country(league))>0: pass
			elif id in a.LeagueStyle.CUPS and not active: preload("res://ui/emblem.gd").paint(s,a.LeagueStyle.tournament(id),Vector2(36,27),42)
			else: Style.icon(s,"globe" if national else "trophy",Vector2(36,27),30,ink if active else GOLD)
			Style.text(s,_name(id),Rect2(70,0,270,54),25,ink)
			if inside:
				# A dot for the own club, dim once it is out.
				var on = Tour.alive(t,me)
				s.draw_circle(Vector2(364,27),8,(Style.NAVY if active else LIME) if on else Color(ink,.35),true,-1,true))
		b.chosen = id==key
	if c.season>1:
		var pick = a.button("Season    /    %d–%02d"%[2025+year,(2026+year)%100],754,open.bind(a,league,posmod(year,c.season)+1,key),108,392,54)
		pick.nudge = func(by): open(a,league,clampi(year+by,1,c.season),key)
	if c.mode=="player":
		a.button("International record",816,a.global_ui.international.bind(a,league),108,392,54).mark = "globe"
		a.button("Club cup record",878,a.global_ui.club_record.bind(a,league),108,392,54).mark = "trophy"

func _empty(a, words: String):
	a.paint(532,272,1294,670,func(s):
		History.trophy(s,Vector2(647,230),1.3)
		Style.text(s,"THE DRAW IS STILL TO COME",Rect2(40,420,1214,66),56,WHITE,true,Style.CENTRE)
		Style.text(s,words,Rect2(40,486,1214,40),29,SOFT,false,Style.CENTRE))

func _play(a, c, f: Dictionary):
	# Below the list where a full table needs all the room on the right.
	var aside = view=="Table"
	var play = a.button("Play cup match" if aside else "Play cup match    /    "+f.opponent,692 if aside else 864,a.start_game.bind(c.mode,true,f),108 if aside else 1230,392 if aside else 572,54 if aside else 70)
	play.strong = true
	a.first = play
	play.grab_focus()

## What stands for a side in a table: the number of a club.
func _mark(c, club: String): return c.Universe.keys.find(club)

func _badge(s, c, club: String, area: Rect2):
	var n: int = c.Universe.keys.find(club)
	if n>=0: app.home.paint_crest(s,n,Rect2(area.position+Vector2((area.size.x-area.size.y/1.07)*.5,0),Vector2(area.size.y/1.07,area.size.y)))

# ---- first phase ----

## One table in two halves. The first eight are through, sixteen go into play-offs.
func _table(a, c, t: Dictionary):
	var rows: Array = Tour.table(t)
	var zones = _zones(t)
	var me = Tour.mine(c,t)
	var half = ceili(rows.size()/2.0)
	a.paint(532,272,1294,676,func(s):
		var h = 33.0
		for side in 2:
			var x = 22+side*632
			for item in [["P",300],["W",344],["D",388],["L",432],["GD",482],["PTS",542]]: Style.text(s,item[0],Rect2(x+item[1],4,54,26),20,Style.MUTE,false,Style.CENTRE)
			for n in half:
				var i = side*half+n
				if i>=rows.size(): break
				var r = rows[i]
				var y = 32+n*h
				var mine = r.club==me
				var zone = Color(Style.MUTE,.5)
				for z in range(zones.size()-1,-1,-1): if i<zones[z][0]: zone = zones[z][2]
				if mine: Style.fade(s,Rect2(x,y,616,h-2),Color(LIME,.34),Color(LIME,.05))
				elif n%2==0: s.draw_rect(Rect2(x,y,616,h-2),Color("ffffff0b"))
				s.draw_rect(Rect2(x,y,5,h-2),zone)
				Style.text(s,i+1,Rect2(x+10,y,34,h-2),22,SOFT,false,Style.CENTRE)
				_badge(s,c,r.club,Rect2(x+48,y+3,28,h-8))
				Style.text(s,Tour.club(c,r.club),Rect2(x+82,y,216,h-2),23,LIME if mine else WHITE if i<zones[-1][0] else SOFT)
				var facts = [[r.played,300],[r.wins,344],[r.draws,388],[r.losses,432],["%+d"%r.gd if r.gd else "0",482]]
				for fact in facts: Style.text(s,fact[0],Rect2(x+fact[1],y,54,h-2),22,SOFT,false,Style.CENTRE)
				Style.text(s,r.pts,Rect2(x+542,y,54,h-2),26,LIME if mine else WHITE,true,Style.CENTRE)
		var x = 24
		for item in zones+[[0,"Out",Color(Style.MUTE,.6)]]:
			if zones[-1][0]>=rows.size() or zones[0][0]==1 and item[0]==0: break
			s.draw_rect(Rect2(x,642,14,14),item[2])
			x += 24+Style.text(s,item[1],Rect2(x+22,634,240,30),22,SOFT)+24)

## Up to which place a table leads where: [place, words, colour].
func _zones(_t: Dictionary) -> Array: return [[8,"Round of 16",LIME],[24,"Play-offs",GOLD]]

func _groups(a, c, t: Dictionary):
	var me = Tour.mine(c,t)
	a.paint(532,272,1294,676,func(s):
		for g in t.groups.size():
			var x = 22+(g%2)*632
			var y = 10+(g/2)*300
			Style.text(s,"GROUP "+"ABCDEFGH"[g],Rect2(x+6,y,240,40),34,GOLD,true)
			for item in [["P",356],["GD",430],["PTS",520]]: Style.text(s,item[0],Rect2(x+item[1],y+10,70,28),21,Style.MUTE,false,Style.CENTRE)
			var rows = Tour.table(t,g)
			for i in rows.size():
				var r = rows[i]
				var top = y+44+i*58
				var mine = r.club==me
				if mine: Style.fade(s,Rect2(x,top,610,55),Color(LIME,.34),Color(LIME,.05))
				elif i%2==0: s.draw_rect(Rect2(x,top,610,55),Color("ffffff0b"))
				s.draw_rect(Rect2(x,top,6,55),LIME if i<2 else Color(Style.MUTE,.5))
				_badge(s,c,r.club,Rect2(x+16,top+6,46,43))
				Style.text(s,Tour.club(c,r.club),Rect2(x+72,top,280,55),27,LIME if mine else WHITE)
				Style.text(s,r.played,Rect2(x+356,top,70,55),26,SOFT,false,Style.CENTRE)
				Style.text(s,"%+d"%r.gd if r.gd else "0",Rect2(x+430,top,70,55),26,SOFT,false,Style.CENTRE)
				Style.text(s,r.pts,Rect2(x+520,top,70,55),36,LIME if mine else WHITE,true,Style.CENTRE)
		Style.text(s,"The first two of each group reach the knockout rounds.",Rect2(28,632,900,34),23,SOFT))

# ---- matches of a step ----

func _matches(a, c, t: Dictionary):
	var when: Array = Tour.weeks(c,t)
	# Steps that have been drawn: every matchday, and knockout rounds as they come.
	var drawn: int = t.days.size()
	for r in t.rounds.size(): drawn += t.format[r][1]
	if step<0:
		step = clampi(t.done if t.done<drawn and t.done<when.size() and (when[t.done]<=c.week or t.done==0) else t.done-1,0,drawn-1)
		var next = Tour.upcoming(c,t)
		if not next.is_empty():
			var at = when.find(next.week)
			if at>=0 and at<drawn: step = at
	step = clampi(step,0,drawn-1)
	var at = Tour.locate(t,step)
	var label = Tour.stage(t,step)
	if at[1]>=0 and t.format[at[1]][1]==2: label += ", %s leg"%["first","second"][at[2]]
	var pick = a.button(label,282,func(): open(a,league,year,key,"Matches",posmod(step+1,drawn)),554,900,56)
	pick.nudge = func(by): open(a,league,year,key,"Matches",clampi(step+by,0,drawn-1))
	pick.sideways = true
	pick.content = func(s,ink,active):
		s.stepper(20,880,28,ink if active else LIME,10)
		Style.text(s,label.to_upper(),Rect2(60,0,780,56),34,ink,true,Style.CENTRE)
	a.home.type(a,"Round %d"%when[step],1476,293,27,326,SOFT,false,HORIZONTAL_ALIGNMENT_RIGHT)
	var games = []
	if at[0]>=0: for g in t.days[at[0]]: games.append([g[0],g[1],g[2] if g.size()>2 else null,g[3] if g.size()>2 else null,""])
	else:
		for tie in t.rounds[at[1]].ties:
			var turn: bool = at[2]==1
			var leg = tie.legs[at[2]] if tie.legs.size()>at[2] else null
			var note = ""
			if tie.has("pens") and leg!=null and tie.legs.size()==at[2]+1 and at[2]==t.format[at[1]][1]-1: note = "%d–%d pens"%([tie.pens[1],tie.pens[0]] if turn else tie.pens)
			elif turn: note = "agg. %d–%d"%[tie.legs[0][1]+(leg[1] if leg!=null else 0),tie.legs[0][0]+(leg[0] if leg!=null else 0)] if tie.legs.size()>0 else ""
			elif tie.get("aet",false) and at[2]==t.format[at[1]][1]-1 and leg!=null: note = "a.e.t."
			games.append([tie.b if turn else tie.a,tie.a if turn else tie.b,(leg[1] if turn else leg[0]) if leg!=null else null,(leg[0] if turn else leg[1]) if leg!=null else null,note])
	var me = Tour.mine(c,t)
	# The own match comes first.
	games.sort_custom(func(p,q): return int(me in [p[0],p[1]])>int(me in [q[0],q[1]]))
	var lines = maxi(9,ceili(games.size()/2.0))
	var h = minf(56,568.0/lines)
	a.paint(532,352,1294,590,func(s):
		for n in games.size():
			var g = games[n]
			var x = 22+(n%2)*632
			var y = (n/2)*h
			var mine = me in [g[0],g[1]]
			if mine: Style.fade(s,Rect2(x,y,616,h-3),Color(LIME,.34),Color(LIME,.06))
			else: s.draw_rect(Rect2(x,y,616,h-3),Color("ffffff0b"))
			var px = clampi(roundi(h*.46),17,26)
			var e = h-10
			_badge(s,c,g[0],Rect2(x+228,y+4,e,e))
			_badge(s,c,g[1],Rect2(x+616-228-e,y+4,e,e))
			Style.text(s,Tour.club(c,g[0]),Rect2(x+8,y,214,h-3),px,LIME if g[0]==me else WHITE,false,Style.RIGHT)
			Style.text(s,Tour.club(c,g[1]),Rect2(x+616-222,y,214,h-3),px,LIME if g[1]==me else WHITE)
			var middle = Rect2(x+268,y,80,h-3 if g[4]=="" else (h-3)*.66)
			if g[2]==null: Style.text(s,"v",middle,px,SOFT,false,Style.CENTRE)
			else: Style.text(s,"%d – %d"%[g[2],g[3]],middle,px+6,WHITE,true,Style.CENTRE)
			if g[4]!="": Style.text(s,g[4],Rect2(x+258,y+(h-3)*.6,100,(h-3)*.38),clampi(px-7,13,18),SOFT,false,Style.CENTRE)
		if t.rounds.size()>0 and at[1]>=0 and not t.rounds[at[1]].rest.is_empty():
			Style.text(s,"%d clubs join in the next round."%t.rounds[at[1]].rest.size(),Rect2(24,556,800,30),23,SOFT))

# ---- the way to the final ----

func _columns(t: Dictionary) -> int: return 5 if Tour.PLANS.has(t.key) else 4

func _ladder(s, c, t: Dictionary):
	var me = Tour.mine(c,t)
	# The last four or five rounds. Earlier ones of a national cup are under Matches.
	var many = mini(_columns(t),t.format.size())
	# Only the last three rounds are kept of cups abroad.
	var lost = t.format.size()-t.rounds.size() if t.has("top") else 0
	if lost>0: many = mini(many,t.rounds.size())
	var first = t.format.size()-many
	var gap = 14.0
	var wide = (1294-44-gap*(many-1))/many
	for k in many:
		var r = first+k
		var x = 22+k*(wide+gap)
		var name = t.format[r][0]
		Style.text(s,name.to_upper(),Rect2(x,2,wide,32),25,GOLD if name=="Final" else SOFT,true,Style.CENTRE)
		var seats = {"Final":1,"Semi-finals":2,"Quarter-finals":4}.get(name,8)
		var room = 616.0/seats
		var tall = minf(room-8,86.0 if seats<8 else 70.0)
		var drawn = r-lost>=0 and r-lost<t.rounds.size()
		for n in seats:
			var y = 38+room*n+(room-tall)*.5
			var box = Rect2(x,y,wide,tall)
			var tie = t.rounds[r-lost].ties[n] if drawn and n<t.rounds[r-lost].ties.size() else {}
			Style.slab(s,box,Style.blue("163c78e8"),Style.blue("0c2550f0"),12)
			Style.frame(s,box,Color(GOLD if name=="Final" else Style.LINE,.6 if name=="Final" else .28),1.4,12)
			if tie.is_empty():
				Style.text(s,"To be drawn",box,20,Style.MUTE,false,Style.CENTRE)
				continue
			for side in 2:
				var club = tie.a if side==0 else tie.b
				var row = Rect2(x+2,y+2+side*(tall-4)*.5,wide-4,(tall-4)*.5)
				var over = tie.win!=""
				if club==me: Style.fade(s,row,Color(LIME,.30),Color(LIME,.04))
				var e = row.size.y-6
				_badge(s,c,club,Rect2(row.position.x+6,row.position.y+3,e,e))
				var cells = tie.legs.size()
				var ink = LIME if club==me else WHITE if tie.win in ["",club] else Style.MUTE
				Style.text(s,Tour.club(c,club),Rect2(row.position.x+e+12,row.position.y,row.size.x-e-26-cells*24-(24 if tie.has("pens") else 0),row.size.y),21 if wide<260 else 24,ink)
				for l in cells: Style.text(s,tie.legs[l][side],Rect2(row.end.x-6-(cells-l)*24,row.position.y,22,row.size.y),24,ink if over and tie.win==club else SOFT,true,Style.CENTRE)
				if tie.has("pens"): Style.text(s,"(%d)"%tie.pens[side],Rect2(row.end.x-10-(cells+1)*24-6,row.position.y,32,row.size.y),18,SOFT,false,Style.CENTRE)
	if t.winner!="":
		var x = 22+(many-1)*(wide+gap)
		History.trophy(s,Vector2(x+wide*.5,150),.72)
		_badge(s,c,t.winner,Rect2(x+wide*.5-44,440,88,88))
		Style.text(s,"WINNERS",Rect2(x,536,wide,30),23,GOLD,false,Style.CENTRE)
		Style.text(s,Tour.club(c,t.winner).to_upper(),Rect2(x-8,564,wide+16,46),34,WHITE,true,Style.CENTRE)

func _scorers(a, c, t: Dictionary):
	var rows = Tour.scorers(t,10)
	if rows.is_empty():
		a.home.type(a,"The first goals are still to come.",560,560,30,1240,SOFT,false,HORIZONTAL_ALIGNMENT_CENTER)
		return
	var lines = []
	var marks = {}
	for i in rows.size():
		if c.mode=="player" and rows[i][0]==c.squad()[9].id: marks[i] = LIME
		lines.append([i+1,_mark(c,rows[i][2]),rows[i][1],Tour.club(c,rows[i][2]),rows[i][3]])
	a.table(554,286,1250,[{"title":"#","w":90,"align":1,"display":true,"tone":SOFT},{"kind":"crest","w":80},{"title":"PLAYER","w":500},{"title":"CLUB","w":420,"tone":SOFT},{"title":"GOALS","w":160,"align":1,"display":true}],lines,56,marks)
