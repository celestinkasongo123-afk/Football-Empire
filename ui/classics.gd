extends RefCounted
## Great Matches: the album with every match, the page before one, the goals on the pitch
## and what came of it. Also the page for a match of one's own making.

const Style := preload("res://ui/style.gd")
const Rules := preload("res://career/classics.gd")
const Contest := preload("res://career/contest.gd")
const Grounds := preload("res://world/grounds.gd")
const Styles := preload("res://game/styles.gd")
const WHITE := Style.WHITE
const SOFT := Style.SOFT
const GOLD := Style.GOLD
const NAVY := Style.NAVY
static var LIME: Color:
	get: return Style.LIME
const LOOK := "1d1710 4a3a22 ffd98a c98a3c 2"
const ALBUM := ["World Cup","Europe","World","Clubs"]
const TAKES := ["Win","Do not lose","Win by two","Score three more","Concede nothing"]
const OWN_GOALS := [["win"],["draw"],["margin",2],["score",3],["clean"]]
var tab := "World Cup"
var at := {}	# the match last looked at, by tab
var which := 0	# side
var lone := false	# only the star
var spec := {}	# a match of one's own making
var up: Callable	# where Escape leads

func brand(title := "GREAT MATCHES") -> Dictionary: return preload("res://ui/league_style.gd").palette("classics",title,LOOK)

func back(a) -> void: up.call() if up.is_valid() else a.title()

func _page(a, title: String) -> void:
	up = open.bind(a)
	a.clear("classics")
	a.wear(brand())
	a.header(title)

static func solid(s, at: Vector2, r: float, tone: Color) -> void:
	var points := PackedVector2Array()
	for i in 10: points.append(at+Vector2(sin(i*PI/5),-cos(i*PI/5))*(r if i%2 == 0 else r*.44))
	s.draw_colored_polygon(points,tone)
	points.append(points[0])
	s.draw_polyline(points,tone,1.2,true)

static func stars(s, x: float, y: float, r: float, got: int, of := 3, tone := GOLD) -> void:
	for i in of:
		if i < got: solid(s,Vector2(x+i*r*2.2,y),r,tone)
		else: s.draw_circle(Vector2(x+i*r*2.2,y),r*.34,Color(tone,.35),true,-1,true)

# ---- the album ----

func open(a, where := "") -> void:
	if where != "": tab = where
	var all: Array = Rules.all()
	var total := Rules.total()
	_page(a,"Great matches    /    %d of %d stars   •   %s"%[total,all.size()*6,Rules.rank(total)])
	up = a.title
	var strip: Array = a.home.nav(a,[["WORLD CUP",250,open.bind(a,"World Cup")],["EUROPE",210,open.bind(a,"Europe")],["WORLD",200,open.bind(a,"World")],["CLUBS",190,open.bind(a,"Clubs")],["MAKE YOUR OWN",330,own.bind(a)]],{"World Cup":"WORLD CUP","Europe":"EUROPE","World":"WORLD","Clubs":"CLUBS"}[tab])
	for b in strip: b.position.y += 72
	a.canvas.get_children().filter(func(n): return n not in strip and n.position == Vector2(94,132) and n.size.y <= 60).map(func(n): n.position.y += 72)
	var list := all.filter(func(m): return m.group == tab)
	var tiles := []
	var wide := 5
	var h := 98.0 if list.size() > 25 else 108.0 if list.size() > 15 else 132.0
	for i in list.size():
		var m: Dictionary = list[i]
		var got := [Rules.got(m.key,0),Rules.got(m.key,1)]
		var b = a.row("%s, %d. %s %s"%[m.title,m.year,m.teams[0].name,m.teams[1].name],94+(i%wide)*348,284+(i/wide)*(h+(6 if list.size() > 25 else 8)),340,h,detail.bind(a,m.key),func(s,ink,active):
			var quiet: Color = ink if active else SOFT
			Style.text(s,str(m.year),Rect2(18,8,90,44),36,ink if active else GOLD,true)
			for side in 2: stars(s,250 if side == 0 else 250,24+side*19,7,got[side],3,ink if active else GOLD)
			Style.text(s,m.title,Rect2(18,h*.40,310,32),25,ink,false,Style.LEFT,.62)
			for side in 2: a.open_match.emblem(a,s,Rules.badge(m,side),Rect2(112+side*62,9,48,42))
			Style.text(s,"%s  %d–%d  %s"%[m.teams[0].name,m.score[0],m.score[1],m.teams[1].name],Rect2(18,h-37,310,28),20,quiet,false,Style.LEFT,.6))
		b.set_meta("key",m.key)
		b.focus_entered.connect(func(): at[tab] = m.key)
		tiles.append(b)
	for i in tiles.size():
		if i%wide < wide-1 and i+1 < tiles.size(): a.chain([tiles[i],tiles[i+1]])
	var last := tiles.find_custom(func(b): return b.get_meta("key") == at.get(tab,""))
	a.first = tiles[maxi(0,last)]
	a.first.grab_focus()
	a.button("Main menu",930,a.title,94,330,72)
	var next := Rules.next_rank(total)
	a.paint(1000,930,826,72,func(s):
		Style.text(s,"%s   •   next rank with %d stars"%[Rules.rank(total),next] if next else Rules.rank(total),Rect2(0,0,826,36),25,SOFT,false,Style.RIGHT)
		Style.meter(s,Rect2(426,46,400,12),float(total)/maxf(1,next if next else 312),GOLD))

# ---- one match ----

func _goals(s, m: Dictionary, side: int, area: Rect2, done := []) -> void:
	for i in 3:
		var y := area.position.y+i*58
		var ok: bool = i < done.size() and done[i] == 1
		if ok: solid(s,Vector2(area.position.x+20,y+22),16,GOLD)
		else: Style.icon(s,"star",Vector2(area.position.x+20,y+22),34,Color(GOLD,.55))
		Style.text(s,Rules.words(m.goals[side][i],m.teams[side].star),Rect2(area.position.x+52,y,area.size.x-60,44),27,WHITE)

func detail(a, key: String, side := -1) -> void:
	var m := Rules.find(key)
	if side >= 0: which = side
	at[m.group] = key
	_page(a,m.title+"    /    "+m.occasion)
	var team: Dictionary = m.teams[which]
	var kits := Rules.kits(m,which)
	var men := Rules.side(m,which)
	var star: Dictionary = men[team.star_at]
	a.stand(kits[0],94,214,420,698,.16,star)
	a.paint(94,214,420,698,func(s):
		Style.fade(s,Rect2(2,500,416,196),Style.blue("04102a00"),Style.blue("04102af0"),true)
		Style.text(s,star.name.to_upper(),Rect2(24,572,372,54),42,WHITE,true)
		Style.text(s,"%s   •   %d"%[star.position,star.rating],Rect2(25,626,372,32),24,GOLD))
	a.panel(532,214,732,698,"")
	a.paint(532,214,732,698,func(s):
		var day: PackedStringArray = m.date.split("-")
		Style.text(s,"%d %s %d"%[int(day[2]),["January","February","March","April","May","June","July","August","September","October","November","December"][int(day[1])-1],m.year],Rect2(28,18,400,40),30,GOLD,true)
		Style.text(s,m.ground,Rect2(330,18,374,40),25,SOFT,false,Style.RIGHT)
		Style.slab(s,Rect2(20,72,692,190),Style.blue("05163696"),Style.blue("051636e6"),30)
		for k in 2:
			a.open_match.emblem(a,s,Rules.badge(m,k),Rect2(52 if k == 0 else 562,88,118,104))
			Style.text(s,m.teams[k].name.to_upper(),Rect2(28 if k == 0 else 478,200,226,46),32,LIME if k == which else WHITE,true,Style.CENTRE,.5)
		Style.text(s,"%d – %d"%m.score,Rect2(246,96,240,96),88,WHITE,true,Style.CENTRE)
		Style.chip(s,Rect2(296,204,140,36),"KICK-OFF" if m.minute == 0 else "EXTRA TIME" if m.minute >= 90 else "MINUTE %d"%m.minute,LIME,NAVY,24,true)
		var carry := "First leg %d–%d"%m.carry if m.has("carry") and m.carry != [0,0] else "First leg 0–0" if m.has("carry") else ""
		if carry != "": Style.text(s,carry,Rect2(246,240,240,24),19,SOFT,false,Style.CENTRE)
		# Who has scored so far, each under their own team.
		var rows := [0,0]
		for goal in m.get("before",[]):
			var k: int = int(goal[1])
			Style.text(s,"%s  %d′"%[goal[2],int(goal[0])],Rect2(40 if k == 0 else 392,272+rows[k]*27,300,28),21,SOFT,false,Style.LEFT if k == 0 else Style.RIGHT)
			rows[k] += 1
		var top := 284+maxi(rows[0],rows[1])*27
		var used := Style.prose(s,m.text[0],Rect2(30,top,672,200),28,WHITE)+top-286
		s.draw_rect(Rect2(30,316+used,672,2),Color(GOLD,.35))
		Style.text(s,"WHAT REALLY HAPPENED",Rect2(30,330+used,500,36),24,GOLD,true)
		Style.prose(s,m.text[1] if Rules.seen(key) else "You can read it here after you have played the match.",Rect2(30,370+used,672,200),25,SOFT if Rules.seen(key) else Color(SOFT,.6)))
	a.panel(1282,214,544,698,"Your three goals","",GOLD)
	var got := Rules.got(key,which)
	a.paint(1282,214,544,698,func(s):
		_goals(s,m,which,Rect2(24,76,500,180))
		stars(s,414,34,13,got)
		Style.text(s,"The first one has to be reached.",Rect2(28,250,480,30),21,SOFT))
	var flip = a.button("Side    /    "+team.name,510,detail.bind(a,key,1-which),1300,508,66)
	flip.nudge = func(_by): detail(a,key,1-which)
	flip.mark = "swap"
	var men_of = a.button("You are    /    "+(team.star if lone else "The whole team"),586,_alone.bind(a,key),1300,508,66)
	men_of.nudge = func(_by): _alone(a,key)
	men_of.mark = "person"
	var hard = a.button("Difficulty    /    "+a.options.values().difficulty,662,_harder.bind(a,key,1),1300,508,66)
	hard.nudge = func(by): _harder(a,key,by)
	hard.mark = "chart"
	var line = a.button("Both line-ups",738,lineups.bind(a,key),1300,508,66)
	line.mark = "tactics"
	var go = a.button("Change history    →" if got == 0 else "Play again    →",822,start.bind(a,key),1300,508,76)
	go.strong = true
	a.first = go
	go.grab_focus()
	a.button("All matches",930,open.bind(a,m.group),94,330,72)
	var list: Array = Rules.all().filter(func(n): return n.group == m.group)
	var n := list.find(m)
	a.button("Previous",930,detail.bind(a,list[n-1].key,0),900,300,72)
	a.button("Next",930,detail.bind(a,list[(n+1)%list.size()].key,0),1212,300,72)

func _alone(a, key: String) -> void:
	lone = not lone
	detail(a,key)

func _harder(a, key: String, by: int) -> void:
	a.options.change(a,"difficulty",false,by)
	detail(a,key)

func lineups(a, key: String) -> void:
	var m := Rules.find(key)
	_page(a,"Line-ups    /    %s, %d"%[m.title,m.year])
	up = detail.bind(a,key)
	for k in 2:
		var men := Rules.side(m,k)
		var kit: Dictionary = Rules.kits(m,k)[0]
		var x := 94+k*875
		a.panel(x,214,857,698,m.teams[k].name)
		var box = a.paint(x,214,857,698,func(s):
			for i in 11:
				var p: Dictionary = men[i]
				var y := 64+i*57
				var out: bool = m.teams[k].players[i].get("off",false)
				if i%2 == 0: s.draw_rect(Rect2(14,y,829,56),Color("ffffff0b"))
				a.Face.paint(s,Rect2(92,y,56,56),a.faces,p,kit)
				Style.text(s,p.shirt,Rect2(22,y,58,56),32,GOLD,true,Style.CENTRE)
				Style.text(s,p.name,Rect2(166,y,430,56),29,WHITE if not out else Color(SOFT,.6))
				Style.text(s,"Sent off" if out else p.position,Rect2(600,y,120,56),24,Style.CORAL if out else SOFT,false,Style.CENTRE)
				if not out: Style.rating(s,Rect2(750,y+8,74,40),p.rating))
		a.follow_faces(box)
	a.button("Back",930,detail.bind(a,key),94,330,72)

## Everything the match needs, for a great match or one of one's own.
func fixture(a, m: Dictionary, side: int) -> Dictionary:
	var other := 1-side
	var team: Dictionary = m.teams[side]
	var score: Array = m.score if side == 0 else [m.score[1],m.score[0]]
	var carry: Array = m.get("carry",[0,0]) if side == 0 else [m.get("carry",[0,0])[1],m.get("carry",[0,0])[0]]
	return {"open":"classic","key":m.title,"match":m.key,"which":side,"comp":m.occasion,"label":"","names":[team.name,m.teams[other].name],
		"ids":[-1,-1],"badges":[Rules.badge(m,side),Rules.badge(m,other)],"codes":[_code(team),_code(m.teams[other])],
		"sides":[Rules.side(m,side),Rules.side(m,other)],"numbered":true,"kits":Rules.kits(m,side),"off":[Rules.gone(m,side),Rules.gone(m,other)],
		"before":m.get("before",[]).map(func(g): return [int(g[0]),int(g[1]) if side == 0 else 1-int(g[1]),g[2]]),"host":0,"ground":Rules.ground(m),"star":team.star_at if lone else -1,"star_name":team.star,"minute":m.minute,"score":score,
		"decider":m.rule in ["cup","aggregate"],"carry":carry if m.rule == "aggregate" else [0,0],"leg":2 if m.rule == "aggregate" else 0,
		"pace":Rules.pace(m),"ease":.45,"goals":m.goals[side],"brand":brand(m.occasion.to_upper()),"old":true,"story":{"stakes":"final" if m.occasion.ends_with("final") and not "semi" in m.occasion and not "quarter" in m.occasion else "knockout","clubs":["",""]},
		"live":_live,"tally":_tally,"over":_over,"back":func(app): detail(app,m.key,side)}

func _code(team: Dictionary) -> String:
	if team.name == "Soviet Union": return "URS"
	if team.name == "West Germany": return "FRG"
	if team.has("club"): return {"Arsenal":"ARS","Inter Milan":"INT","AC Milan":"MIL","Real Madrid":"RMA","Atlético Madrid":"ATM","Manchester United":"MUN","Manchester City":"MCI","Paris Saint-Germain":"PSG","Queens Park Rangers":"QPR","Eintracht Frankfurt":"SGE","Tottenham Hotspur":"TOT","Bayern Munich":"FCB","River Plate":"RIV","Leicester City":"LEI"}.get(team.name,team.name.left(3).to_upper())
	return preload("res://career/nations.gd").code(team.name)

func start(a, key: String) -> void:
	a.open_match.play(a,fixture(a,Rules.find(key),which))

# ---- on the pitch and after it ----

func _live(a):
	var f: Dictionary = a.cup_fixture
	return a.paint(56,842,420,132,func(s):
		if not is_instance_valid(a.game): return
		var x := Rules.now(a.game,f)
		Style.slab(s,Rect2(0,0,420,132),Style.blue("1d1710d8"),Style.blue("1d1710a8"),14)
		for i in f.goals.size():
			var how := Rules.state(f.goals[i],x)
			var tone: Color = LIME if how == 1 else Style.CORAL if how < 0 else WHITE
			if how == 1: solid(s,Vector2(24,24+i*42),12,tone)
			else: Style.icon(s,"cross" if how < 0 else "target",Vector2(24,24+i*42),24,tone)
			Style.text(s,Rules.words(f.goals[i],f.star_name),Rect2(48,2+i*42,362,42),23,tone if how != 0 else WHITE))

func _over(a, score: Array, kicks: Array) -> void:
	var f: Dictionary = a.cup_fixture
	f.shot_out = not kicks.is_empty()
	var x := Rules.now(a.game,f,true)
	f.done = f.goals.map(func(goal): return Rules.state(goal,x))
	f.stars = Rules.stars(f.goals,x)
	if f.open == "classic":
		var m := Rules.find(f.match)
		Rules.reach(f.match,f.which,f.stars,a.options.difficulty)
		f.title = "HISTORY CHANGED" if f.stars > 0 else "NOT THIS TIME"
		f.note = "In %d:  %s"%[m.year,m.text[1]]
	else:
		f.title = "WELL DONE" if f.stars > 0 else "NOT THIS TIME"
		f.note = "%d – %d from minute %d"%[score[0],score[1],int(f.get("minute",0))]

func _tally(a) -> void:
	var f: Dictionary = a.cup_fixture
	a.paint(1010,944,816,72,func(s):
		Style.panel(s,Rect2(0,0,816,72),"","",GOLD,18)
		var cell: float = 640.0/f.goals.size()
		for i in f.goals.size():
			var ok: bool = f.done[i] == 1
			if ok: solid(s,Vector2(24+i*cell,36),12,GOLD)
			else: Style.icon(s,"cross",Vector2(24+i*cell,36),24,Style.CORAL)
			Style.text(s,Rules.words(f.goals[i],f.star_name),Rect2(42+i*cell,8,cell-50,56),22,WHITE if ok else SOFT,false,Style.LEFT,.55)
		stars(s,690,36,17,f.stars,f.goals.size()))

# ---- one's own ----

func own(a, focus := 0) -> void:
	if spec.is_empty(): spec = {"a":"n:England","b":"n:Germany","minute":60,"score":[0,1],"men":[11,11],"goal":0,"length":1,"et":true}
	_page(a,"Make your own    /    Who, when and what for")
	var rows := []
	var teams := [spec.a,spec.b]
	for k in 2:
		var key: String = teams[k]
		var men: Array = Contest.eleven(key)
		var kit: Dictionary = a.open_match.shirts(a,teams,0)[k]
		a.stand(kit,94+k*330,214,318,520,.0,men[8],.3-k*.6)
		a.paint(94+k*330,214,318,520,func(s):
			a.open_match.emblem(a,s,a.open_match.badge(key),Rect2(16,14,74,70))
			Style.fade(s,Rect2(2,380,314,138),Style.blue("04102a00"),Style.blue("04102af0"),true)
			Style.text(s,Contest.title(key).to_upper(),Rect2(18,440,282,46),36,WHITE,true)
			Style.text(s,"%d overall"%roundi(Contest.strength(key)),Rect2(19,484,282,28),22,GOLD))
	var add := func(caption: String, value: String, job: Callable, press = null) -> void:
		var n := rows.size()
		var b = a.button(caption+"    /    "+value,214+n*78,press if press != null else job.bind(1),772,1054,70)
		b.nudge = func(by): job.call(by)
		rows.append(b)
	add.call("You",Contest.title(spec.a),func(by): _shift(a,"a",by,0),_pick.bind(a,"a",0))
	add.call("Opponents",Contest.title(spec.b),func(by): _shift(a,"b",by,1),_pick.bind(a,"b",1))
	add.call("Minute","Kick-off" if spec.minute == 0 else "Extra time" if spec.minute == 90 else str(spec.minute),func(by):
		spec.minute = posmod(spec.minute/5+by,24)*5
		own(a,2))
	add.call("Your goals so far",str(spec.score[0]),func(by):
		spec.score[0] = posmod(spec.score[0]+by,7)
		own(a,3))
	add.call("Their goals so far",str(spec.score[1]),func(by):
		spec.score[1] = posmod(spec.score[1]+by,7)
		own(a,4))
	add.call("Your players on the pitch",str(spec.men[0]),func(by):
		spec.men[0] = 8+posmod(spec.men[0]-8+by,4)
		own(a,5))
	add.call("Their players on the pitch",str(spec.men[1]),func(by):
		spec.men[1] = 8+posmod(spec.men[1]-8+by,4)
		own(a,6))
	add.call("What for",TAKES[spec.goal],func(by):
		spec.goal = posmod(spec.goal+by,TAKES.size())
		own(a,7))
	add.call("Extra time and penalties","Yes" if spec.et else "No",func(_by):
		spec.et = not spec.et
		own(a,8))
	a.button("All matches",930,open.bind(a),94,330,72)
	var go = a.button("Play    →",930,play_own.bind(a),1386,440,72)
	go.strong = true
	rows.append(go)
	var list: Array = Rules.own()
	for i in mini(3,list.size()):
		var old: Dictionary = list[i]
		a.row("Again: %s %s"%[Contest.title(old.a),Contest.title(old.b)],94,748+i*56,648,50,func():
			spec = old.duplicate(true)
			own(a,9),func(s,ink,active):
			for k in 2: a.open_match.emblem(a,s,a.open_match.badge([old.a,old.b][k]),Rect2(12+k*50,6,40,38))
			Style.text(s,"%s  %d–%d  %s   •   from %d   •   %s"%[Contest.title(old.a),old.score[0],old.score[1],Contest.title(old.b),old.minute,TAKES[old.goal]],Rect2(118,0,516,50),21,ink if active else SOFT,false,Style.LEFT,.6))
	a.first = rows[clampi(focus,0,rows.size()-1)]
	a.first.grab_focus()

func _shift(a, key: String, by: int, row: int) -> void:
	var list := Contest.pool("nations" if Contest.country(spec[key]) else "clubs")
	var next: String = list[posmod(list.find(spec[key])+by,list.size())]
	if next == spec["b" if key == "a" else "a"]: next = list[posmod(list.find(next)+by,list.size())]
	spec[key] = next
	own(a,row)

func _pick(a, key: String, row: int) -> void:
	var list := Contest.pool("nations")+Contest.pool("clubs")
	list.erase(spec["b" if key == "a" else "a"])
	choose(a,list,spec[key],"Choose a team",func(k):
		if k != "": spec[key] = k
		own(a,row))

## A window with teams, countries or clubs. The answer is "" when it is closed.
static func choose(a, list: Array, now: String, title: String, then: Callable) -> void:
	a.picker.open(a,{"title":title,"note":"%d teams, the strongest first"%list.size(),"words":list.map(func(k): return Contest.title(k)),"at":maxi(0,list.find(now)),"tile":Vector2(270,150),
		"paint":func(s,i,area,ink,_active):
			a.open_match.emblem(a,s,a.open_match.badge(list[i]),Rect2(area.size.x*.5-44,8,88,88))
			Style.text(s,Contest.title(list[i]),Rect2(8,100,area.size.x-16,30),23,ink,false,Style.CENTRE)
			Style.text(s,"%d"%roundi(Contest.strength(list[i])),Rect2(area.size.x-52,8,44,30),24,ink,true,Style.RIGHT),
		"done":func(i): then.call(list[i] if i >= 0 else "")})

func play_own(a) -> void:
	Rules.remember(spec)
	var keys := [spec.a,spec.b]
	var squads := [Contest.squad({},keys[0]),Contest.squad({},keys[1])]
	var off := [[],[]]
	for k in 2: off[k] = [10,7,6].slice(0,11-spec.men[k])	# the left winger, a midfielder, the right winger
	var left: float = (90.0 if spec.minute < 90 else 120.0)-spec.minute
	var star := 9
	a.open_match.play(a,{"open":"own","key":"","comp":"Your own match","label":"","names":keys.map(func(k): return Contest.title(k)),
		"ids":keys.map(func(k): return Contest.index(k)),"badges":keys.map(func(k): return a.open_match.badge(k)),"codes":a.open_match.codes(a,keys),
		"sides":[squads[0].slice(0,11),squads[1].slice(0,11)],"benches":[squads[0],squads[1]] if spec.men == [11,11] and spec.minute < 75 else [[],[]],"kits":a.open_match.shirts(a,keys,0),"off":off,
		"host":0,"ground":Contest.ground(keys[0]),"star":-1,"star_name":squads[0][star].name,"minute":spec.minute,"score":spec.score.duplicate(),"decider":spec.et,
		"pace":clampf(clampf(left*4.0,120,420)/maxf(1,left),2.0,14.0) if spec.minute > 0 else 0.0,"goals":[OWN_GOALS[spec.goal]],"brand":brand("YOUR OWN MATCH"),
		"styles":keys.map(func(k): return Contest.style(k)),"story":{"clubs":keys.map(func(k): return "" if Contest.country(k) else k)},
		"live":_live,"tally":_tally,"over":_over,"back":func(app): own(app,9)})
