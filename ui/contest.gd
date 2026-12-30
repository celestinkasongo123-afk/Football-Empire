extends RefCounted
## Tournament Mode: choice of the competition, the draw, match days, tables, the ladder,
## scorers, the last page and the roll of honour. The rules are in career/contest.gd.

const Style := preload("res://ui/style.gd")
const Contest := preload("res://career/contest.gd")
const LeagueStyle := preload("res://ui/league_style.gd")
const History := preload("res://ui/legacy.gd")
const Pick := preload("res://ui/classics.gd")
const Tour := preload("res://career/tournaments.gd")
const Youth := preload("res://career/youth.gd")
const Grounds := preload("res://world/grounds.gd")
const WHITE := Style.WHITE
const SOFT := Style.SOFT
const GOLD := Style.GOLD
const NAVY := Style.NAVY
static var LIME: Color:
	get: return Style.LIME
const HOUSE := "0c1a3d 1f4488 8effd0 ff5f8a 3"
const NAMES := ["Empire Cup","Summer Cup","Champions Trophy","Friends Cup","Winter Shield","Golden Ball Cup","City Cup","Legends Cup"]
var t := {}	# the open tournament
var plan := {}	# the one that is being set up
var view := "Today"
var up: Callable	# where Escape leads

func brand(key: String, title: String) -> Dictionary:
	var out: Dictionary = LeagueStyle.tournament(key) if LeagueStyle.CUPS.has(key) else LeagueStyle.palette("contest","",HOUSE)
	out.title = title.to_upper()
	return out

func back(a) -> void: up.call() if up.is_valid() else open(a)

func _page(a, key: String, small: String, title: String, back := "Back") -> void:
	up = open.bind(a)
	a.clear("contest")
	a.wear(brand(key,small))
	a.header(title,back)

static func tone(key: String) -> Color: return Color(LeagueStyle.CUPS.get(key,HOUSE).split(" ")[2])

# ---- first page ----

func open(a) -> void:
	_page(a,"","Tournament mode","Tournament mode    /    Real competitions and your own","Main menu")
	up = a.title
	var saves := Contest.saves()
	a.panel(94,214,520,698,"Your tournaments","%d of %d"%[saves.size(),Contest.SLOTS])
	var rows := []
	for i in saves.size():
		var n: int = saves[i]
		var row := Contest.open(n)
		var mine: String = "" if row.is_empty() or row.mine.is_empty() else row.mine[0]
		var b = a.row(row.get("name","Damaged file"),108,274+i*78,492,72,_continue.bind(a,n),func(s,ink,active):
			if row.is_empty():
				Style.text(s,"This file cannot be read",Rect2(24,0,440,72),26,ink)
				return
			if mine != "": a.open_match.emblem(a,s,a.open_match.badge(mine),Rect2(14,10,64,52))
			Style.text(s,row.name,Rect2(94,6,384,36),28,ink,true)
			var words: String = Contest.stage(row) if row.winner == "" else "Won by "+Contest.title(row.winner)
			if row.winner == "" and mine != "" and not Contest.alive(row,mine): words += "   •   you are out"
			Style.text(s,words,Rect2(95,38,384,28),21,ink if active else SOFT)
			if row.winner != "": Style.icon(s,"trophy",Vector2(462,34),30,ink if active else GOLD))
		rows.append(b)
	if saves.is_empty():
		a.paint(94,214,520,698,func(s):
			Style.icon(s,"trophy",Vector2(260,250),120,Color(SOFT,.5))
			Style.prose(s,"Choose a competition on the right. Every tournament is saved after each match and you can have eight at the same time.",Rect2(50,340,420,200),26,SOFT))
	var kinds: Array = Contest.FORMATS.keys()+["Your own"]
	var tiles := []
	for i in kinds.size():
		var kind: String = kinds[i]
		var row: Dictionary = Contest.FORMATS.get(kind,{"brand":"","teams":"4–32","note":"Knockout, groups or a league. You choose who takes part","what":"both"})
		var look := tone(row.brand)
		var b = a.row(kind,632+(i%4)*300,214+(i/4)*234,290,224,prepare.bind(a,kind),func(s,ink,active):
			if not active: Style.slab(s,Rect2(0,0,290,224),Color(look,.22),Color(look,.05),22)
			Style.icon(s,"trophy" if kind != "Your own" else "star",Vector2(46,48),50,ink if active else look)
			Style.text(s,"%s TEAMS"%row.teams,Rect2(88,24,180,28),22,ink if active else look,true)
			Style.text(s,{"nations":"National teams","clubs":"Clubs","both":"Clubs and countries"}[row.what],Rect2(88,50,190,26),20,ink if active else SOFT)
			Style.text(s,kind,Rect2(20,94,254,44),32,ink,true,Style.LEFT,.6)
			Style.prose(s,row.note,Rect2(21,136,250,80),20,ink if active else SOFT,3))
		tiles.append(b)
	for i in tiles.size():
		if i%4 < 3 and i+1 < tiles.size(): a.chain([tiles[i],tiles[i+1]])
	a.button("Roll of honour",930,honours.bind(a),1476,350,72).mark = "trophy"
	a.first = rows[0] if rows.size() else tiles[0]
	a.first.grab_focus()

func _continue(a, n: int) -> void:
	t = Contest.open(n)
	if t.is_empty():
		_ask(a,"This tournament cannot be read. Delete it?",func():
			Contest.remove(n)
			open(a))
		return
	view = "Today"
	main(a)

func _ask(a, words: String, yes: Callable, back := Callable()) -> void:
	_page(a,t.get("brand",""),"Tournament mode","Are you sure?")
	if back.is_valid(): up = back
	a.panel(494,360,932,340,"")
	a.paint(494,360,932,340,func(s): Style.prose(s,words,Rect2(40,40,852,160),32,WHITE))
	var no = a.button("No, go back",600,up,534,410,72)
	a.button("Yes",600,yes,976,410,72)
	no.grab_focus()

# ---- before the draw ----

func prepare(a, kind: String) -> void:
	var own := "n:England"
	if kind != "Your own" and Contest.FORMATS[kind].what == "clubs": own = Contest.choices(kind)[0]
	elif kind != "Your own" and own not in Contest.choices(kind): own = Contest.choices(kind)[0]
	plan = {"kind":kind,"own":own,"name":kind.get_slice(",",0) if kind != "Your own" else NAMES[0],"control":"team","guest":-1,"salt":randi(),
		"form":"Groups","size":16,"what":"Nations","fill":1,"legs":1,"clubs":[]}
	_gather()
	setup(a)

func _gather() -> void:
	plan.clubs = Contest.gather(plan.what,plan.size,plan.fill,plan.own,plan.salt) if plan.kind == "Your own" else Contest.field(plan.kind,plan.own)
	plan.clubs.sort_custom(func(x,y): return Contest.strength(x) > Contest.strength(y))

## Players of the careers on this computer who can come along.
func _guests(a) -> Array:
	var out := []
	for n in a.career.slots("player"):
		var data: Dictionary = Contest.Storage.read(a.career.slot_path("player",n))
		if data.get("rosters") is Array and data.get("club_id") is int and data.club_id < data.rosters.size(): out.append(data.rosters[data.club_id][9])
	return out

func setup(a, focus := 0) -> void:
	var real: bool = plan.kind != "Your own"
	_page(a,Contest.FORMATS[plan.kind].brand if real else "",plan.name,plan.name+"    /    "+("Choose your team" if real else "Make it yours"),"Back")
	var key: String = plan.own
	var guests := _guests(a)
	var men: Array = Contest.squad({},key).slice(0,11)
	var star = guests[plan.guest] if plan.guest >= 0 and plan.guest < guests.size() else men.slice(1).reduce(func(x,y): return x if x.rating >= y.rating else y)
	a.stand(a.open_match.shirts(a,[key,key],0)[0],94,214,400,698,.13,star)
	a.paint(94,214,400,698,func(s):
		a.open_match.emblem(a,s,a.open_match.badge(key),Rect2(20,18,104,98))
		Style.fade(s,Rect2(2,520,396,176),Style.blue("04102a00"),Style.blue("04102af0"),true)
		Style.text(s,Contest.title(key).to_upper(),Rect2(24,592,356,52),42,WHITE,true)
		Style.text(s,"%s   •   %d overall"%[star.name,roundi(Contest.strength(key))],Rect2(25,642,356,32),23,GOLD))
	var rows := []
	var add := func(caption: String, value: String, job: Callable, press = null) -> void:
		var n := rows.size()
		var b = a.button(caption+"    /    "+value,214+n*76,press if press != null else job.bind(1),512,640,68)
		b.nudge = func(by): job.call(by)
		rows.append(b)
	add.call("Your team",Contest.title(key),func(by):
		var list := _candidates()
		_team(a,list[posmod(list.find(plan.own)+by,list.size())]),func():
		Pick.choose(a,_candidates(),plan.own,"Your team",func(k): _team(a,k if k != "" else plan.own)))
	if not real:
		add.call("Name",plan.name,func(by):
			plan.name = NAMES[posmod(NAMES.find(plan.name)+by,NAMES.size())]
			setup(a,1))
		add.call("Form",{"Knockout":"Knockout from the start","Groups":"Groups, then knockout","League":"All against all"}[plan.form],func(by):
			plan.form = Contest.FORMS[posmod(Contest.FORMS.find(plan.form)+by,3)]
			var sizes: Array = Contest.SIZES[plan.form]
			if plan.size not in sizes: plan.size = sizes.reduce(func(x,y): return x if absi(x-plan.size) <= absi(y-plan.size) else y)
			_gather()
			setup(a,2))
		add.call("Teams",str(plan.size),func(by):
			var sizes: Array = Contest.SIZES[plan.form]
			plan.size = sizes[posmod(sizes.find(plan.size)+by,sizes.size())]
			_gather()
			setup(a,3))
		add.call("Who takes part",{"Nations":"Countries","Clubs":"Clubs","Both":"Clubs and countries"}[plan.what],func(by):
			plan.what = Contest.POOLS[posmod(Contest.POOLS.find(plan.what)+by,3)]
			_gather()
			setup(a,4))
		add.call("The others",Contest.FILLS[plan.fill],func(by):
			plan.fill = posmod(plan.fill+by,3)
			plan.salt = randi()
			_gather()
			setup(a,5))
		add.call("Matches against each other","One" if plan.legs == 1 else "Home and away",func(_by):
			plan.legs = 3-plan.legs
			setup(a,6))
	add.call("Guest from a career","Nobody" if plan.guest < 0 or plan.guest >= guests.size() else guests[plan.guest].name,func(by):
		plan.guest = posmod(plan.guest+1+by,guests.size()+1)-1
		setup(a,rows.size()-2))
	add.call("You control","The whole team" if plan.control == "team" else star.name if star.position != "GK" else "The whole team",func(_by):
		plan.control = "star" if plan.control == "team" else "team"
		setup(a,rows.size()-1))
	if real:
		# What kind of competition it is, below the choices.
		var row: Dictionary = Contest.FORMATS[plan.kind]
		a.panel(512,456,640,456,"How it works","",tone(row.brand))
		a.paint(512,456,640,456,func(s):
			var lines := _explain(row)
			for i in lines.size():
				var y := 76+i*62
				Style.slab(s,Rect2(24,y+4,44,44),Color(tone(row.brand),.9),Color(tone(row.brand),.6),6)
				Style.text(s,i+1,Rect2(24,y+4,44,44),28,NAVY,true,Style.CENTRE)
				Style.text(s,lines[i],Rect2(86,y,530,52),25,WHITE,false,Style.LEFT,.7))
	a.panel(1170,214,656,698,"Who takes part","%d teams"%plan.clubs.size())
	var list: Array = plan.clubs
	var wide := 4 if list.size() > 24 else 3
	var h := minf(80,630.0/ceili(list.size()/float(wide)))
	if real:
		a.paint(1170,214,656,698,func(s):
			for i in list.size(): _entry(a,s,list[i],Rect2(16+(i%wide)*(624.0/wide),62+(i/wide)*h,624.0/wide-6,h-5),list[i] == plan.own))
	else:
		for i in list.size():
			var k: String = list[i]
			var b = a.row(Contest.title(k),1186+(i%wide)*(624.0/wide),276+(i/wide)*h,624.0/wide-6,h-5,func():
				if k == plan.own: return
				Pick.choose(a,_candidates().filter(func(x): return x not in plan.clubs),k,"Instead of "+Contest.title(k),func(x):
					if x != "": plan.clubs[plan.clubs.find(k)] = x
					setup(a,0)),func(s,ink,active): _entry(a,s,k,Rect2(0,0,s.size.x,s.size.y),k == plan.own and not active,ink))
			b.disabled = k == plan.own
	var go = a.button("To the draw    →",930,_create.bind(a,guests),1386,440,72)
	go.strong = true
	if not real: a.home.type(a,"Press a team on the right to put another one in its place.",512,948,24,840,SOFT)
	rows.append(go)
	a.first = rows[clampi(focus,0,rows.size()-1)]
	a.first.grab_focus()

func _entry(a, s, key: String, area: Rect2, mine: bool, ink := WHITE) -> void:
	if mine: Style.slab(s,area,Color(LIME,.30),Color(LIME,.08),8)
	else: s.draw_rect(area,Color("ffffff0b"))
	var f := minf(area.size.y*.78,44)
	a.open_match.emblem(a,s,a.open_match.badge(key),Rect2(area.position.x+6,area.position.y+(area.size.y-f)*.5,f*1.2,f))
	Style.text(s,Contest.title(key),Rect2(area.position.x+f*1.2+14,area.position.y,area.size.x-f*1.2-20,area.size.y),30 if area.size.y > 100 else 26 if area.size.y > 60 else 22 if area.size.y > 40 else 19,ink,false,Style.LEFT,.62)

func _candidates() -> Array:
	if plan.kind != "Your own": return Contest.choices(plan.kind)
	return (Contest.pool("nations") if plan.what != "Clubs" else [])+(Contest.pool("clubs") if plan.what != "Nations" else [])

func _team(a, key: String) -> void:
	plan.own = key
	_gather()
	setup(a)

func rules() -> Dictionary:
	if plan.kind != "Your own": return Contest.FORMATS[plan.kind]
	var out := {"teams":plan.size,"what":plan.what.to_lower(),"legs":plan.legs}
	if plan.form == "League": out.merge({"league":true,"twice":plan.legs == 2})
	elif plan.form == "Groups": out.merge({"groups":plan.size/4,"through":2,"thirds":{12:2,24:4}.get(plan.size,0),"twice":plan.legs == 2})
	return out

func _create(a, guests: Array) -> void:
	if plan.kind == "Your own" and plan.own not in plan.clubs: _gather()
	t = Contest.create(plan.name,plan.kind,Contest.FORMATS[plan.kind].brand if plan.kind != "Your own" else "",plan.clubs,rules(),[plan.own],plan.salt)
	if plan.guest >= 0 and plan.guest < guests.size(): t.guest = {"team":plan.own,"p":guests[plan.guest].duplicate(true)}
	t.control = plan.control
	t.slot = Contest.slot()
	if t.slot == 0:
		_full(a)
		return
	Contest.keep(t)
	draw(a)

## All places are taken: one has to go.
func _full(a) -> void:
	_page(a,t.brand,"Tournament mode","No place left    /    Which one may go?")
	var saves := Contest.saves()
	for i in saves.size():
		var row := Contest.open(saves[i])
		a.button("%s    /    %s"%[row.get("name","Damaged file"),Contest.stage(row) if not row.is_empty() else ""],214+i*82,func():
			Contest.remove(saves[i])
			t.slot = saves[i]
			Contest.keep(t)
			draw(a),94,1000,74)

# ---- the draw ----

func draw(a) -> void:
	_page(a,t.brand,t.name,"The draw    /    "+t.name,"Tournament mode")
	up = main.bind(a,"Today")
	var units: Array = t.groups if not t.groups.is_empty() else [t.clubs]
	if t.groups.is_empty() and not t.rounds.is_empty(): units = t.rounds[0].ties.map(func(tie): return [tie.b,tie.a])
	var count: int = units.reduce(func(sum,g): return sum+g.size(),0)
	var each: int = units[0].size()
	var shown := [count if OS.has_environment("FE_TEST") else 0]
	var single := units.size() == 1
	var wide := mini(4,units.size()) if units.size() != 6 else 3
	if units.size() > 12: wide = 4
	var deep := ceili(units.size()/float(wide))
	var box = a.paint(94,214,1732,698,func(s):
		if single:
			for i in count:
				if i >= shown[0]: break
				_entry(a,s,units[0][i],Rect2((i%4)*436,(i/4)*76,424,70),units[0][i] in t.mine)
			return
		var w := 1732.0/wide
		var h := 698.0/deep
		for g in units.size():
			var area := Rect2((g%wide)*w,(g/wide)*h,w-14,h-12)
			Style.slab(s,area,Style.blue("0d2a57f0"),Style.blue("071a3af4"),14)
			var named: bool = not t.groups.is_empty()
			if named: Style.text(s,"GROUP "+"ABCDEFGHIJKL"[g],Rect2(area.position+Vector2(16,4),Vector2(200,34)),26,LIME,true)
			var top := 38.0 if named else 6.0
			var step := (area.size.y-top-6)/each
			for k in each:
				if k*units.size()+g >= shown[0]: continue
				_entry(a,s,units[g][k],Rect2(area.position+Vector2(10,top+k*step),Vector2(area.size.x-20,step-4)),units[g][k] in t.mine))
	if shown[0] < count:
		var move: Tween = box.create_tween()
		move.tween_method(func(n):
			if n != shown[0]:
				shown[0] = n
				box.queue_redraw(),0,count,clampf(count*.16,1.5,6.0))
	var go = a.button("To the tournament    →",930,func():
		if shown[0] < count:
			box.create_tween().kill()
			shown[0] = count
			box.queue_redraw()
		else:
			view = "Today"
			main(a),1346,480,72)
	go.strong = true
	a.first = go
	go.grab_focus()

# ---- while it runs ----

func main(a, tab := "") -> void:
	if tab != "": view = tab
	if t.winner != "" and view == "Today":
		champion(a)
		return
	var tables: bool = not t.days.is_empty()
	if view == "Tables" and not tables: view = "Ladder"
	_page(a,t.brand,t.name,t.name+"    /    "+(Contest.stage(t) if t.winner == "" else "Won by "+Contest.title(t.winner)),"Tournament mode")
	var tabs := [["TODAY" if t.winner == "" else "WINNERS",210,main.bind(a,"Today")]]
	if tables: tabs.append(["TABLES" if not t.groups.is_empty() else "TABLE",210,main.bind(a,"Tables")])
	if not t.format.is_empty(): tabs.append(["LADDER",210,main.bind(a,"Ladder")])
	tabs.append(["SCORERS",220,main.bind(a,"Scorers")])
	var strip: Array = a.home.nav(a,tabs,{"Today":"TODAY","Tables":tabs[1][0] if tables else "","Ladder":"LADDER","Scorers":"SCORERS"}[view])
	for n in a.canvas.get_children(): if n.position.y == 132 and n.size.y <= 60: n.position.y += 72
	match view:
		"Today": _today(a)
		"Tables": _tables(a)
		"Ladder": a.paint(94,280,1732,636,_ladder.bind(a))
		"Scorers": _scorers(a)
	if view != "Today":
		var b = strip[tabs.find_custom(func(x): return x[0].begins_with(view.to_upper().left(5)))]
		a.first = b
		b.grab_focus()
		if t.winner == "": a.button("Matches of today",930,main.bind(a,"Today"),1386,440,72)

func _today(a) -> void:
	var games := Contest.games(t)
	var due := Contest.waiting(t)
	var wide := 3 if games.size() > 16 else 2 if games.size() > 8 else 1
	var deep := ceili(games.size()/float(wide))
	var side := due.size() > 0
	var room := 1160.0 if side else 1732.0
	var w := room/wide
	var h := minf(92,632.0/deep)
	var order := range(games.size())
	order.sort_custom(func(x,y): return int(x in due) > int(y in due) if (x in due) != (y in due) else x < y)
	var tiles := []
	for i in games.size():
		var n: int = order[i]
		var g: Dictionary = games[n]
		var open_: bool = g.score.is_empty()
		var b = a.row("%s against %s"%[Contest.title(g.home),Contest.title(g.away)],94+(i%wide)*w,284+(i/wide)*h,w-10,h-8,look.bind(a,n),func(s,ink,active): _game(a,s,g,ink,active))
		b.disabled = not open_
		if open_: tiles.append(b)
	if side:
		var n: int = due[0]
		var f := Contest.fixture(t,n,0 if games[n].home in t.mine else 1)
		var keys := [games[n].home,games[n].away]
		a.panel(1268,284,558,628,"Your match",f.stage,GOLD)
		a.paint(1268,284,558,628,func(s):
			for k in 2:
				a.open_match.emblem(a,s,a.open_match.badge(keys[k]),Rect2(48 if k == 0 else 356,92,154,140))
				Style.text(s,Contest.title(keys[k]).to_upper(),Rect2(20 if k == 0 else 292,250,246,48),36,LIME if keys[k] in t.mine else WHITE,true,Style.CENTRE,.5)
				Style.text(s,"%d overall"%roundi(Contest.strength(keys[k])),Rect2(20 if k == 0 else 292,296,246,30),22,GOLD,false,Style.CENTRE)
			Style.text(s,"V",Rect2(228,120,102,90),70,SOFT,true,Style.CENTRE)
			var lines := []
			if f.carry != [0,0]: lines.append("First leg %d–%d"%f.carry)
			if f.decider: lines.append("If it is level there are extra time and penalties")
			lines.append("Neutral ground" if f.neutral else "At home" if f.side == 0 else "Away")
			lines.append(_field(f).name)
			for i in lines.size(): Style.text(s,lines[i],Rect2(20,340+i*32,518,32),23,SOFT,false,Style.CENTRE))
		var play = a.button("Play    →",284+528,play_game.bind(a,n,f.side),1288,518,80)
		play.strong = true
		a.first = play
	else: a.first = tiles[0] if tiles.size() else null
	var next = a.button("Simulate this day" if side else "Next day",930,_simulate.bind(a,"day"),884,300,72)
	var more = a.button("To the end" if not Contest.alive(t,t.mine[0]) else "To my next match",930,_simulate.bind(a,"end" if not Contest.alive(t,t.mine[0]) else "mine"),1204,360,72)
	a.button("Delete",930,func(): _ask(a,"Delete the %s? It cannot be brought back."%t.name,func():
		Contest.remove(t.slot)
		t = {}
		open(a),main.bind(a)),1584,242,72)
	a.chain([next,more])
	if a.first == null: a.first = next
	if not side: a.first = next
	a.first.grab_focus()

func _game(a, s, g: Dictionary, ink: Color, active: bool, plain := false) -> void:
	var w: float = s.size.x
	var h: float = s.size.y
	var mid := w*.5
	var small := w < 460
	var f := minf(h-16,46)
	if not active and (g.home in t.mine or g.away in t.mine): Style.fade(s,Rect2(0,0,w,h),Color(LIME,.30),Color(LIME,.05))
	for k in 2:
		var key: String = g.home if k == 0 else g.away
		var gap := 44.0 if small else 62.0
		var x := mid-gap-f*1.3 if k == 0 else mid+gap
		a.open_match.emblem(a,s,a.open_match.badge(key),Rect2(x,(h-f)*.5,f*1.3,f))
		var words := Rect2(8,0,x-18,h) if k == 0 else Rect2(x+f*1.3+10,0,w-x-f*1.3-18,h)
		var lost: bool = g.has("tie") and g.tie.get("winner","") not in ["",key]
		Style.text(s,Contest.title(key),words,20 if small else 27,Color(ink,.5) if lost else LIME if key in t.mine and not active else ink,false,Style.RIGHT if k == 0 else Style.LEFT,.6)
	var kicks: Array = g.tie.get("pens",[]) if g.has("tie") else []
	if g.score.is_empty(): Style.text(s,"v",Rect2(mid-40,0,80,h),26,ink if active else SOFT,false,Style.CENTRE)
	else: Style.text(s,"%d – %d"%g.score,Rect2(mid-60,0 if kicks.is_empty() else -8,120,h),26 if small else 36,ink if active else WHITE,true,Style.CENTRE)
	if not kicks.is_empty(): Style.text(s,"pens %d–%d"%(kicks if g.home == g.tie.a else [kicks[1],kicks[0]]),Rect2(mid-60,h*.62,120,h*.34),16,ink if active else SOFT,false,Style.CENTRE)

## One match: play it for either side, or let it run.
func look(a, n: int) -> void:
	var g: Dictionary = Contest.games(t)[n]
	_page(a,t.brand,t.name,"%s    /    %s v %s"%[Contest.stage(t),Contest.title(g.home),Contest.title(g.away)],"Back")
	up = main.bind(a,"Today")
	var kits: Array = a.open_match.shirts(a,[g.home,g.away],0)
	for k in 2:
		var key: String = [g.home,g.away][k]
		var men: Array = Contest.eleven(key)
		var best = Contest.squad(t,key).slice(1,11).reduce(func(x,y): return x if x.rating >= y.rating else y)
		var x := 94+k*876
		a.stand(kits[k],x,214,360,698,.12,best,.3-k*.6)
		a.panel(x+372,214,484,698,Contest.title(key),"%d overall"%roundi(Contest.strength(key)))
		a.paint(x+372,214,484,698,func(s):
			for i in 11:
				var p: Dictionary = men[i]
				var y := 62+i*57
				if i%2 == 0: s.draw_rect(Rect2(12,y,460,56),Color("ffffff0b"))
				Style.text(s,p.position,Rect2(20,y,52,56),24,LIME,true,Style.CENTRE)
				Style.person(s,p.name,Rect2(84,y,290,56),26,WHITE)
				Style.rating(s,Rect2(394,y+8,66,40),p.rating))
	var row := []
	for k in 2:
		var b = a.button("Play as "+Contest.title([g.home,g.away][k]),930,play_game.bind(a,n,k),442+k*470,452,72)
		b.strong = [g.home,g.away][k] in t.mine
		row.append(b)
	row.append(a.button("Simulate it",930,func():
		Contest.simulate(t,n)
		Contest.settle(t)
		_kept(a),1386,440,72))
	a.chain(row)
	a.first = row[1] if g.away in t.mine else row[0]
	a.first.grab_focus()

func _simulate(a, how: String) -> void:
	var first := true
	while t.winner == "" and (first or how == "end" or how == "mine" and Contest.waiting(t).is_empty()):
		Contest.simulate_step(t)
		first = false
	_kept(a)

func _kept(a) -> void:
	if t.winner != "": Contest.hang(t)
	Contest.keep(t)
	view = "Today"
	main(a)

# ---- tables, ladder, scorers ----

func _tables(a) -> void:
	if t.groups.is_empty():
		var rows := Contest.table(t)
		var wide := 2 if rows.size() > 18 else 1
		var each := ceili(rows.size()/float(wide))
		var h := minf(48,600.0/each)
		a.panel(94,280,1732,636,"")
		a.paint(94,280,1732,636,func(s):
			for k in wide:
				var x := 20.0+k*866
				var w := 1692.0/wide-(20 if wide > 1 else 0)
				_head(s,x,w,2)
				for i in range(k*each,mini(rows.size(),(k+1)*each)): _line(a,s,rows[i],i,Rect2(x,34+(i-k*each)*h,w,h-2),_zone(i,rows.size())))
		return
	var n: int = t.groups.size()
	var wide := 4 if n > 6 else 3 if n > 4 else 2 if n > 1 else 1
	if n == 3: wide = 3
	var deep := ceili(n/float(wide))
	var w := 1732.0/wide
	var h := 636.0/deep
	var best := Contest.thirds(t).slice(0,t.plan.get("thirds",0)).map(func(r): return r.club) if t.plan.get("thirds",0) else []
	a.paint(94,280,1732,636,func(s):
		for g in n:
			var area := Rect2((g%wide)*w,(g/wide)*h,w-12,h-12)
			Style.slab(s,area,Style.blue("0d2a57f0"),Style.blue("071a3af4"),14)
			Style.text(s,"GROUP "+"ABCDEFGHIJKL"[g],Rect2(area.position+Vector2(14,2),Vector2(200,34)),24,LIME,true)
			_head(s,area.position.x+10,area.size.x-20,area.position.y+4)
			var rows := Contest.table(t,g)
			var step := minf(54,(area.size.y-44)/rows.size())
			for i in rows.size(): _line(a,s,rows[i],i,Rect2(area.position.x+10,area.position.y+38+i*step,area.size.x-20,step-3),1 if i < t.plan.through else 2 if rows[i].club in best and rows[i].played > 0 else 0))

func _zone(i: int, count: int) -> int:
	if t.plan.has("phase"): return 1 if i < 8 else 2 if i < 24 else 0
	return 1 if i == 0 else 0

func _head(s, x: float, w: float, y: float) -> void:
	var small := w < 480
	var cols := [["P",.62],["GD",.76],["PTS",.89]] if small else [["P",.52],["W",.60],["D",.67],["L",.74],["GD",.82],["PTS",.91]]
	for c in cols: Style.text(s,c[0],Rect2(x+w*c[1],y,w*.09,26),17,SOFT,false,Style.CENTRE)

func _line(a, s, row: Dictionary, i: int, area: Rect2, zone: int) -> void:
	var mine: bool = row.club in t.mine
	if mine: Style.fade(s,area,Color(LIME,.36),Color(LIME,.07))
	elif i%2 == 0: s.draw_rect(area,Color("ffffff0b"))
	if zone: s.draw_rect(Rect2(area.position,Vector2(4,area.size.y)),LIME if zone == 1 else GOLD)
	var small := area.size.x < 480
	var px := clampi(roundi(area.size.y*.56),17,25)
	Style.text(s,i+1,Rect2(area.position.x+8,area.position.y,30,area.size.y),px,SOFT,false,Style.CENTRE)
	var f := minf(area.size.y-8,34)
	a.open_match.emblem(a,s,a.open_match.badge(row.club),Rect2(area.position.x+42,area.position.y+(area.size.y-f)*.5,f*1.25,f))
	var x := area.position.x+50+f*1.25
	Style.text(s,Contest.title(row.club),Rect2(x,area.position.y,area.position.x+area.size.x*(.61 if small else .51)-x,area.size.y),px,LIME if mine else WHITE,false,Style.LEFT,.6)
	var cols := [[row.played,.62],[("%+d"%row.gd if row.gd else "0"),.76],[row.pts,.89]] if small else [[row.played,.52],[row.wins,.60],[row.draws,.67],[row.losses,.74],[("%+d"%row.gd if row.gd else "0"),.82],[row.pts,.91]]
	for c in cols: Style.text(s,c[0],Rect2(area.position.x+area.size.x*c[1],area.position.y,area.size.x*.09,area.size.y),px+(2 if c == cols[-1] else 0),WHITE if c == cols[-1] else SOFT,c == cols[-1],Style.CENTRE)

func _ladder(s, a) -> void:
	var n: int = t.format.size()
	var first: int = t.rounds[0].ties.size() if not t.rounds.is_empty() else (8 if t.plan.has("phase") else (t.plan.groups*t.plan.through+t.plan.get("thirds",0))/2)
	var w := 1732.0/n
	var count := first
	for r in n:
		Style.text(s,t.format[r][0].to_upper(),Rect2(r*w,0,w-16,30),21,LIME if r < t.rounds.size() else SOFT,true,Style.CENTRE)
		var step := 600.0/count
		for k in count:
			var tie: Dictionary = t.rounds[r].ties[k] if r < t.rounds.size() else {}
			var h := minf(step-6,92)
			var area := Rect2(r*w,34+k*step+(step-h)*.5,w-16,h)
			var mine: bool = not tie.is_empty() and (tie.a in t.mine or tie.b in t.mine)
			Style.slab(s,area,Color(LIME,.22) if mine else Style.blue("0d2a57f0"),Color(LIME,.06) if mine else Style.blue("071a3af4"),6)
			if r < n-1:
				var y := area.get_center().y
				var to := 34+(k/(2 if not (t.format[r][0] == "Play-offs") else 1)+.5)*(600.0/(count/2 if t.format[r][0] != "Play-offs" else count))
				s.draw_polyline(PackedVector2Array([Vector2(area.end.x,y),Vector2(area.end.x+8,y),Vector2(area.end.x+8,to),Vector2(area.end.x+16,to)]),Color(Style.LINE,.5),1.5,true)
			if tie.is_empty(): continue
			if h < 40:
				# Sixteen ties in a column: one line each, with the letters of the scoreboard.
				var codes: Array = a.open_match.codes(a,[tie.a,tie.b])
				var sum := [0,0]
				for l in tie.legs: for q in 2: sum[q] += l[q]
				for side in 2:
					var key: String = tie.a if side == 0 else tie.b
					var gone: bool = tie.get("winner","") not in ["",key]
					a.open_match.emblem(a,s,a.open_match.badge(key),Rect2(area.position.x+(8 if side == 0 else area.size.x-52),area.position.y+3,44,h-6))
					Style.text(s,codes[side],Rect2(area.position.x+(58 if side == 0 else area.size.x-120),area.position.y,62,h),23,Color(SOFT,.55) if gone else LIME if key in t.mine else WHITE,true,Style.LEFT if side == 0 else Style.RIGHT)
				Style.text(s,"v" if tie.legs.is_empty() else "%d–%d"%sum+("p" if tie.has("pens") else ""),Rect2(area.get_center().x-40,area.position.y,80,h),22,WHITE,true,Style.CENTRE)
				continue
			var px := clampi(roundi(h*.36),13,27)
			for side in 2:
				var key: String = tie.a if side == 0 else tie.b
				var y := area.position.y+side*h*.5
				var out: bool = tie.get("winner","") not in ["",key]
				var f := h*.5-5
				a.open_match.emblem(a,s,a.open_match.badge(key),Rect2(area.position.x+6,y+2.5,f*1.4,f))
				Style.text(s,Contest.title(key),Rect2(area.position.x+f*1.4+14,y,area.size.x-f*1.4-96,h*.5),px,Color(SOFT,.55) if out else LIME if key in t.mine else WHITE,false,Style.LEFT,.6)
				var legs: Array = tie.legs.map(func(l): return str(l[side]))
				var words := "  ".join(legs)
				if tie.has("pens"): words += "  (%d)"%tie.pens[side]
				Style.text(s,words,Rect2(area.end.x-86,y,78,h*.5),px,Color(SOFT,.55) if out else WHITE,true,Style.RIGHT)
		if t.format[r][0] != "Play-offs": count = maxi(1,count/2)

func _scorers(a) -> void:
	var rows := Contest.scorers(t,20)
	a.panel(94,280,1732,636,"")
	a.paint(94,280,1732,636,func(s):
		if rows.is_empty(): Style.text(s,"Nobody has scored yet.",Rect2(0,280,1732,50),30,SOFT,false,Style.CENTRE)
		for i in rows.size():
			var area := Rect2(18+(i/10)*852,14+(i%10)*61,840,57)
			if rows[i][1] in t.mine: Style.fade(s,area,Color(LIME,.34),Color(LIME,.06))
			elif i%2 == 0: s.draw_rect(area,Color("ffffff0b"))
			Style.text(s,i+1,Rect2(area.position.x+8,area.position.y,50,57),27,GOLD if i < 3 else SOFT,true,Style.CENTRE)
			a.open_match.emblem(a,s,a.open_match.badge(rows[i][1]),Rect2(area.position.x+66,area.position.y+8,56,41))
			Style.text(s,rows[i][0],Rect2(area.position.x+138,area.position.y,370,57),28,WHITE)
			Style.text(s,Contest.title(rows[i][1]),Rect2(area.position.x+510,area.position.y,220,57),22,SOFT,false,Style.LEFT,.6)
			Style.text(s,rows[i][2],Rect2(area.position.x+740,area.position.y,84,57),36,LIME,true,Style.RIGHT))

# ---- the end ----

func champion(a) -> void:
	Contest.hang(t)
	var own: bool = t.winner in t.mine
	_page(a,t.brand,t.name,t.name+"    /    "+("You have won it" if own else "The winners"),"Tournament mode")
	var tabs := [["WINNERS",220,champion.bind(a)]]
	if not t.days.is_empty(): tabs.append(["TABLES" if not t.groups.is_empty() else "TABLE",210,main.bind(a,"Tables")])
	if not t.format.is_empty(): tabs.append(["LADDER",210,main.bind(a,"Ladder")])
	tabs.append(["SCORERS",220,main.bind(a,"Scorers")])
	view = "Today"
	a.home.nav(a,tabs,"WINNERS")
	for n in a.canvas.get_children(): if n.position.y == 132 and n.size.y <= 60: n.position.y += 72
	var men: Array = Contest.squad(t,t.winner)
	var hero = men.filter(func(p): return p.id == t.get("ball",["","",0])[2])
	a.stand(a.open_match.shirts(a,[t.winner,t.winner],0)[0],94,284,440,628,.14,hero[0] if hero.size() else men[8])
	a.paint(94,284,440,628,func(s):
		Style.fade(s,Rect2(2,470,436,156),Style.blue("04102a00"),Style.blue("04102af0"),true)
		Style.text(s,Contest.title(t.winner).to_upper(),Rect2(24,540,392,60),48,GOLD,true,Style.CENTRE))
	a.panel(552,284,560,628,"")
	a.paint(552,284,560,628,func(s):
		History.trophy(s,Vector2(280,150),1.15)
		Style.text(s,"WINNERS",Rect2(20,300,520,50),44,GOLD,true,Style.CENTRE)
		a.open_match.emblem(a,s,a.open_match.badge(t.winner),Rect2(205,360,150,130))
		if t.get("runner","") != "":
			Style.text(s,"%s v %s"%[t.final,Contest.title(t.runner)] if t.get("final","") != "" else "Second: "+Contest.title(t.runner),Rect2(20,512,520,40),29,WHITE,false,Style.CENTRE)
		Style.text(s,"%d teams   •   %d goals"%[t.clubs.size(),t.scorers.values().reduce(func(sum,r): return sum+r[2],0)],Rect2(20,556,520,34),23,SOFT,false,Style.CENTRE))
	a.panel(1130,284,696,628,"Prizes","",GOLD)
	a.paint(1130,284,696,628,func(s):
		var rows := [["PLAYER OF THE TOURNAMENT",t.get("ball",["–",""]),""],["MOST GOALS",t.get("boot",["–","",0]),"%d goals"%t.boot[2] if t.has("boot") else ""],["BEST GOALKEEPER",t.get("glove",["–",""]),""]]
		for i in 3:
			var y := 66+i*122
			s.draw_rect(Rect2(20,y,656,112),Color("ffffff0c"))
			Style.text(s,rows[i][0],Rect2(40,y+8,440,30),21,GOLD,true)
			if rows[i][1][1] != "": a.open_match.emblem(a,s,a.open_match.badge(rows[i][1][1]),Rect2(40,y+44,72,54))
			Style.text(s,rows[i][1][0],Rect2(128,y+42,400,56),34,WHITE)
			Style.text(s,rows[i][2],Rect2(520,y+42,140,56),26,LIME,true,Style.RIGHT)
		# How far the own team came.
		var lines := []
		for r in t.rounds: for tie in r.ties: if t.mine[0] in [tie.a,tie.b]:
			var first: bool = tie.a == t.mine[0]
			lines.append([r.name,tie.b if first else tie.a,"  ".join(tie.legs.map(func(l): return "%d–%d"%(l if first else [l[1],l[0]])))+("  (%d–%d)"%(tie.pens if first else [tie.pens[1],tie.pens[0]]) if tie.has("pens") else ""),tie.winner == t.mine[0]])
		Style.text(s,"THE WAY OF "+Contest.title(t.mine[0]).to_upper(),Rect2(20,440,656,34),24,LIME,true)
		if lines.is_empty():
			var at := -1
			for g in t.groups.size(): if t.mine[0] in t.groups[g]: at = Contest.table(t,g).find_custom(func(x): return x.club == t.mine[0])
			if at < 0 and not t.days.is_empty(): at = Contest.table(t).find_custom(func(x): return x.club == t.mine[0])
			Style.text(s,"%s in the %s"%[a.home.ordinal(at+1).to_lower(),"group" if t.groups.size() else "table"],Rect2(20,476,656,34),24,SOFT)
		for i in lines.size():
			var y := 474+(i%3)*46+0
			var x := 20+(i/3)*334
			Style.outcome(s,Rect2(x,y+8,28,28),"W" if lines[i][3] else "L")
			a.open_match.emblem(a,s,a.open_match.badge(lines[i][1]),Rect2(x+36,y+6,44,32))
			Style.text(s,lines[i][2],Rect2(x+88,y,236,44),25,WHITE,true))
	var fresh = a.button("New tournament",930,open.bind(a),1046,380,72)
	var wall = a.button("Roll of honour",930,honours.bind(a),1446,380,72)
	wall.mark = "trophy"
	fresh.strong = true
	a.chain([fresh,wall])
	a.first = fresh
	fresh.grab_focus()

func honours(a, page := 0) -> void:
	var list := Contest.honours()
	_page(a,"","Tournament mode","Roll of honour    /    %d tournament%s, %d won by you"%[list.size(),"" if list.size() == 1 else "s",list.filter(func(r): return r.own).size()])
	a.panel(94,214,1732,698,"")
	page = clampi(page,0,maxi(0,(list.size()-1)/9))
	a.paint(94,214,1732,698,func(s):
		if list.is_empty():
			Style.icon(s,"trophy",Vector2(866,260),150,Color(SOFT,.5))
			Style.text(s,"The first name is still missing.",Rect2(0,370,1732,50),32,SOFT,false,Style.CENTRE)
		for i in mini(9,list.size()-page*9):
			var row: Dictionary = list[page*9+i]
			var y := 14+i*75
			if row.own: Style.fade(s,Rect2(14,y,1704,70),Color(GOLD,.26),Color(GOLD,.05))
			elif i%2 == 0: s.draw_rect(Rect2(14,y,1704,70),Color("ffffff0b"))
			Style.icon(s,"trophy",Vector2(54,y+35),42,GOLD if row.own else Color(tone(row.brand),.9))
			Style.text(s,row.name,Rect2(98,y,360,70),29,WHITE,true)
			a.open_match.emblem(a,s,a.open_match.badge(row.winner),Rect2(470,y+8,72,54))
			Style.text(s,Contest.title(row.winner),Rect2(556,y,380,70),31,GOLD if row.own else WHITE,true)
			Style.text(s,("%s v %s"%[row.final,Contest.title(row.runner)] if row.final != "" else "before "+Contest.title(row.runner)) if row.runner != "" else "",Rect2(950,y,400,70),24,SOFT)
			Style.text(s,"%s, %d goals"%[row.boot[0],row.boot[2]] if row.boot.size() else "",Rect2(1364,y,340,70),23,SOFT,false,Style.RIGHT))
	a.button("Back",930,open.bind(a),94,330,72)
	if page > 0: a.button("Later",930,honours.bind(a,page-1),442,320,72)
	if (page+1)*9 < list.size(): a.button("Earlier",930,honours.bind(a,page+1),780,320,72)

# ---- to the pitch ----

## Where a game is played: at the home side, or in the country of the hosts.
func _field(f: Dictionary) -> Dictionary:
	if not f.neutral: return Contest.ground(f.mine if f.side == 0 else f.other)
	var rng := Contest.dice(t,["ground",t.done if not f.final else "final",0 if f.final else f.n])
	if Tour.STAGES.has(t.kind) and f.final:
		var key: String = Tour.STAGES[t.kind][rng.randi()%Tour.STAGES[t.kind].size()]
		return Grounds.profile(key,Contest.title(key))
	var hosts: Array = t.clubs.filter(func(k): return Contest.country(k) and Youth.ARENAS.has(Contest.title(k)))
	if hosts.is_empty():
		var name: String = Grounds.LARGE[rng.randi()%Grounds.LARGE.size()]
		var out: Dictionary = Grounds.profile("",name)
		out.name = name
		out.style = 4
		return out
	var host: String = Contest.title(hosts[Contest.dice(t,["hosts"]).randi()%mini(6,hosts.size())])
	var home: Dictionary = Contest.ground("n:"+host)
	if f.final: return home
	# Clubs of the hosts lend their big stadiums.
	var code: String = str(Youth.COUNTRY.find_key(host))
	var names := [home.name]
	for key in Grounds.NAMES: if key.begins_with(code+".") and Grounds.NAMES[key] in Grounds.LARGE and Grounds.NAMES[key] not in names: names.append(Grounds.NAMES[key])
	var pick: String = names[rng.randi()%names.size()]
	var out: Dictionary = Grounds.profile("",pick)
	out.name = pick
	out.style = 4
	return out

func play_game(a, n: int, side: int) -> void:
	var f := Contest.fixture(t,n,side)
	var keys := [f.mine,f.other]
	var squads := [Contest.squad(t,keys[0]),Contest.squad(t,keys[1])]
	var star := -1
	if t.get("control","team") == "star" and f.mine in t.mine:
		var guest: Dictionary = t.get("guest",{})
		for i in range(1,11):
			if star < 0 or squads[0][i].rating > squads[0][star].rating: star = i
		if guest.get("team","") == f.mine:
			var at: int = squads[0].find_custom(func(p): return p.name == guest.p.name)
			if at > 0 and at < 11: star = at
	var night: String = {"Champions League":"europe","Europa League":"europe"}.get(t.kind,"")
	var host: int = -1 if f.neutral else side
	var story := {"stakes":"final" if f.final else "knockout" if Contest.locate(t)[1] >= 0 else "international" if Contest.country(f.mine) else "group","clubs":keys.map(func(k): return "" if Contest.country(k) else k)}
	if night != "" and not f.final: story.night = night
	if f.carry != [0,0] or f.stage.ends_with("second leg"): story.merge({"leg":2,"carry":f.carry})
	elif f.stage.ends_with("first leg"): story.leg = 1
	var spec := {"open":"contest","key":t.name,"comp":t.name,"label":f.stage.replace(", ","   •   "),"names":keys.map(func(k): return Contest.title(k)),
		"ids":keys.map(func(k): return Contest.index(k)),"badges":keys.map(func(k): return a.open_match.badge(k)),"codes":a.open_match.codes(a,keys),
		"sides":[squads[0].slice(0,11),squads[1].slice(0,11)],"benches":squads,"kits":a.open_match.shirts(a,keys,host),
		"host":host,"ground":_field(f),"star":star,"decider":f.decider,"carry":f.carry,"leg":story.get("leg",0),"final":f.final,
		"brand":brand(t.brand,t.name),"styles":keys.map(func(k): return Contest.style(k)),"story":story,"n":n,"side":side,"keys":keys,
		"over":_over,"back":func(app): main(app,"Today")}
	a.open_match.play(a,spec)

func _over(a, score: Array, kicks: Array) -> void:
	var f: Dictionary = a.cup_fixture
	var goals: Array = f.log.filter(func(e): return e.i >= 0).map(func(e): return [e.name,f.keys[e.side],_id(a,e.i,e.name)])
	var was: int = t.done
	var flip: bool = f.side == 1
	Contest.book(t,f.n,[score[1],score[0]] if flip else score,([kicks[1],kicks[0]] if flip else kicks) if not kicks.is_empty() else [],goals,a.game.extra_period > 0)
	# The other matches of the day are over as well, unless another one is waiting for you.
	if t.done == was and Contest.waiting(t).is_empty(): Contest.simulate_step(t)
	if t.winner != "": Contest.hang(t)
	Contest.keep(t)
	f.title = "FULL TIME"
	f.note = "%s   •   %s"%[t.name,f.label]
	if f.decider:
		f.title = ("WINNERS" if f.won else "RUNNERS-UP") if f.final else "THROUGH" if f.won else "OUT"
		f.note = f.winner+(" win %d–%d on penalties"%[kicks.max(),kicks.min()] if not kicks.is_empty() else " win after extra time" if a.game.extra_period else " win")
		if f.leg == 2 and kicks.is_empty(): f.note += "   •   %d–%d over both matches"%[maxi(score[0]+f.carry[0],score[1]+f.carry[1]),mini(score[0]+f.carry[0],score[1]+f.carry[1])]
	var kind: String = {"World Cup":"World Cup","World Cup, 32 teams":"World Cup","Champions League":"Champions League"}.get(t.kind,"nations" if Contest.country(f.keys[0]) else "cup")
	if t.winner == f.keys[0] and (f.final or t.format.is_empty()): f.prize = {"kind":"league" if t.format.is_empty() else kind,"name":t.name,"title":t.name.to_upper()+" WINNERS","season":0}

func _id(a, i: int, name: String) -> int:
	return int(a.game.lineup[i].id) if a.game.lineup[i].name == name else hash(name)

## The way to the cup in a few lines.
func _explain(row: Dictionary) -> Array:
	var out := ["%d %s, the strongest of each region"%[row.teams,"national teams" if row.what == "nations" else "clubs"]]
	if row.has("phase"): out.append_array(["Eight matches each in one large table","The first eight wait in the round of 16","The next sixteen play for the other places"])
	else:
		out.append("%d groups of %d, %s"%[row.groups,row.teams/row.groups,"home and away" if row.get("twice",false) else "one match against each other"])
		out.append("The first two go on"+(", and the %s best third ones"%{2:"two",4:"four",8:"eight"}[row.thirds] if row.get("thirds",0) else ""))
	out.append("Two legs until the semi-finals" if row.get("legs",1) == 2 else "Then one match decides, if need be with penalties")
	out.append("The final is played on neutral ground")
	return out.slice(0,6)
