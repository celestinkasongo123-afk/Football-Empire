extends "res://ui/cups.gd"
## Youth football: what the player is part of, every youth competition of clubs
## and nations, the best talents of the world and the player's youth record.

const Youth = preload("res://career/youth.gd")
const Academy = preload("res://career/academy.gd")
const PAGES = ["Overview","Clubs","Nations","Talents","Record"]
var nations := false

func _init() -> void:
	Tour = Youth

## The name of the page for the way back. ui/nations.gd has another.
var room := "youth"

func _strip(a, tab: String) -> void:
	var strip = a.home.nav(a,PAGES.map(func(p): return [p.to_upper(),220,show.bind(a,p)]),tab.to_upper())
	a.first = strip[PAGES.find(tab)]
	a.first.grab_focus()

func show(a, tab := "Overview", page := 0) -> void:
	app = a
	var c = a.career
	if tab in ["Clubs","Nations"]:
		nations = tab=="Nations"
		open(a,c.competition_key)
		return
	a.clear("youth")
	a.home.base(a,true)
	a.home.footer(a,"",false,a.home.SUBTABS,1022)
	_strip(a,tab)
	match tab:
		"Overview": _overview(a,c)
		"Talents": _talents(a,c,page)
		"Record": _record(a,c,page)
	if Academy.active(c): a.button("Academy",930,a.academy_ui.show.bind(a),442,330,72)
	a.button("Career hub",930,a.hub,94,330,72)

func back(a) -> void: a.hub()

# ---- overview ----

func _overview(a, c):
	var now: Dictionary = Youth.edition(c)
	var player: bool = c.mode=="player"
	var p: Dictionary = c.squad()[9]
	if player:
		a.stand(a.club_kit(),94,214,420,698,.13,p)
		a.paint(94,214,420,698,func(s):
			Style.fade(s,Rect2(2,470,416,226),Style.blue("04102a00"),Style.blue("04102af4"),true)
			Style.text(s,p.name.to_upper(),Rect2(24,536,372,46),40,WHITE,true)
			Flag.paint(s,Rect2(26,588,42,28),p.nation)
			Style.text(s,"%s   •   Age %d   •   Overall %d"%[p.position,p.age,p.rating],Rect2(80,584,320,34),23,SOFT)
			var caps: Dictionary = p.get("youth_caps",{})
			var x = 26.0
			for age in [18,21,23]:
				var row = caps.get(age,[0,0,0])
				Style.text(s,row[0],Rect2(x,622,60,46),40,LIME if row[0] else Style.MUTE,true)
				Style.text(s,"U%d CAPS"%age,Rect2(x,664,120,24),18,SOFT)
				x += 126)
	else:
		a.panel(94,214,420,698)
		a.paint(94,214,420,698,func(s):
			a.home.paint_crest(s,a.home.index_of(a,c.club_id),Rect2(100,60,220,236))
			Style.text(s,c.club.to_upper(),Rect2(20,320,380,50),42,WHITE,true,Style.CENTRE)
			Style.prose(s,"Your academy plays in these competitions. The teams look after themselves.",Rect2(40,390,340,160),26,SOFT,5))
	# What comes next.
	var next = []
	for t in now.values():
		if t.key=="Under-21 League" and (not player or Academy.active(c) or p.age>21): continue
		var up: Dictionary = Youth.upcoming(c,t)
		if up.is_empty() or up.week<c.week: continue
		var part: Dictionary = Youth.role(c,t)
		if player and p.age>t.age: continue
		next.append({"t":t,"up":up,"part":part})
	next.sort_custom(func(x,y): return x.up.week<y.up.week if x.up.week!=y.up.week else Youth.CLUBS.has(y.t.key) and not Youth.CLUBS.has(x.t.key))
	a.panel(532,214,644,698,"Coming up","Round %d"%c.week)
	if next.is_empty():
		var words = "The draws take place after the first round." if now.is_empty() else "No more youth matches this season."
		a.home.type(a,words,560,540,28,588,SOFT,false,HORIZONTAL_ALIGNMENT_CENTER)
	for i in mini(7,next.size()):
		var row: Dictionary = next[i]
		var t: Dictionary = row.t
		var ready: Dictionary = Youth.fixture(c,t.key)
		var go = a.start_game.bind(c.mode,true,ready) if not ready.is_empty() else _go.bind(a,t.key)
		var b = a.button("%s, %s"%[t.name,row.up.stage],276+i*90,go,548,612,84)
		var tone: Color = Color(a.LeagueStyle.CUPS.get(t.key,"0 0 cbff40 0 0").split(" ")[2])
		b.content = func(s,ink,active):
			s.draw_rect(Rect2(0,0,7,84),tone)
			Style.text(s,row.up.week,Rect2(18,8,60,46),40,ink,true,Style.CENTRE)
			Style.text(s,"ROUND",Rect2(18,52,60,22),17,ink if active else Style.MUTE,false,Style.CENTRE)
			if row.up.other!="": _badge(s,c,row.up.other,Rect2(92,18,54,50))
			else: Style.icon(s,"trophy",Vector2(119,42),38,ink if active else tone)
			Style.text(s,t.name,Rect2(162,8,330 if not ready.is_empty() else 430,38),28,ink,true)
			var rival = Youth.club(c,row.up.other) if row.up.other!="" else "Opponent still open"
			Style.text(s,"%s   •   %s"%[row.up.stage,rival],Rect2(162,46,430 if ready.is_empty() else 330,28),21,ink if active else SOFT)
			if not ready.is_empty():
				Style.chip(s,Rect2(484,24,112,36),"PLAY",Style.NAVY if active else LIME,LIME if active else Style.NAVY,26,true)
			elif player and not row.part["in"]: Style.icon(s,"file",Vector2(584,24),20,ink if active else Style.MUTE)
		if i==0: a.first = b
	# Everything the club or the country takes part in.
	var teams = now.values().filter(func(t): return Youth.mine(c,t)!="" and (Youth.mine(c,t) in t.clubs or Youth.mine(c,t) in t.get("path",[])) and (not player or p.age<=t.age) and not (t.key=="Under-21 League" and Academy.active(c)))
	a.panel(1194,214,632,698,"Your teams","%d competitions"%teams.size())
	a.paint(1194,272,632,636,func(s):
		if teams.is_empty(): Style.prose(s,"Nothing at the moment. Clubs qualify through their league, nations every year.",Rect2(40,240,552,120),27,SOFT,3)
		for i in mini(9,teams.size()):
			var t: Dictionary = teams[i]
			var me = Youth.mine(c,t)
			var y = 2+i*70
			Style.slab(s,Rect2(14,y,604,64),Color("ffffff10"),Color("ffffff06"),14)
			_badge(s,c,me,Rect2(26,y+10,46,43))
			Style.text(s,t.name,Rect2(86,y+4,356,32),25,WHITE)
			var part: Dictionary = Youth.role(c,t)
			var on = Youth.alive(t,me)
			var state = "WINNERS" if t.winner==me else "OUT" if not on or t.winner!="" else Youth.stage(t,mini(t.done,Youth.steps(t)-1)).to_upper()
			Style.text(s,part.why if player and on and t.winner=="" else "%d matches, %d %s"%[t.lines.filter(func(l): return l.appeared).size(),c.Keeper.two(c.squad()[9],c.Keeper.sum(c.squad()[9],t.lines))[0][3],c.Keeper.two(c.squad()[9])[0][0].to_lower()] if player else Youth.team(c,t,me),Rect2(86,y+34,356,26),19,LIME if part["in"] and on and t.winner=="" else SOFT)
			Style.text(s,state,Rect2(440,y,166,64),22,GOLD if t.winner==me else SOFT if not on else WHITE,true,Style.RIGHT))

func _go(a, what: String) -> void:
	nations = Youth.NATIONS.has(what)
	open(a,a.career.competition_key,0,what)

# ---- competitions ----

func open(a, place: String, season := 0, what := "", tab := "", day := -1):
	app = a
	var c = a.career
	league = place
	year = c.season if season==0 else season
	if what!="": nations = Youth.NATIONS.has(what)
	var now: Dictionary = _edition(c,year)
	var items = _items(now)
	if what=="" or not now.has(what):
		what = items[0] if items.size() else ""
		for id in items:
			if Youth.mine(c,now[id]) in now[id].clubs:
				what = id
				break
	key = what
	var t: Dictionary = now.get(key,{})
	view = tab
	step = day
	var views = _views(t)
	if view not in views: view = _start(c,t) if not t.is_empty() else ""
	a.clear(room)
	if key in a.LeagueStyle.CUPS: a.wear(a.LeagueStyle.tournament(key).merged({"title":t.get("name",key).to_upper()},true))
	a.home.base(a,true)
	a.home.footer(a,"",false,a.home.SUBTABS,1022)
	_strip(a,"Nations" if nations else "Clubs")
	_list(a,c,nations)
	a.panel(532,214,1294,734,t.get("name","Competitions"),"",GOLD)
	var side = "%d–%02d%s"%[2025+year,(2026+year)%100,"   •   "+t.get("place",t.host) if t.get("host","")!="" else "" if t.is_empty() or Youth.senior(t) else "   •   U%d"%t.age]
	var from = 604+Style.measure(t.get("name","").to_upper(),32,true)
	a.home.type(a,side,from,228,22,maxf(60,1146-from),SOFT)
	if t.is_empty():
		_empty(a,_waiting(c))
		return
	for i in views.size():
		var b = a.home.tile(a,1158+i*166,221,162,44,open.bind(a,league,year,key,views[i])) if views.size()==4 else a.home.tile(a,1324+i*166,221,162,44,open.bind(a,league,year,key,views[i]))
		if views.size()==4: b.position.x = 1826-166*4+i*166-14
		else: b.position.x = 1826-166*views.size()+i*166-14
		b.caption = views[i].to_upper()
		b.tab = true
		b.current = views[i]==view
		b.accessibility_name = views[i]
	match view:
		"Table":
			if not t.groups.is_empty(): _groups(a,c,t)
			elif t.pre>0: _empty(a,"The groups are drawn after the play-offs%s."%(" in round %d"%t.weeks[0] if not Youth.senior(t) else ""))
			else: _table(a,c,t)
		"Matches": _matches(a,c,t)
		"Knockout": a.paint(532,272,1294,676,_ladder.bind(c,t))
		"Scorers": _scorers(a,c,t)
	if year>=c.season-1:
		var f = Youth.fixture(c,key,year)
		if not f.is_empty(): _play(a,c,f)

func _edition(c, season: int) -> Dictionary: return Youth.edition(c,season)

func _waiting(_c) -> String: return "The draws take place after round 1."

func _items(now: Dictionary) -> Array:
	var order: Array = (Youth.NATIONS if nations else Youth.CLUBS).keys()
	return order.filter(func(id): return now.has(id))

func _name(what: String) -> String: return _edition(app.career,year).get(what,{}).get("name",what)

func _views(t: Dictionary) -> Array:
	if t.is_empty(): return []
	var out = []
	if t.span>0 and (t.has("standing") or not t.has("top")): out.append("Table")
	if not t.has("top"): out.append("Matches")
	if not t.format.is_empty(): out.append("Knockout")
	out.append("Scorers")
	return out

func _start(c, t: Dictionary) -> String:
	if t.has("top"): return "Knockout" if not t.format.is_empty() else "Scorers"
	if t.rounds.is_empty(): return "Matches" if t.pre>0 and t.done<t.pre else "Table"
	return "Knockout" if t.rounds.back().ties.size()<=8 else "Matches"

func _list_title() -> String: return "Nations" if nations else "Clubs"

func _list(a, c, _national: bool):
	var items = _items(_edition(c,year))
	a.panel(94,214,420,734,_list_title(),"%d"%items.size())
	var h = minf(56,530.0/maxf(1,items.size()))
	for i in items.size():
		var id = items[i]
		var t: Dictionary = _edition(c,year)[id]
		var me = Youth.mine(c,t)
		var inside = me!="" and me in t.clubs
		var tone = Color(a.LeagueStyle.CUPS.get(id,"0 0 ffd35c 0 0").split(" ")[2])
		var b = a.row(t.name,108,274+i*(h+4),392,h,open.bind(a,league,year,id),func(s,ink,active):
			Style.icon(s,"globe" if nations else "trophy",Vector2(34,h*.5),27,ink if active else tone)
			Style.text(s,t.name,Rect2(62,0,286,h),24,ink)
			if t.winner!="" and t.winner!="–": _badge(s,c,t.winner,Rect2(350,h*.5-15,32,30))
			elif inside:
				var on = Youth.alive(t,me)
				s.draw_circle(Vector2(366,h*.5),8,(Style.NAVY if active else LIME) if on else Color(ink,.35),true,-1,true))
		b.chosen = id==key
	if c.season>1:
		var pick = a.button("Season    /    %d–%02d"%[2025+year,(2026+year)%100],880,open.bind(a,league,posmod(year,c.season)+1,key),108,392,54)
		pick.nudge = func(by): open(a,league,clampi(year+by,1,c.season),key)

func _play(a, c, f: Dictionary):
	var play = a.button("Play    /    "+f.opponent,960,a.start_game.bind(c.mode,true,f),1230,596,56)
	play.strong = true
	a.first = play
	play.grab_focus()

## Clubs have a badge, countries a flag.
func _badge(s, c, club: String, area: Rect2):
	if Youth.region(club)=="":
		super(s,c,club,area)
		return
	var high = minf(area.size.y*.74,area.size.x/1.5)
	Flag.paint(s,Rect2(area.get_center()-Vector2(high*.75,high*.5),Vector2(high*1.5,high)),club)

func _mark(c, club: String): return club if Youth.region(club)!="" else super(c,club)

func _zones(t: Dictionary) -> Array: return [[1,"Champions",LIME]] if t.format.is_empty() else [[16,"Seeded for the round of 32",LIME],[22,"Round of 32",GOLD]]

func _columns(_t: Dictionary) -> int: return 4

## Two, four or eight groups with three to five teams.
func _groups(a, c, t: Dictionary):
	var me = Youth.mine(c,t)
	var count = t.groups.size()
	var across = 2 if count<=4 else 4
	var down = ceili(count/float(across))
	var wide = 1250.0/across
	var tall = 620.0/down
	a.paint(532,272,1294,676,func(s):
		for g in count:
			var x = 22+(g%across)*wide
			var y = 6+(g/across)*tall
			var rows = Youth.table(t,g)
			var h = minf(56,(tall-54)/rows.size())
			var small = across==4
			Style.text(s,_group_name(t,g),Rect2(x+6,y,200,36),30,GOLD,true)
			for item in ([["P",196],["GD",226],["PTS",262]] if small else [["P",356],["GD",430],["PTS",520]]): Style.text(s,item[0],Rect2(x+item[1],y+8,40 if small else 70,28),17 if small else 21,Style.MUTE,false,Style.CENTRE)
			for i in rows.size():
				var r = rows[i]
				var top = y+40+i*h
				var mine = r.club==me
				var w = wide-22
				if mine: Style.fade(s,Rect2(x,top,w,h-3),Color(LIME,.34),Color(LIME,.05))
				elif i%2==0: s.draw_rect(Rect2(x,top,w,h-3),Color("ffffff0b"))
				s.draw_rect(Rect2(x,top,5,h-3),_tone(t,g,i,r.club))
				_badge(s,c,r.club,Rect2(x+10,top+4,40 if small else 46,h-10))
				Style.text(s,Youth.club(c,r.club),Rect2(x+(54 if small else 68),top,146 if small else 284,h-3),22 if small else 27,LIME if mine else WHITE)
				for item in ([[r.played,196],["%+d"%r.gd if r.gd else "0",226]] if small else [[r.played,356],["%+d"%r.gd if r.gd else "0",430]]): Style.text(s,item[0],Rect2(x+item[1],top,40 if small else 70,h-3),20 if small else 26,SOFT,false,Style.CENTRE)
				Style.text(s,r.pts,Rect2(x+(262 if small else 520),top,40 if small else 70,h-3),28 if small else 36,LIME if mine else WHITE,true,Style.CENTRE)
		Style.text(s,_legend(t),Rect2(28,634,1230,34),23,SOFT))

func _group_name(_t: Dictionary, g: int) -> String: return "GROUP "+"ABCDEFGHIJKL"[g]
func _tone(_t: Dictionary, _g: int, i: int, _club: String) -> Color: return LIME if i<2 else Color(Style.MUTE,.5)
func _legend(_t: Dictionary) -> String: return "The first two of each group reach the knockout rounds."

func _scorers(a, c, t: Dictionary):
	var rows = Youth.scorers(t,10)
	if rows.is_empty():
		super(a,c,t)
		return
	a.paint(554,286,1250,640,func(s):
		for item in [["#",0,80],["PLAYER",170,400],["TEAM",620,300],["GOALS",1080,150]]: Style.text(s,item[0],Rect2(item[1],0,item[2],34),21,Style.MUTE,false,Style.CENTRE if item[0] in ["#","GOALS"] else Style.LEFT)
		for i in rows.size():
			var y = 38+i*58
			var own = c.mode=="player" and rows[i][0]==c.squad()[9].id
			if own: Style.fade(s,Rect2(0,y,1250,55),Color(LIME,.34),Color(LIME,.05))
			elif i%2==0: s.draw_rect(Rect2(0,y,1250,55),Color("ffffff0b"))
			var ink = LIME if own else WHITE
			Style.text(s,i+1,Rect2(0,y,80,55),32,SOFT,true,Style.CENTRE)
			_badge(s,c,rows[i][2],Rect2(94,y+6,50,43))
			Style.text(s,rows[i][1],Rect2(170,y,430,55),28,ink)
			Style.text(s,Youth.club(c,rows[i][2]),Rect2(620,y,440,55),26,SOFT)
			Style.text(s,rows[i][3],Rect2(1080,y,150,55),38,ink,true,Style.CENTRE))

# ---- talents ----

func _talents(a, c, page: int):
	var rows: Array = Youth.talents(c,40)
	var kit_of = func(row): return a.news_ui.Pictures.colours(a,row.club).kit
	a.panel(94,214,540,698,"World talent of the year","Under 22",GOLD)
	var past: Dictionary = c.legacy.get("talents",{})
	var card = a.paint(94,274,540,634,func(s):
		for i in mini(3,rows.size()):
			var r = rows[i]
			var y = 4+i*146
			var tone = [GOLD,Color("c9d4e6"),Color("d08a4e")][i]
			Style.slab(s,Rect2(16,y,508,138),Color(tone,.26),Color(tone,.05),20)
			var who = a.Newsroom.person(c,r.id)
			if not who.is_empty(): a.Face.paint(s,Rect2(24,y+4,130,130),a.faces,who,kit_of.call(r))
			Style.text(s,i+1,Rect2(166,y+8,50,56),54,tone,true)
			Style.text(s,r.name.to_upper(),Rect2(212,y+10,300,44),36,WHITE,true)
			Style.text(s,r.club,Rect2(213,y+52,300,28),22,SOFT)
			Flag.paint(s,Rect2(213,y+90,39,26),r.nation)
			Style.text(s,"Age %d"%r.age,Rect2(264,y+86,110,34),23,SOFT)
			Style.rating(s,Rect2(420,y+84,84,38),r.rating,Color.TRANSPARENT,30)
		var y = 452
		Style.text(s,"WINNERS SO FAR",Rect2(26,y,300,30),22,GOLD,true)
		var years = past.keys()
		years.sort()
		years.reverse()
		if years.is_empty(): Style.text(s,"The first prize is given at the end of this season.",Rect2(26,y+34,490,34),22,SOFT)
		for i in mini(4,years.size()):
			var r = past[years[i]][0]
			Style.text(s,"%d–%02d"%[2025+years[i],(2026+years[i])%100],Rect2(26,y+34+i*34,100,32),22,Style.MUTE)
			Style.person(s,r.name,Rect2(130,y+34+i*34,230,32),23,WHITE)
			Style.text(s,r.club,Rect2(364,y+34+i*34,160,32),20,SOFT,false,Style.RIGHT))
	a.follow_faces(card)
	a.panel(652,214,1174,698,"The ranking","Overall, promise and this season")
	var start = 3 if page==0 else page*10
	var shown = rows.slice(page*10,(page+1)*10)
	var me = rows.filter(func(r): return c.mode=="player" and r.id==c.squad()[9].id)
	if me.size() and me[0] not in shown and c.squad()[9].age<=21: shown = shown.slice(0,9)+[me[0]]
	var list = a.paint(652,272,1174,636,func(s):
		for item in [["AGE",706],["POS",770],["OVR",846],["CAN BE",922],["G",1010],["A",1060]]: Style.text(s,item[0],Rect2(item[1],2,86 if item[0]=="CAN BE" else 70,28),19,Style.MUTE,false,Style.CENTRE)
		for i in shown.size():
			var r = shown[i]
			var y = 32+i*59
			var own = me.size() and r==me[0]
			if own: Style.fade(s,Rect2(16,y,1142,56),Color(LIME,.34),Color(LIME,.05))
			elif i%2==0: s.draw_rect(Rect2(16,y,1142,56),Color("ffffff0b"))
			var ink = LIME if own else WHITE
			Style.text(s,r.place,Rect2(18,y,62,56),32,ink if own else SOFT,true,Style.CENTRE)
			var who = a.Newsroom.person(c,r.id)
			if not who.is_empty(): a.Face.paint(s,Rect2(86,y+1,54,54),a.faces,who,kit_of.call(r))
			Style.person(s,r.name,Rect2(152,y,270,56),26,ink)
			var id: int = a.Newsroom.locate(c,r.club)
			if id>=0: a.home.paint_crest(s,id,Rect2(430,y+9,37,39))
			Style.text(s,r.club,Rect2(478,y,176,56),22,SOFT)
			Flag.paint(s,Rect2(664,y+16,36,24),r.nation)
			for fact in [[r.age,706],[r.position,770]]: Style.text(s,fact[0],Rect2(fact[1],y,70,56),24,SOFT,false,Style.CENTRE)
			Style.rating(s,Rect2(850,y+10,62,36),r.rating,Color.TRANSPARENT,27)
			Style.text(s,"%d+"%(maxi(r.potential,r.rating)/5*5),Rect2(930,y,70,56),25,GOLD if r.potential>=88 else SOFT,true,Style.CENTRE)
			Style.text(s,r.goals,Rect2(1010,y,70,56),25,WHITE,false,Style.CENTRE)
			Style.text(s,r.assists,Rect2(1060,y,70,56),25,WHITE,false,Style.CENTRE))
	a.follow_faces(list)
	if page>0: a.button("Previous",930,show.bind(a,"Talents",page-1),1158,326,72)
	if (page+1)*10<rows.size(): a.button("Next",930,show.bind(a,"Talents",page+1),1500,326,72)

# ---- the player's youth record ----

func _record(a, c, page: int):
	var rows: Array = Youth.record(c).filter(func(l): return l.appeared) if c.mode=="player" else []
	_honours(a,c,Youth.honours(c,false),"Youth honours","Youth trophies and top scorer prizes will stand here and in your cabinet.",274)
	_lines(a,c,rows,page,"Youth matches","Your first youth cup or international match will be listed here.")

## Trophies and prizes on the left of a record page, from `top` downwards.
func _honours(a, _c, won: Array, title: String, words: String, top: int):
	a.panel(94,top-60,540,972-top,title,"%d"%won.size(),GOLD)
	var room = (908-top)/68
	a.paint(94,top,540,908-top,func(s):
		if won.is_empty():
			History.trophy(s,Vector2(270,190 if room>6 else 120),1.05 if room>6 else .7)
			Style.prose(s,words,Rect2(60,390 if room>6 else 250,420,110),26,SOFT,3)
		for i in mini(room,won.size()):
			var h = won[i]
			var y = 4+i*68
			Style.slab(s,Rect2(16,y,508,62),Color(GOLD,.16),Color(GOLD,.03),14)
			Style.icon(s,"ball" if h.kind=="boot" else "medal" if h.kind=="award" else "trophy",Vector2(50,y+31),34,GOLD)
			Style.text(s,h.name,Rect2(84,y+4,340,32),24,WHITE)
			Style.text(s,"%s   •   %s"%[h.club,h.note],Rect2(84,y+33,340,24),18,SOFT)
			Style.text(s,"%d–%02d"%[2025+h.season,(2026+h.season)%100],Rect2(420,y,92,62),22,SOFT,false,Style.RIGHT))

## The matches of the player for a youth team or the country.
func _lines(a, c, rows: Array, page: int, title: String, words: String):
	a.panel(652,214,1174,698,title,"%d matches, %s"%[rows.size(),c.Keeper.line(c.squad()[9],c.Keeper.sum(c.squad()[9],rows),", ")])
	var short: Array = c.Keeper.two(c.squad()[9])
	var shown = rows.slice(page*10,(page+1)*10)
	a.paint(652,272,1174,636,func(s):
		if shown.is_empty(): Style.text(s,words,Rect2(40,260,1094,40),28,SOFT,false,Style.CENTRE)
		for item in ([["ROUND",22],["COMPETITION",130],["OPPONENT",560],["SCORE",880],[short[0][2],976],[short[1][2],1026],["RATING",1070]] if shown.size() else []): Style.text(s,item[0],Rect2(item[1],2,200,28),19,Style.MUTE)
		for i in shown.size():
			var l = shown[i]
			var y = 32+i*59
			if i%2==0: s.draw_rect(Rect2(16,y,1142,56),Color("ffffff0b"))
			Style.text(s,_when(l),Rect2(24,y,100,56),21,SOFT)
			Style.text(s,l.competition,Rect2(130,y+4,410,30),24,GOLD if l.title else WHITE)
			Style.text(s,l.stage if l.get("senior",false) else "%s   •   %s U%d"%[l.stage,l.club,l.age],Rect2(130,y+31,410,22),17,SOFT)
			var id = l.opponent if l.nations else (c.Universe.keys[a.Newsroom.locate(c,l.opponent)] if a.Newsroom.locate(c,l.opponent)>=0 else "")
			if id!="": _badge(s,c,id,Rect2(552,y+8,46,40))
			Style.text(s,l.opponent,Rect2(610,y,220,56),23,WHITE)
			Style.outcome(s,Rect2(840,y+14,28,28),"W" if l.won else "D" if l.gf==l.ga and not l.over else "L")
			Style.text(s,"%d–%d"%[l.gf,l.ga],Rect2(880,y,80,56),29,WHITE,true)
			for k in 2:
				var n: int = c.Keeper.two(c.squad()[9],l)[k][3]
				Style.text(s,n,Rect2(976+k*50,y,40,56),26,LIME if n else Style.MUTE,true)
			Style.rating(s,Rect2(1074,y+10,70,36),"%.1f"%l.rating,Style.score(l.rating),26))
	if page>0: a.button("Newer",930,show.bind(a,"Record",page-1),1158,326,72)
	if (page+1)*10<rows.size(): a.button("Older",930,show.bind(a,"Record",page+1),1500,326,72)

## Round of a line, or the summer it was played in.
func _when(l: Dictionary) -> String: return "S%d R%02d"%[l.season,l.week] if not l.get("summer",false) else "June %d"%(2026+l.season)
