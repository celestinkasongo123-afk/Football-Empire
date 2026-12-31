extends RefCounted
## The training ground: overview of all drills, the introduction before one, the
## display while it runs and the result with medal and the list of the squad.

const Style = preload("res://ui/style.gd")
const Drills = preload("res://career/drills.gd")
const Moves = preload("res://ui/moves.gd")
const Week = preload("res://career/week.gd")
const Keys = preload("res://ui/dead_ball.gd")
const Prompts = preload("res://ui/prompts.gd")
const WHITE = Style.WHITE
const SOFT = Style.SOFT
const GOLD = Style.GOLD
const NAVY = Style.NAVY
static var LIME: Color:
	get: return Style.LIME
const PROMPTS := {
	"finishing":[["LS","Aim"],["B","Shoot"],["A","Call for it"]],
	"passing":[["LS","Move and aim"],["A","Pass"],["RB","Sprint"]],
	"control":[["LS","Dribble"],["RB","Sprint"],["B","Shoot"]],
	"pace":[["LS","Run"],["RB","Sprint"]],
	"defending":[["LS","Move"],["Y","Tackle"],["X","Slide"],["RB","Sprint"]],
	"stamina":[["LS","Run"],["RB","Sprint"]],
	"shape":[["LS","Run"],["RB","Sprint"]],
	"heading":[["LS","Run and aim"],["B","Hold to head"],["A","Call for it"]],
	"attack":[["A","Pass"],["Y","Through"],["B","Shoot"],["RT","Trick"]],
	"free":[["LS","Aim"],["B","Hold for power"],["LB+RT","Bend"]],
	"penalty":[["LS","Aim"],["B","Hold for power"]],
	"corner":[["LS","Aim"],["X","Deliver"],["LB+RT","Bend"]],
	"crossing":[["LS","Move"],["X","Cross"]],
	"flair":[["LS","Dribble, side of the move"],["RT","Play the move"],["RB","Sprint"]],
	"stops":[["LS","Move, side of the dive"],["B","Dive"],["LT","Right line"]],
	"claims":[["Y","Come and claim"],["X","Punch"],["B","Dive"]],
	"duels":[["Y","Run out"],["B","Down at the feet, dive"]],
	"spot":[["LS","Along the line, side"],["B","Dive"]],
	"throws":[["LS","Aim"],["A","Roll, throw"],["X","Kick"]]}
var gloves := false	# the drills between the posts, from the title page
var from := "title"	# "title", "career" or "week"
var session := {}	# {"before","when","kind"} for a session of the week
var focus := "finishing"
var detail: Control
var board: Control
var pop: Control
var last := {}	# what came of the last drill

# ---- small pieces ----

static func medal(s, at: Vector2, r: float, which: int) -> void:
	var tone: Color = Drills.TONES[which]
	if which == 0:
		s.draw_arc(at,r*.82,0,TAU,40,Color(tone,.45),maxf(2,r*.10),true)
		return
	for side in [-1,1]:
		s.draw_colored_polygon(PackedVector2Array([at+Vector2(side*r*.15,r*.3),at+Vector2(side*r*.95,r*.35),at+Vector2(side*r*1.0,r*1.75),at+Vector2(side*r*.62,r*1.45),at+Vector2(side*r*.25,r*1.75)]),Style.BLUE.lerp(NAVY,.2) if side < 0 else Style.BLUE)
	s.draw_circle(at,r,tone.darkened(.28),true,-1,true)
	s.draw_circle(at,r*.86,tone,true,-1,true)
	s.draw_arc(at,r*.66,0,TAU,40,tone.darkened(.22),maxf(1.5,r*.07),true)
	Style.icon(s,"star",at,r*1.0,tone.darkened(.42))

## Marks for the three medals on a bar, with the mark reached so far.
static func ladder(s, area: Rect2, kind: String, mark: float, tone: Color, words := true) -> void:
	var need: Array = Drills.LIST[kind][4]
	var less := Drills.quick(kind)
	var top: float = need[2]*1.12 if not less else need[0]*1.18
	var low: float = 0.0 if not less else need[2]*.72
	var place := func(v: float) -> float: return clampf(inverse_lerp(low,top,v) if not less else inverse_lerp(top,low,v),0,1)
	Style.slab(s,area,Color("00000055"),null,0,area.size.y*.3)
	var share: float = place.call(mark)
	if share > .01: Style.slab(s,Rect2(area.position,Vector2(maxf(area.size.y*.5,area.size.x*share),area.size.y)),tone,null,0,area.size.y*.3)
	for i in 3:
		var x: float = area.position.x+area.size.x*float(place.call(need[i]))
		s.draw_rect(Rect2(x-1.5,area.position.y-5,3,area.size.y+10),Drills.TONES[i+1])
		if words:
			medal(s,Vector2(x,area.end.y+22),9,i+1)
			Style.text(s,Drills.words(kind,need[i],false),Rect2(x-50,area.end.y+36,100,26),21,SOFT,false,Style.CENTRE)

func _career(a) -> bool: return from != "title" and a.career.mode == "player"

func _best(a, kind: String) -> Dictionary:
	if _career(a): return Drills.best(a.career,kind)
	var row = a.options.marks.get(kind)
	return row if row is Dictionary else {}

# ---- overview ----

## What there is to train: goalkeepers have drills of their own.
func list(a) -> Array: return Drills.order(a.career) if _career(a) else Drills.ORDER_HANDS if gloves else Drills.ORDER

func open(a, where := "") -> void:
	if where != "": from = where
	session = {}
	a.clear("training" if from == "title" else "drills")
	var order: Array = list(a)
	if focus not in order: focus = order[0]
	a.header("Training ground"+("" if not _career(a) else "    /    Gold in %d of %d"%[Drills.golds(a.career),order.size()]))
	var tiles := []
	# Four rows are roomy, five are a little closer together.
	var step := 178 if order.size() <= 12 else 142
	var low := step-178
	for i in order.size():
		var kind: String = order[i]
		var row: Array = Drills.LIST[kind]
		var best := _best(a,kind)
		var got: int = best.get("medal",0)
		var note: String = Drills.words(kind,best.best) if best.has("best") else row[2]
		var b = a.row("%s. %s"%[row[0].capitalize(),note],94+(i%3)*384,206+(i/3)*step,372,step-12,start.bind(a,kind),func(s,ink,active):
			Style.icon(s,row[1],Vector2(46,50+low*.4),44,ink if active else LIME)
			Style.text(s,row[0],Rect2(82,20+low*.4,s.size.x-140,60),38 if row[0].length() < 16 else 31,ink,true)
			medal(s,Vector2(s.size.x-38,42+low*.3),17,got)
			Style.text(s,note,Rect2(22,92+low*.8,s.size.x-40,34),24,ink if active else WHITE if best.has("best") else SOFT)
			ladder(s,Rect2(24,134+low*.9,s.size.x-52,9),kind,best.get("best",0.0) if best.has("best") else 999.0 if Drills.quick(kind) else 0.0,ink if active else Drills.TONES[got] if got else SOFT,false))
		b.set_meta("kind",kind)
		b.focus_entered.connect(func():
			focus = kind
			if is_instance_valid(detail): detail.queue_redraw())
		tiles.append(b)
	for i in tiles.size():
		if i%3 < 2 and i+1 < tiles.size(): a.chain([tiles[i],tiles[i+1]])
		if i+3 < tiles.size():
			tiles[i].focus_neighbor_bottom = tiles[i].get_path_to(tiles[i+3])
			tiles[i+3].focus_neighbor_top = tiles[i+3].get_path_to(tiles[i])
	if _career(a) and order.size() == 14 and a.career.Roles.active(a.career):
		# Room for the way to the positions.
		var R = a.career.Roles
		var now: String = R.learning(a.career)
		var b = a.row("Your positions",94+2*384,206+4*step,372,step-12,a.club_ui.pathway.bind(a,5),func(s,ink,active):
			Style.icon(s,"tactics",Vector2(46,38),44,ink if active else GOLD)
			Style.text(s,"YOUR POSITIONS",Rect2(82,8,280,60),34,ink,true)
			Style.text(s,"%s: %d %%"%[R.words(now).capitalize(),roundi(R.know(a.career.squad()[9],now))] if now != "" else "Learn a second one",Rect2(22,72,330,36),24,ink if active else SOFT))
		tiles.append(b)
		b.focus_entered.connect(func():
			focus = "shape"
			if is_instance_valid(detail): detail.queue_redraw())
		a.chain([tiles[13],b])
		tiles[11].focus_neighbor_bottom = tiles[11].get_path_to(b)
		b.focus_neighbor_top = b.get_path_to(tiles[11])
	# What has been won so far.
	a.paint(440,930,794,72,func(s):
		for k in 3:
			var many := order.filter(func(kind): return _best(a,kind).get("medal",0) == k+1).size()
			medal(s,Vector2(470+k*116,26),18,k+1)
			Style.text(s,many,Rect2(494+k*116,2,60,56),36,WHITE if many else Style.MUTE,true))
	a.panel(1254,206,572,700)
	detail = a.paint(1254,206,572,700,_detail.bind(a))
	var foot = a.button("Back",930,back.bind(a),94,330,72)
	for t in tiles.slice(-3): t.focus_neighbor_bottom = t.get_path_to(foot)
	if not _career(a):
		a.button("Outfield" if gloves else "Goalkeepers",930,func():
			gloves = not gloves
			open(a),440,330,72).mark = "swap"
	a.first = tiles[order.find(focus)]
	a.first.grab_focus()

func _detail(s, a) -> void:
	var row: Array = Drills.LIST[focus]
	Style.text(s,row[0],Rect2(28,18,516,60),46,WHITE,true)
	Style.text(s,row[2],Rect2(28,76,516,36),26,LIME)
	var y := 122.0
	for line in row[6]:
		s.draw_circle(Vector2(38,y+17),4,LIME)
		y += Style.prose(s,line,Rect2(54,y,490,70),24,SOFT,2)+6
	y = 300
	var best := _best(a,focus)
	ladder(s,Rect2(34,y,500,14),focus,best.get("best",999.0 if Drills.quick(focus) else 0.0),Drills.TONES[best.get("medal",0)])
	y = 392
	if not _career(a):
		Style.text(s,"Your best here",Rect2(28,y,300,44),26,SOFT)
		Style.text(s,Drills.words(focus,best.best) if best.has("best") else "Nothing yet",Rect2(300,y,244,44),34,WHITE,true,Style.RIGHT)
		return
	Style.text(s,"GOALKEEPERS OF THE LEAGUE" if focus in Drills.HANDS else "THE SQUAD THIS SEASON",Rect2(28,y,400,34),22,LIME)
	_table(s,a,focus,Rect2(28,y+34,516,230),5)

## The best of the season and the created player wherever they stand.
func _table(s, a, kind: String, area: Rect2, most: int) -> void:
	var rows := Drills.table(a.career,kind)
	var mine := rows.find_custom(func(r): return r.has("you"))
	var show := range(mini(most,rows.size()))
	if mine >= most: show[most-1] = mine
	var step := area.size.y/most
	for i in show.size():
		var r: Dictionary = rows[show[i]]
		var y := area.position.y+i*step
		var you: bool = r.has("you")
		if you: Style.slab(s,Rect2(area.position.x,y+1,area.size.x,step-3),LIME,null,0,step*.2)
		var ink: Color = NAVY if you else WHITE
		Style.text(s,show[i]+1,Rect2(area.position.x+14,y,44,step),26,ink if you else SOFT,true)
		Style.person(s,r.name,Rect2(area.position.x+62,y,area.size.x-220,step),25,ink)
		Style.text(s,Drills.words(kind,r.mark,false),Rect2(area.end.x-170,y,100,step),28,ink,true,Style.RIGHT)
		medal(s,Vector2(area.end.x-34,y+step*.40),9,Drills.medal(kind,r.mark))
	if mine < 0: Style.text(s,"You have no mark this season",Rect2(area.position.x+14,area.end.y,area.size.x,28),21,Style.MUTE)

func back(a) -> void:
	match from:
		"title": a.title()
		"moves": a.story_ui.open(a,"Skill moves")
		"week": a.week_ui.open(a)
		_: a.club_ui.development(a)

# ---- before ----

func start(a, kind: String) -> void:
	focus = kind
	last = {}
	a.start_game("practice" if kind == "crossing" else "practice "+kind,true)

## A session of the week: `when` is "morning" or "afternoon".
func play(a, plan: Dictionary) -> void:
	from = "week"
	session = plan.duplicate()
	start(a,plan.kind)

## Who is on the pitch: the created player and the squad, or the club chosen last.
func cast(a, game, kind: String) -> void:
	var c = a.career
	var list := []
	var club := 0
	var pro := {}
	if _career(a):
		club = c.kit_id(c.club_id)
		list = a.Academy.side(c,c.club_id) if a.Academy.active(c) else c.squad()
		pro = c.squad()[9]
		game.rating = c.skill
	else:
		var known = a.home.latest(a)
		club = a.selection.sides[0]
		if known.get("kind","") == "player":
			club = a.home.index_of(a,known.club,known.league)
			pro = known.pro
			game.rating = known.skill
		list = a.selection.opening(club).players
		if pro.is_empty():
			pro = list[9]
			game.rating = pro.rating
	list = list.duplicate()
	var hands: bool = kind in Drills.HANDS
	if hands and pro.position != "GK": pro = list[0]	# without a career the goalkeeper of the club
	pro = pro.duplicate(true)
	pro.id = 10
	if hands:
		# Between the posts, and somebody else where they stand in the list.
		if list[9].position == "GK": list[9] = list[0]
		list[0] = pro
	else: list[9] = pro
	if kind == "shape":
		# The position that is being learned, or the one that somebody has.
		game.role = c.Roles.learning(c) if _career(a) and c.Roles.learning(c) != "" else pro.position if pro.position != "GK" else "CB"
	var crew: Array = game.crew if "crew" in game else range(22)
	game.lineup = Drills.people(list,crew)
	if kind == "crossing":
		# He crosses, somebody else waits in the middle.
		var other = game.lineup[8]
		game.lineup[8] = game.lineup[9]
		game.lineup[9] = other
		game.lone = true
	elif kind in ["free","penalty","corner"]: game.sets.assign({"free":10,"penalty":10,"corner":10})
	for i in 22: game.lineup[i].fitness = 100
	a.match_ids = [club,club]
	var kit = a.Kits.strip(club,0)
	game.kits = a.Kits.keepers(kit,Drills.bib(kit))

## Training is in daylight, whatever is set for matches: mostly sun or clouds, rain now
## and then, and a low sun on some afternoons.
func sky(a) -> Dictionary:
	var Climate = a.options.Climate
	if session.is_empty(): return Climate.choice(0)
	if a.options.climate == 1: return Climate.choice(a.options.weather)
	return Climate.training(a.career,session.before,10.5 if session.when == "morning" else 14.5)

## The player up close on the right half, with the equipment behind.
func _portrait(g) -> void:
	var who: int = g.crosser if "crosser" in g else g.controlled
	if "sets" in g and g.sets.kind != "" and g.sets.taker >= 0 and g.STAR != 0: who = g.sets.taker
	var at: Vector3 = g.spot(who)
	var ahead: Vector3 = g.facing[who]
	var side := ahead.cross(Vector3.UP)
	g.view.position = at+ahead*4.3+side*1.5+Vector3.UP*1.55
	g.view.fov = 40
	g.view.look_at(at+Vector3.UP*1.12)
	# To the right of the words.
	g.view.rotate_y(deg_to_rad(15))
	for i in 3: for k in 22: if g.players[k].visible: g.players[k].animate(0.0,.12,false)

func intro(a) -> void:
	var g = a.game
	var kind: String = a.drill_kind
	var row: Array = Drills.LIST[kind]
	a.clear("drill")
	g.process_mode = Node.PROCESS_MODE_DISABLED
	g.cursor.visible = false
	_portrait(g)
	var where := "Training ground"
	if not session.is_empty(): where = "%s %s    •    %s"%[Week.weekday(a.career,session.before),session.when,"The coach has chosen this" if session.when == "morning" else Week.title(a.career,session.act)]
	a.paint(0,0,1920,1080,func(s):
		Style.fade(s,Rect2(0,0,1180,1080),Style.blue("051636f6"),Style.blue("05163600"))
		Style.fade(s,Rect2(0,860,1920,220),Style.blue("030c2200"),Style.blue("030c22e6"),true)
		Style.text(s,where,Rect2(98,96,900,38),28,LIME)
		Style.tick(s,94,150,84,LIME,14)
		Style.text(s,row[0],Rect2(146,138,900,108),104 if row[0].length() < 16 else 84,WHITE,true)
		Style.text(s,row[2],Rect2(98,252,800,44),32,SOFT)
		var y := 338.0
		for i in row[6].size():
			Style.slab(s,Rect2(98,y,46,46),Style.HOT,Style.WARM,0,46*Style.SLANT)
			Style.text(s,i+1,Rect2(98,y,46,46),30,NAVY,true,Style.CENTRE)
			Style.prose(s,row[6][i],Rect2(166,y+2,640,80),30,WHITE,2)
			y += 82
		var best := _best(a,kind)
		ladder(s,Rect2(104,636,620,16),kind,best.get("best",999.0 if Drills.quick(kind) else 0.0),Drills.TONES[best.get("medal",0)])
		Style.text(s,"Your best: "+Drills.words(kind,best.best) if best.has("best") else "Your first time",Rect2(98,580,620,40),26,SOFT)
		if _career(a):
			var rows := Drills.table(a.career,kind)
			if rows.size() and not rows[0].has("you"): Style.text(s,("Best in the league: %s, %s" if kind in Drills.HANDS else "Best in the squad: %s, %s")%[rows[0].name,Drills.words(kind,rows[0].mark)],Rect2(98,734,760,36),25,SOFT)
			elif rows.size(): Style.text(s,"You lead the league this season" if kind in Drills.HANDS else "You lead the squad this season",Rect2(98,734,760,36),25,GOLD))
	var go = a.button("Start",812,a.hud,94,440,84)
	go.strong = true
	var no = a.button("Not today" if not session.is_empty() else "Back",812,a.leave,550,280,84)
	a.chain([go,no])
	a.first = go
	go.grab_focus()
	var keys = Prompts.new()
	keys.names = Keys.KEYS.merged({"Y":"SPACE"})
	keys.items = PROMPTS[kind]
	a.put(keys,94,930,1732,44)

# ---- while it runs ----

func bug(a) -> void:
	var g = a.game
	var kind: String = a.drill_kind
	board = a.paint(60,44,700,230 if kind == "flair" else 120,_board.bind(a))
	pop = a.paint(460,190,1000,90,_pop.bind(a))
	if kind in ["free","penalty","corner"]: return	# they have prompts of their own
	a.direction.items = PROMPTS[kind]+[["START","Pause"]]
	a.direction.names = Keys.KEYS.merged({"Y":"SPACE"})
	var wide := 40.0
	for item in a.direction.items: wide += Style.glyph_width(item[0] if Prompts.pad else a.direction.names.get(item[0],item[0]),34)+Style.measure(item[1],26)+46
	a.direction.size.x = wide
	a.direction.position.x = 1880-wide

func _mark(a) -> float:
	var g = a.game
	if "mark" in g: return g.mark
	match a.drill_kind:
		"crossing": return g.deliveries
		"corner": return g.first
	return g.home

func _board(s, a) -> void:
	var g = a.game
	if not is_instance_valid(g): return
	var kind: String = a.drill_kind
	var lean := 72*Style.SLANT
	var mark := _mark(a)
	Style.slab(s,Rect2(0,0,700,72),Style.blue("0f2f63f0"),Style.blue("07193af4"),0,lean)
	Style.slab(s,Rect2(0,0,190,72),Style.HOT,Style.WARM,0,lean)
	Style.text(s,Drills.words(kind,mark,false),Rect2(10,0,164,72),56,NAVY,true,Style.CENTRE)
	Style.text(s,Drills.LIST[kind][0],Rect2(206,4,300,38),30,WHITE,true)
	Style.text(s,Drills.LIST[kind][5],Rect2(206,38,200,28),21,SOFT)
	var limit: float = g.limit if "limit" in g else 0.0
	var many: int = g.attempts if "attempts" in g else 8
	if limit > 0:
		var left: float = maxf(0,limit-g.clock)
		Style.icon(s,"clock",Vector2(536,36),32,LIME if left > 10 else Style.CORAL)
		Style.text(s,"%.0f"%ceilf(left),Rect2(560,0,110,72),48,WHITE if left > 10 else Style.CORAL,true)
	elif kind == "stamina":
		var share: float = clampf(g.left/maxf(.01,g.span),0,1)
		Style.text(s,"Time for this run",Rect2(440,6,230,28),20,SOFT,false,Style.RIGHT)
		Style.meter(s,Rect2(470,40,196,13),share,LIME if g.there else GOLD if share > .3 else Style.CORAL)
		for i in 2: s.draw_circle(Vector2(420-i*22,52),7,Style.CORAL if i < g.late else Color("ffffff30"),true,-1,true)
	elif kind == "control":
		Style.text(s,"Gate %d / %d"%[g.gate,g.GATES.size()],Rect2(440,0,230,72),34,WHITE,true,Style.RIGHT)
	elif many > 0:
		var now: int = g.attempt
		var tries: Array = g.tries if "tries" in g else []
		for i in many:
			var tone := Color("ffffff28")
			if i < tries.size(): tone = [Style.CORAL,GOLD,LIME][tries[i]]
			elif i == now-1: tone = WHITE
			elif not "tries" in g and i < now-1: tone = SOFT
			Style.slab(s,Rect2(686-(many-i)*31,29,25,14),tone,null,0,5)
	if kind == "flair" and g.call_id != "": _call(s,g)
	ladder(s,Rect2(14,84,660,8),kind,mark if not Drills.quick(kind) or mark > 0 else 0.0,Drills.TONES[Drills.medal(kind,mark)] if not Drills.quick(kind) else LIME,false)

# The move that is called, and whether this is the distance for it.
func _call(s, g) -> void:
	var far: float = g.timing()
	var done: bool = g.played or g.phase != "live"
	var tone: Color = SOFT if done else LIME if far == 1.0 else Style.CORAL if far < 0 else WHITE
	Style.slab(s,Rect2(0,108,560,104),Style.blue("0f2f63f0"),Style.blue("07193af4"),0,30)
	s.draw_rect(Rect2(0,108,10,104),tone)
	Style.text(s,g.called().to_upper(),Rect2(28,112,400,58),46,WHITE,true)
	Moves.stars(s,Vector2(28,172),g.Moves.about(g.call_id,"stars"),22)
	if g.is_new(): Style.chip(s,Rect2(176,168,92,30),"NEW",GOLD,NAVY,20,true)
	Style.text(s,"" if done else "NOW" if far == 1.0 else "TOO CLOSE" if far < 0 else "CLOSER",Rect2(330,112,206,96),44 if far == 1.0 else 30,tone,true,Style.RIGHT)

func _pop(s, a) -> void:
	var g = a.game
	if not is_instance_valid(g) or not "flash" in g: return
	var words: String = g.flash.text
	var tone: Color = LIME if g.flash.good else Style.CORAL
	var px := 50
	if g.phase == "count":
		words = str(ceili(g.count))
		tone = WHITE
		px = 80
	elif g.flash.age > 1.3 or words == "": return
	var wide := Style.measure(words,px,true)+80
	var fade := 1.0 if g.phase == "count" else clampf((1.3-g.flash.age)*4,0,1)
	Style.slab(s,Rect2((1000-wide)*.5,0,wide,88),Color(NAVY,.80*fade),null,0,88*Style.SLANT)
	Style.text(s,words,Rect2((1000-wide)*.5,0,wide,88),px,Color(tone,fade),true,Style.CENTRE)

func tick(a) -> void:
	board.queue_redraw()
	pop.queue_redraw()

func paused(s, a) -> void:
	var kind: String = a.drill_kind
	Style.text(s,Drills.LIST[kind][0],Rect2(28,26,640,54),44,WHITE,true,Style.CENTRE)
	Style.text(s,Drills.LIST[kind][2],Rect2(28,84,640,40),28,SOFT,false,Style.CENTRE)
	Style.text(s,Drills.words(kind,_mark(a),false),Rect2(28,150,640,170),150,LIME,true,Style.CENTRE)
	Style.text(s,Drills.LIST[kind][5].capitalize(),Rect2(28,320,640,40),28,SOFT,false,Style.CENTRE)
	ladder(s,Rect2(60,392,576,16),kind,_mark(a),LIME)
	var y := 500.0
	for line in Drills.LIST[kind][6]: y += Style.prose(s,line,Rect2(60,y,576,70),25,SOFT,2)+12

# ---- after ----

func finish(a) -> void:
	var kind: String = a.drill_kind
	var mark := _mark(a)
	if Drills.quick(kind): mark = snappedf(mark,.1)
	var facts: Array = a.game.facts if "facts" in a.game else [["Goals",str(a.game.home)]]
	var row := {}
	if _career(a):
		row = Drills.record(a.career,kind,mark)
		row.place = Drills.place(a.career,kind)
		if not session.is_empty(): row.session = Week.note(a.career,session.before,session.when,kind,mark)
		if kind == "flair":
			var had: int = a.career.Flair.mine(a.career).stars
			row.flair = a.career.Flair.practise(a.career,row.medal)
			row.star = int(a.career.Flair.mine(a.career).stars) > had
			a.career._save()
	else:
		var old = a.options.marks.get(kind,{})
		row = {"medal":Drills.medal(kind,mark),"best":not old.has("best") or Drills.better(kind,mark,old.best),"xp":0}
		if row.best:
			a.options.marks[kind] = {"best":mark,"medal":row.medal}
			a.options.keep()
	row.mark = mark
	row.facts = facts
	last = row
	results(a)

func results(a) -> void:
	var kind: String = a.drill_kind
	var list: Array = Drills.LIST[kind]
	var r := last
	a.clear("practice_results")
	a.header(list[0].capitalize()+"    /    "+list[2],"Done" if not session.is_empty() else "Back")
	a.paint(1194,112,632,80,func(s): Style.text(s,["KEEP GOING","SOLID","STRONG","OUTSTANDING"][r.medal],Rect2(0,0,632,80),56,Drills.TONES[r.medal] if r.medal else SOFT,true,Style.RIGHT))
	a.panel(94,206,760,640)
	a.paint(94,206,760,640,func(s):
		medal(s,Vector2(150,150),84,r.medal)
		var value := Drills.words(kind,r.mark,false)
		Style.text(s,value,Rect2(280,40,440,220),200 if value.length() < 4 else 170,WHITE,true)
		Style.text(s,list[5],Rect2(290,236,300,44),32,SOFT)
		if r.best: Style.chip(s,Rect2(474,240,246,42),"PERSONAL BEST",LIME,NAVY,26,true)
		ladder(s,Rect2(40,322,680,16),kind,r.mark,Drills.TONES[r.medal] if r.medal else SOFT)
		var next := Drills.next(kind,r.mark)
		Style.text(s,"There is no better medal." if next == "" else next,Rect2(40,412,680,38),26,GOLD if next == "" else SOFT,false,Style.CENTRE)
		for i in mini(3,r.facts.size()):
			Style.text(s,r.facts[i][0],Rect2(44,474+i*50,440,44),27,SOFT)
			Style.text(s,r.facts[i][1],Rect2(440,474+i*50,276,44),32,WHITE,true,Style.RIGHT))
	a.panel(878,206,948,640,("Goalkeepers of the league" if a.drill_kind in Drills.HANDS else "The squad this season") if _career(a) else "Medals","")
	a.paint(878,272,948,574,func(s):
		if not _career(a):
			for i in 3:
				medal(s,Vector2(130,70+i*130),40,i+1)
				Style.text(s,Drills.MEDALS[i+1],Rect2(230,30+i*130,300,84),50,WHITE,true)
				Style.text(s,Drills.words(kind,list[4][i]),Rect2(500,30+i*130,380,84),42,Drills.TONES[i+1],true,Style.RIGHT)
			Style.text(s,"In a Player Career drills make you better.",Rect2(40,440,868,50),27,SOFT,false,Style.CENTRE)
			return
		_table(s,a,kind,Rect2(28,4,892,378),7)
		var lines := []
		if r.has("session"):
			var gain: Dictionary = r.session
			lines.append([gain.words,LIME])
			lines.append([gain.left,SOFT])
		else: lines.append(["Free practice counts for medals and for the list.",SOFT])
		if r.has("flair"): lines.append(["Skill moves    enough for this round" if r.flair <= 0 else "Skill moves    +%d towards the next star"%roundi(r.flair) if not r.star else "%d stars for skill moves. New ones are waiting."%int(a.career.Flair.mine(a.career).stars),GOLD if r.star else LIME])
		if r.xp: lines.append(["New medal    +%d experience"%r.xp,GOLD])
		if r.get("full",false): lines.append(["Gold in every drill. Your name is on the shed now.",GOLD])
		for i in lines.size(): Style.text(s,lines[i][0],Rect2(32,414+i*40,884,38),27,lines[i][1]))
	var foot := []
	var again: bool = session.is_empty() or r.session.goes < Drills.GOES
	if again:
		foot.append(a.button("Try again",872,a.retry_drill,94,420,84))
	var other := {} if session.is_empty() else _other(a)
	if not other.is_empty():
		foot.append(a.button("Next: "+Drills.LIST[other.kind][0].capitalize(),872,func():
			a.game.queue_free()
			a.game = null
			play(a,other),534 if again else 94,560,84))
	foot.append(a.button("Done" if not session.is_empty() else "Training ground",872,a.leave,1406,420,84))
	foot[-1].strong = true
	a.chain(foot)
	a.first = foot[-1]
	foot[-1].grab_focus()

## The other session of the same day, if it has not been played.
func _other(a) -> Dictionary:
	for plan in Week.sessions(a.career): if plan.goes == 0: return plan
	return {}

## Out of a drill, finished or not.
func leave(a) -> void:
	var day := session
	session = {}
	if from == "moves":
		a.story_ui.open(a,"Skill moves")
		return
	if from != "week" or day.is_empty():
		open(a)
		return
	# Both sessions done: the day is over, and the diary tells how it was.
	if Week.sessions(a.career).any(func(p): return p.goes > 0) and Week.sessions(a.career).all(func(p): return p.goes > 0): a.week_ui._live(a)
	else: a.week_ui.open(a)
