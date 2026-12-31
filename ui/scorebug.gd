extends Control
## The scoreboard of a match. Thirteen builds in two versions each, so that every league has
## one of its own: where it stands, what it is made of, its lettering, what it tells between the
## attacks and how it shows a goal. ui/league_style.gd hands them out.

const Style = preload("res://ui/style.gd")
const Emblem = preload("res://ui/emblem.gd")
const PAPER := Color("f6f7fa")
const DARK := Color("0a1022")
const REST := 30.0	# seconds between two facts
const TELLS := 7.0
const FACTS := {"possession":0,"shots":1,"target":2,"xg":3,"passes":4,"accuracy":5,"tackles":6,"saves":7,"fouls":8,"interceptions":9,"headers":10,"wide":11}
const CENTRED := ["island","split","wide"]

var app
var codes := ["HOM","AWY"]
var label := ""
var tally := ""
var time := "00:00"
var goals := [0,0]
var corner := Vector2(640,44)	# where the plate for added time begins
var high := 58.0
var strip := Rect2(60,110,560,30)	# where the competition and the facts stand
var middle := false	# the strip is centred
var who := [Rect2(),Rect2()]	# the part of each team
var age := 0.0
var joy := 0.0
var side := 0
var fact := ["",""]
var told := 0
var open := 0.0

static func centred(look: Dictionary) -> bool: return look.get("build","ribbon") in CENTRED or look.get("build","") == "block" and look.get("version",0) == 1

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)

func look() -> Dictionary: return app.brand

## New figures. Only a change is drawn again.
func tell(clock: String, home: int, away: int, sum: String) -> void:
	if clock == time and goals == [home,away] and sum == tally: return
	if home > goals[0] or away > goals[1]:
		side = 0 if home > goals[0] else 1
		joy = 3.6
	time = clock
	goals = [home,away]
	tally = sum
	queue_redraw()

func _process(dt: float) -> void:
	if not is_instance_valid(app.game): return
	age += dt
	# A replay or the pause takes the board away for a while. It goes on where it was.
	app.game.set_meta("board",[age,told])
	joy = maxf(0,joy-dt)
	# The name of the competition first, later now and then a figure.
	var turn := int((age-14.0)/REST)
	var within := fmod(maxf(0,age-14.0),REST)
	var wanted := age < 14.0 or age > 14.0+REST*.5 and within < TELLS
	if age >= 14.0 and within < TELLS and told != turn+1:
		told = turn+1
		fact = _fact(turn)
	var before := open
	open = move_toward(open,1.0 if wanted else 0.0,dt*3.4)
	if joy > 0 or open != before: queue_redraw()

func _fact(turn: int) -> Array:
	var list: Array = look().get("facts",["shots","possession","goal"])
	var id: String = list[turn%list.size()]
	var g = app.game
	if id == "goal":
		var last := ""
		for item in g.incidents: if item.kind == "goal": last = "%s  %s′"%[app.matchday.surname(item.get("name","No. %d"%(item.player%11+1))),item.get("label",str(item.minute))]
		if last != "": return ["LAST GOAL",last]
		id = "shots"
	if id == "sky":
		var sky: Dictionary = g.get_child(0).get("sky") if g.get_child(0).get("sky") != null else {}
		if sky.has("name"): return [str(sky.name).to_upper(),"%d°"%sky.temp]
		id = "possession"
	var row: Array = app.matchday.figures(g)[FACTS[id]]
	return [str(row[0]).to_upper(),"%s%s  –  %s%s"%["%.2f"%row[1] if row[1] is float else str(row[1]),row[3],"%.2f"%row[2] if row[2] is float else str(row[2]),row[3]]]

# ---- pieces ----

func _tone(name: String, other: Color) -> Color: return look().get(name,other)
func _crest(s: int, area: Rect2) -> void: app.matchday.emblem(app,self,s,area)
func _kit(s: int) -> Color: return app.game.kits[s].shirt
func _ink(on: Color) -> Color: return Emblem.ink(on)
func _t(value, area: Rect2, px: int, tone := Color.WHITE, slanted := true, align := HORIZONTAL_ALIGNMENT_CENTER) -> void: Style.text(self,value,area,px,tone,slanted,align)
func _box(area: Rect2, top: Color, bottom = null) -> void: Style.slab(self,area,top,bottom)
func _lean(area: Rect2, top: Color, bottom = null) -> void:
	# Always slanted, whatever shape the other plates have.
	var held := Style.form
	Style.form = Style.LEAN
	Style.slab(self,area,top,bottom,0,area.size.y*Style.SLANT)
	Style.form = held
func _mark(at: Vector2, size: float, flat := Color.TRANSPARENT) -> void: Emblem.paint(self,look(),at,size,flat)
func _poly(points: Array, tone: Color) -> void:
	var out := PackedVector2Array(points)
	draw_colored_polygon(out,tone)
	out.append(points[0])
	draw_polyline(out,Color(tone,tone.a*.6),1.1,true)

func _draw() -> void:
	if not is_instance_valid(app.game): return
	var base := _tone("base",Color("07193a"))
	var panel := _tone("panel",Color("0f2f63"))
	var accent := _tone("accent",Style.HOUSE)
	var stripe := _tone("stripe",Color("2f63c8"))
	middle = false
	var build := str(look().get("build","ribbon"))
	call("_line_" if build == "line" else "_"+build,int(look().get("version",0)),base,panel,accent,stripe)
	if joy > 0: _cheer(accent)
	_line(base,panel,accent)

## A goal, in one of four ways.
func _cheer(accent: Color) -> void:
	var area: Rect2 = who[side]
	var t := 3.6-joy
	var fade := clampf(joy/.4,0,1)
	match int(look().get("cheer",0)):
		0:	# light runs across the team
			var x := fposmod(t*1.3,1.0)*(area.size.x+60)-30
			var from := clampf(x-34,0,area.size.x)
			var to := clampf(x+34,0,area.size.x)
			if to > from: draw_rect(Rect2(area.position.x+from,area.position.y,to-from,area.size.y),Color(1,1,1,.42*fade))
		1:	# the plate pulses
			draw_rect(area,Color(accent,(.30+.30*sin(t*11.0))*fade))
		2:	# a frame that grows out of it
			var grow := fposmod(t*1.6,1.0)
			draw_rect(area.grow(3+grow*13),Color(accent,(1.0-grow)*fade),false,4)
		3:	# the word takes its place
			if fmod(t,1.2) < .85:
				draw_rect(area,Color(accent,fade))
				_t("GOAL",area,int(minf(area.size.y*.80,area.size.x*.34)),Color(_ink(accent),fade))

## The competition, or a figure of the match, on a narrow line that comes and goes.
func _line(base: Color, panel: Color, accent: Color) -> void:
	var x := strip.position.x
	if tally != "":
		var chip := Rect2(strip.get_center().x-76 if middle else x,strip.position.y,152,30)
		Style.slab(self,chip,Style.GOLD,null,0,30*Style.SLANT)
		_t(tally,chip,22,DARK)
		if not middle: x += 158
	if open <= 0: return
	var first := age < 14.0
	var words: String = label if first else str(fact[0])
	var value: String = "" if first else str(fact[1])
	var wide := Style.measure(words,20)+44+(Style.measure(value,24,true)+26 if value != "" else 0.0)
	wide = minf(wide,strip.size.x)
	var ease := 1.0-pow(1.0-open,3)
	var area := Rect2(x,strip.position.y,wide*ease,30)
	if middle: area.position = Vector2(strip.get_center().x-wide*ease*.5,strip.position.y+(34 if tally != "" else 0))
	Style.slab(self,area,Color(panel.darkened(.25),.94),Color(base,.96),0,30*Style.SLANT)
	if open < .95: return
	Style.text(self,words,Rect2(area.position.x+20,area.position.y,wide-36,30),20,Style.WHITE if not first else Style.SOFT)
	if value != "": Style.text(self,value,Rect2(area.position.x+8,area.position.y,wide-26,30),24,accent,true,Style.RIGHT)

# ---- the builds ----

## One slanted bar: emblem, clock, teams and score, or the other way round.
func _ribbon(v: int, base: Color, panel: Color, accent: Color, stripe: Color) -> void:
	var x := 60.0
	var y := 44.0
	var h := 58.0
	var order: Array = ["mark","clock",0,"score",1] if v == 0 else [0,"score",1,"clock","mark"]
	for item in order:
		var wide: float = {"mark":78.0,"clock":118.0,"score":124.0}.get(item,162.0)
		var area := Rect2(x,y,wide+16,h)
		match item:
			"mark":
				_lean(area,panel.lightened(.10),panel)
				_mark(area.get_center(),50)
			"clock":
				_lean(area,base,base.darkened(.2))
				_t(time,area,35)
			"score":
				_lean(area,accent.lightened(.25),accent.darkened(.08))
				_t("%d – %d"%goals,area,46,_ink(accent))
			_:
				_lean(area,panel.darkened(.15),base)
				_lean(Rect2(x+(4 if item == 0 else 0),y+h-6,wide+2,6),_kit(item))
				_crest(item,Rect2(x+(22 if item == 0 else wide-46),y+6,42,44))
				_t(codes[item],Rect2(x+(66 if item == 0 else 14),y-2,wide-70,h),38)
				who[item] = Rect2(x+14,y,wide-12,h)
		x += wide
	corner = Vector2(x+8,y)
	high = h
	strip = Rect2(76,y+h+6,560,30)

## Two rows under each other with the clock on the roof, or below on white.
func _tower(v: int, base: Color, panel: Color, accent: Color, stripe: Color) -> void:
	var at := Vector2(60,34)
	var wide := 252.0
	var light := v == 1
	var head := Rect2(at.x,at.y+(94 if light else 0),wide,40)
	draw_rect(Rect2(at,Vector2(wide,134)),PAPER if light else base)
	draw_rect(head,accent if light else stripe)
	var ink := _ink(accent if light else stripe)
	_t(time,Rect2(head.position.x+60,head.position.y,wide-72,40),32,ink,false,Style.RIGHT)
	for s in 2:
		var row := Rect2(at.x,at.y+(0 if light else 40)+s*47,wide,47)
		if s == 1: draw_rect(Rect2(row.position.x+8,row.position.y,wide-16,1),Color(0,0,0,.18) if light else Color(1,1,1,.16))
		draw_rect(Rect2(row.position,Vector2(9,47)),_kit(s))
		_crest(s,Rect2(row.position.x+20,row.position.y+5,36,37))
		_t(codes[s],Rect2(row.position.x+66,row.position.y,110,47),33,DARK if light else Color.WHITE,false,Style.LEFT)
		var leads: bool = goals[s] > goals[1-s]
		if leads: draw_rect(Rect2(row.end.x-58,row.position.y,58,47),panel if light else accent)
		_t(goals[s],Rect2(row.end.x-58,row.position.y,58,47),37,_ink(panel if light else accent) if leads else DARK if light else Color.WHITE,false)
		who[s] = row
	_mark(Vector2(head.position.x+30,head.get_center().y),50)
	corner = Vector2(at.x+wide+6,head.position.y-4)
	high = 46
	strip = Rect2(at.x,at.y+142,480,30)

## Two wings in the colours of the shirts and the score between them, in the middle.
func _split(v: int, base: Color, panel: Color, accent: Color, stripe: Color) -> void:
	var y := 40.0
	var mid := 960.0
	for s in 2:
		var tone := _kit(s)
		var out := -1.0 if s == 0 else 1.0
		var near := mid+out*78
		var far := mid+out*300
		_poly([Vector2(near,y),Vector2(far-out*26,y),Vector2(far,y+52),Vector2(near-out*16,y+52)],panel)
		_poly([Vector2(far-out*44,y),Vector2(far-out*26,y),Vector2(far,y+52),Vector2(far-out*18,y+52)],tone)
		_crest(s,Rect2(minf(far-out*56,far-out*98)-0,y+5,42,42))
		_t(codes[s],Rect2(minf(near+out*14,near+out*112),y-2,98,54),40)
		who[s] = Rect2(minf(near,far),y,222,52)
	_poly([Vector2(mid-84,y-8),Vector2(mid+84,y-8),Vector2(mid+66,y+66),Vector2(mid-66,y+66)],accent)
	_t("%d – %d"%goals,Rect2(mid-80,y-10,160,58),48,_ink(accent))
	_t(time,Rect2(mid-60,y+40,120,26),23,_ink(accent),false)
	_mark(Vector2(mid+(-348 if v == 0 else 348),y+27),66)
	corner = Vector2(mid+(312 if v == 0 else 392),y-3)
	strip = Rect2(mid-360,y+74,720,30)
	middle = true

## A round capsule with the emblem as a bubble at its end.
func _pill(v: int, base: Color, panel: Color, accent: Color, stripe: Color) -> void:
	var y := 44.0
	var bar := Rect2(92,y,436,54)
	var light := v == 1
	Style.rounded(self,bar,PAPER if light else base,27,Color(accent,.9),0 if light else 2)
	var ink := DARK if light else Color.WHITE
	_crest(0,Rect2(138,y+8,38,38))
	_t(codes[0],Rect2(178,y-1,92,54),34,ink,false)
	Style.rounded(self,Rect2(272,y+6,112,42),stripe if light else accent,21)
	_t("%d : %d"%goals,Rect2(272,y+4,112,44),35,_ink(stripe if light else accent),false)
	_t(codes[1],Rect2(386,y-1,92,54),34,ink,false)
	_crest(1,Rect2(480,y+8,38,38))
	for s in 2: draw_circle(Vector2(156 if s == 0 else 499,y+54),4,_kit(s),true,-1,true)
	who = [Rect2(136,y+4,132,46),Rect2(388,y+4,128,46)]
	var clock := Rect2(536,y+6,108,42) if v == 0 else Rect2(272,y+60,112,34)
	Style.rounded(self,clock,accent if light else stripe,21)
	_t(time,clock,28,_ink(accent if light else stripe),false)
	draw_circle(Vector2(96,y+27),41,base,true,-1,true)
	draw_arc(Vector2(96,y+27),41,0,TAU,48,accent,3,true)
	_mark(Vector2(96,y+27),58)
	corner = Vector2(652 if v == 0 else 536,y-2)
	strip = Rect2(146,y+62,480,30) if v == 0 else Rect2(392,y+62,460,30)

## A paper ticket with a torn line in front of the stub.
func _ticket(v: int, base: Color, panel: Color, accent: Color, stripe: Color) -> void:
	var paper := PAPER if v == 0 else panel.darkened(.1)
	var ink := DARK if v == 0 else Color.WHITE
	var area := Rect2(60,40,560,66)
	draw_rect(area,paper)
	draw_rect(Rect2(area.position+Vector2(0,0 if v == 0 else 60),Vector2(560,6)),stripe if v == 0 else accent)
	var stub := 60.0 if v == 1 else 536.0
	_t(time,Rect2(stub if v == 1 else 60,44,118,40),33,ink,false)
	_t("1ST HALF" if not app.game.second_half else "2ND HALF" if not app.game.extra_period else "EXTRA TIME",Rect2(60,78 if v == 0 else 76,118,22),15,Color(ink,.62),false)
	for n in 7: draw_circle(Vector2(182,47+n*9),2,Color(ink,.35),true,-1,true)
	var x := 188.0
	for s in 2:
		_crest(s,Rect2(x+8 if s == 0 else x+294,50,44,46))
		_t(codes[s],Rect2(x+54 if s == 0 else x+206,44,88,56),36,ink,true)
		var cell := Rect2(x+144 if s == 0 else x+176,50,30,46)
		_t(goals[s],Rect2(cell.position.x-4,cell.position.y,38,46),44,accent if v == 1 else stripe if stripe.get_luminance() < .55 else ink)
		draw_rect(Rect2(x+8 if s == 0 else x+212,98 if v == 0 else 42,132,4),_kit(s))
		who[s] = Rect2(x+4 if s == 0 else x+212,48,130,50)
	draw_rect(Rect2(x+175,56,1.5,34),Color(ink,.3))
	draw_rect(Rect2(536,40,84,66),panel if v == 0 else base)
	_mark(Vector2(578,73),56)
	corner = Vector2(626,44)
	strip = Rect2(60,112,560,30)

## A column with emblem and clock, and beside it full names in two rows.
func _stack(v: int, base: Color, panel: Color, accent: Color, stripe: Color) -> void:
	var column := Rect2(60 if v == 0 else 384,36,98,102)
	var x := 160.0 if v == 0 else 60.0
	draw_rect(column,accent)
	_mark(column.position+Vector2(49,38),64,_ink(accent) if v == 1 else Color.TRANSPARENT)
	_t(time,Rect2(column.position+Vector2(0,68),Vector2(98,34)),29,_ink(accent),false)
	for s in 2:
		var row := Rect2(x,36+s*52,322,50)
		Style.slab(self,row,panel.lerp(base,.25),base)
		draw_rect(Rect2(row.position.x if v == 0 else row.end.x-6,row.position.y,6,50),_kit(s))
		_crest(s,Rect2(row.position.x+16,row.position.y+6,38,38))
		var name: String = [app.home_name,app.rival][s]
		if Style.measure(name,27) > 190: name = app.matchday.brief_name(name)
		_t(name,Rect2(row.position.x+64,row.position.y,196,50),27,Color.WHITE,false,Style.LEFT)
		_t(goals[s],Rect2(row.position.x+262,row.position.y,48,50),38,accent if goals[s] >= goals[1-s] else Color(1,1,1,.7))
		who[s] = row
	corner = Vector2(488,58)
	strip = Rect2(60,146,480,30)

## The emblem hangs from the edge of the picture like a pennant.
func _pennant(v: int, base: Color, panel: Color, accent: Color, stripe: Color) -> void:
	var x := 60.0 if v == 0 else 460.0
	var from := 150.0 if v == 0 else 60.0
	_poly([Vector2(x,0),Vector2(x+92,0),Vector2(x+92,116),Vector2(x+46,146),Vector2(x,116)],accent)
	_poly([Vector2(x+5,0),Vector2(x+87,0),Vector2(x+87,113),Vector2(x+46,139),Vector2(x+5,113)],panel)
	_mark(Vector2(x+46,68),74)
	var bar := Rect2(from,44,402,48)
	_box(bar,panel.darkened(.2),base)
	draw_rect(Rect2(from,90,402,3),accent)
	for s in 2:
		_crest(s,Rect2(from+14 if s == 0 else from+350,49,38,38))
		_t(codes[s],Rect2(from+54 if s == 0 else from+252,42,94,50),34)
		draw_rect(Rect2(from+58 if s == 0 else from+258,86,84,4),_kit(s))
		who[s] = Rect2(from+8 if s == 0 else from+252,46,142,44)
	draw_rect(Rect2(from+152,44,98,48),accent)
	_t("%d  %d"%goals,Rect2(from+152,41,98,52),42,_ink(accent))
	draw_rect(Rect2(from+152,97,98,28),base)
	_t(time,Rect2(from+152,96,98,28),24)
	corner = Vector2(from+(408 if v == 0 else 498),42)
	high = 50
	strip = Rect2(from+258,98,420,30) if v == 0 else Rect2(60,132,390,30)

## Two blocks in the colours of the shirts, nothing else, and white in between.
func _block(v: int, base: Color, panel: Color, accent: Color, stripe: Color) -> void:
	var x := 140.0 if v == 0 else 960.0-222.0
	var y := 42.0
	for s in 2:
		var tone := _kit(s)
		var area := Rect2(x+(0 if s == 0 else 288),y,156,62)
		draw_rect(area,tone)
		draw_rect(Rect2(area.position+Vector2(0,54),Vector2(156,8)),app.game.kits[s].trim)
		_t(codes[s],Rect2(area.position-Vector2(0,5),area.size),46,_ink(tone))
		who[s] = area
	draw_rect(Rect2(x+156,y,132,62),PAPER)
	_t("%d – %d"%goals,Rect2(x+156,y-2,132,62),46,DARK)
	_poly([Vector2(x+166,y+62),Vector2(x+278,y+62),Vector2(x+264,y+94),Vector2(x+180,y+94)],accent)
	_t(time,Rect2(x+166,y+61,112,32),25,_ink(accent),false)
	draw_circle(Vector2(x-40,y+31),38,base,true,-1,true)
	_mark(Vector2(x-40,y+31),66)
	corner = Vector2(x+450,y)
	strip = Rect2(x,y+102,444,30)
	middle = v == 1

## No plate at all: letters, a fine line and the picture behind them.
func _line_board(v: int, base: Color, accent: Color) -> void:
	Style.fade(self,Rect2(0,0,820,150),Color(base,.88),Color(base,0),false)
	_mark(Vector2(100,68),76)
	var x := 160.0
	var shade := func(value, area: Rect2, px: int, tone: Color, slanted := true, align := HORIZONTAL_ALIGNMENT_LEFT):
		_t(value,Rect2(area.position+Vector2(2,2),area.size),px,Color(0,0,0,.65),slanted,align)
		_t(value,area,px,tone,slanted,align)
	if v == 0:
		shade.call(codes[0],Rect2(x,30,100,56),46,Color.WHITE)
		shade.call(goals[0],Rect2(x+100,30,50,56),52,accent,true,Style.CENTRE)
		draw_rect(Rect2(x+158,38,2,40),Color(1,1,1,.6))
		shade.call(goals[1],Rect2(x+168,30,50,56),52,accent,true,Style.CENTRE)
		shade.call(codes[1],Rect2(x+226,30,110,56),46,Color.WHITE)
		shade.call(time,Rect2(x+356,34,130,50),34,Color(1,1,1,.86),false)
		draw_rect(Rect2(x,88,430,3),accent)
		draw_rect(Rect2(x,88,96,3),_kit(0))
		draw_rect(Rect2(x+226,88,96,3),_kit(1))
		who = [Rect2(x-4,34,152,50),Rect2(x+166,34,156,50)]
		corner = Vector2(x+470,36)
		high = 48
		strip = Rect2(x,98,480,30)
	else:
		draw_rect(Rect2(x-10,28,3,84),accent)
		for s in 2:
			var y := 24.0+s*44
			_crest(s,Rect2(x+6,y+5,34,34))
			shade.call([app.home_name,app.rival][s].to_upper(),Rect2(x+52,y,290,44),30,Color.WHITE,false)
			shade.call(goals[s],Rect2(x+352,y,50,44),42,accent,false,Style.CENTRE)
			who[s] = Rect2(x+2,y+2,400,40)
		shade.call(time,Rect2(x+424,34,140,60),46,Color.WHITE,false)
		corner = Vector2(x+560,44)
		high = 44
		strip = Rect2(x,120,480,30)
func _line_(v: int, base: Color, _panel: Color, accent: Color, _stripe: Color) -> void: _line_board(v,base,accent)

## Steps down from the first team to the clock, or up.
func _stair(v: int, base: Color, panel: Color, accent: Color, stripe: Color) -> void:
	_mark(Vector2(98,72),78)
	var x := 146.0
	var parts := [[0,150.0,panel],["score",112.0,accent],[1,150.0,panel],["clock",108.0,stripe]]
	for n in 4:
		var y := (30.0+n*13) if v == 0 else (72.0-n*13)
		var area := Rect2(x,y,parts[n][1]+13,50)
		var tone: Color = parts[n][2]
		_lean(area,tone.lightened(.08),tone.darkened(.22))
		var id = parts[n][0]
		if id is String: _t("%d – %d"%goals if id == "score" else time,area,42 if id == "score" else 31,_ink(tone))
		else:
			_crest(id,Rect2(x+(18 if id == 0 else 104),y+6,38,38))
			_t(codes[id],Rect2(x+(56 if id == 0 else 10),y-1,94,50),35)
			_lean(Rect2(x+2,y+45,parts[n][1]+2,5),_kit(id))
			who[id] = Rect2(x+13,y,parts[n][1]-12,50)
		x += parts[n][1]
	corner = Vector2(x+6,69 if v == 0 else 33)
	high = 50
	strip = Rect2(146,128 if v == 0 else 130,520,30)

## The badges in large stones, joined by a narrow bar.
func _gem(v: int, base: Color, panel: Color, accent: Color, stripe: Color) -> void:
	var y := 74.0
	var ends := [Vector2(108,y),Vector2(520,y)]
	draw_rect(Rect2(108,y-24,412,48),base)
	draw_rect(Rect2(108,y-24,412,3),accent)
	for s in 2:
		var at: Vector2 = ends[s]
		var sides := 4 if v == 0 else 6
		_poly(Array(Emblem.ngon(sides,at,58 if v == 0 else 52)),_kit(s))
		_poly(Array(Emblem.ngon(sides,at,50 if v == 0 else 45)),panel)
		_crest(s,Rect2(at-Vector2(24,25),Vector2(48,50)))
		_t(codes[s],Rect2(at.x+48 if s == 0 else at.x-136,y-26,88,50),33)
		who[s] = Rect2(at.x+50 if s == 0 else at.x-134,y-21,84,42)
	draw_rect(Rect2(252,y-30,124,60),accent)
	_t("%d – %d"%goals,Rect2(252,y-32,124,60),46,_ink(accent))
	_poly([Vector2(262,y+30),Vector2(366,y+30),Vector2(352,y+60),Vector2(276,y+60)],stripe)
	_t(time,Rect2(262,y+29,104,30),24,_ink(stripe),false)
	_mark(Vector2(628,y),72)
	corner = Vector2(672,y-28)
	strip = Rect2(60,y+70,560,30)

## A medallion in the middle of the picture with full names on both sides.
func _island(v: int, base: Color, panel: Color, accent: Color, stripe: Color) -> void:
	var mid := 960.0
	var y := 38.0
	var wing := 292.0 if v == 0 else 218.0
	for s in 2:
		var out := -1.0 if s == 0 else 1.0
		var box := Rect2(mid-wing-40 if s == 0 else mid+40,y,wing,54)
		Style.rounded(self,box,Color(base,.97),27 if v == 0 else 6,Color(accent,.55),2)
		var score := Rect2(mid-104 if s == 0 else mid+44,y+4,60,46)
		draw_rect(score,panel)
		_t(goals[s],score,42,accent)
		var name: String = [app.home_name,app.rival][s].to_upper()
		if v == 1 or Style.measure(name,27,true) > 150: name = app.matchday.brief_name([app.home_name,app.rival][s]).to_upper() if v == 0 else codes[s]
		var room := wing-60-76
		_t(name,Rect2(box.position.x+66 if s == 0 else box.position.x+70,y,room,54),27 if v == 0 else 34)
		_crest(s,Rect2(box.position.x+18 if s == 0 else box.end.x-58,y+7,40,40))
		draw_rect(Rect2(box.position.x+66 if s == 0 else box.position.x+70,y+47,room,4),_kit(s))
		who[s] = Rect2(box.position.x+62 if s == 0 else box.position.x+66,y+3,room+8,44)
	if v == 0: draw_circle(Vector2(mid,y+27),46,base,true,-1,true)
	else: _poly(Array(Emblem.ngon(6,Vector2(mid,y+27),50)),base)
	if v == 0: draw_arc(Vector2(mid,y+27),46,0,TAU,56,accent,3,true)
	_mark(Vector2(mid,y+27),66)
	Style.rounded(self,Rect2(mid-56,y+72,112,32),accent,16 if v == 0 else 4)
	_t(time,Rect2(mid-56,y+71,112,32),26,_ink(accent),false)
	corner = Vector2(mid+wing+48,y-2)
	strip = Rect2(mid-360,y+108,720,30)
	middle = true

## A long band with both full names for the great tournaments.
func _wide(v: int, base: Color, panel: Color, accent: Color, stripe: Color) -> void:
	var mid := 960.0
	var y := 36.0
	var half := 420.0
	var round := 0 if v == 0 else 26
	Style.rounded(self,Rect2(mid-half,y,half*2,52),Color(base,.97),round)
	if v == 0: draw_rect(Rect2(mid-half,y+52,half*2,4),accent)
	for s in 2:
		var name: String = [app.home_name,app.rival][s].to_upper()
		if Style.measure(name,31) > 190: name = app.matchday.brief_name([app.home_name,app.rival][s]).to_upper()
		_crest(s,Rect2(mid-292 if s == 0 else mid+246,y+5,46,42))
		_t(name,Rect2(mid-240 if s == 0 else mid+64,y,176,52),30 if Style.measure(name,30) < 172 else 24,Color.WHITE,false)
		Style.rounded(self,Rect2(mid-60 if s == 0 else mid+4,y+3,56,46),accent if v == 0 else stripe,0 if v == 0 else 20)
		_t(goals[s],Rect2(mid-60 if s == 0 else mid+4,y+2,56,46),40,_ink(accent if v == 0 else stripe),false)
		draw_rect(Rect2(mid-236 if s == 0 else mid+68,y+45,168,4),_kit(s))
		who[s] = Rect2(mid-240 if s == 0 else mid+64,y+3,176,42)
	Style.rounded(self,Rect2(mid-half,y,112,52),panel if v == 0 else accent,round)
	_t(time,Rect2(mid-half,y,112,52),32,Color.WHITE if v == 0 else _ink(accent),false)
	_mark(Vector2(mid+half-52,y+27),72 if v == 0 else 66)
	corner = Vector2(mid+half+10,y-3)
	strip = Rect2(mid-360,y+64,720,30)
	middle = true
