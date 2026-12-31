extends RefCounted
## Skill moves of the created player: all of them with a player who shows them, four
## favourites for the buttons, and the way to the next star. A tab of "My career".

const Style = preload("res://ui/style.gd")
const Moves = preload("res://world/moves.gd")
const Flair = preload("res://career/flair.gd")
const Stage = preload("res://ui/move_stage.gd")
const Controls = preload("res://game/controls.gd")
const Prompts = preload("res://ui/prompts.gd")
const WHITE = Style.WHITE
const SOFT = Style.SOFT
const GOLD = Style.GOLD
const KINDS := {"side":"Past them on the side","front":"Straight at them","turn":"Away from them","through":"Through them","over":"Over them"}
static var LIME: Color:
	get: return Style.LIME
var shown := ""
var placing := ""	# the move that is looking for a button
var stage
var card: Control
var slots := []
var rows := {}

## Five small stars, `many` of them lit.
static func stars(s: CanvasItem, at: Vector2, many: int, size := 24.0, tone := GOLD, dim := Color("ffffff2c")) -> void:
	for k in 5:
		var middle := at+Vector2((k+.5)*size*1.12,size*.5)
		var points := PackedVector2Array()
		for i in 10: points.append(middle+Vector2.from_angle(-PI/2+TAU*i/10)*size*(.5 if i%2 == 0 else .21))
		s.draw_colored_polygon(points,tone if k < many else dim)

func show(a, c) -> void:
	var f := Flair.mine(c)
	placing = ""
	if not Moves.LIST.has(shown): shown = f.slots[0] if f.slots[0] != "" else "stepover"
	a.panel(94,214,640,698,"Skill moves","%d of %d"%[Flair.known(f.stars).size(),Moves.ORDER.size()])
	rows.clear()
	for i in Moves.ORDER.size():
		var id: String = Moves.ORDER[i]
		rows[id] = _row(a,c,f,id,Vector2(110+(i%2)*308,272+(i/2)*70))
	a.paint(752,214,560,698,func(s): Style.slab(s,Rect2(0,0,560,698),Style.blue("0d2a5cf0"),Style.blue("061737f2"),22))
	stage = Stage.new()
	stage.id = shown
	a.put(stage,756,218,552,500)
	stage._dress(c.squad()[9],a.club_kit())
	stage.play(shown)
	card = a.paint(752,718,560,194,_card.bind(c))
	a.panel(1330,214,496,698,"You")
	a.paint(1330,214,496,290,_you.bind(c))
	slots.clear()
	a.paint(1330,528,496,44,func(s): Style.text(s,"YOUR FOUR BUTTONS" if placing == "" else "WHERE DOES IT GO?",Rect2(24,0,450,40),26,WHITE if placing == "" else GOLD,true))
	for k in 4: slots.append(_slot(a,c,k))
	var foot := []
	for b in a.canvas.get_children(): if b is Button and b.text == "Career hub" and not b.is_queued_for_deletion(): foot.append(b)
	var school = a.button("Skill school",930,func():
		a.drills_ui.from = "moves"
		a.drills_ui.session = {}
		a.drills_ui.start(a,"flair"),1406,420,72)
	school.mark = "star"
	school.strong = true
	_paths(a,school)
	a.first = rows[shown]

func _row(a, c, f: Dictionary, id: String, at: Vector2):
	var need: int = Moves.about(id,"stars")
	var known: bool = need <= f.stars
	var b = a.row("%s, %d stars, %s"%[Moves.about(id,"name"),need,"known" if known else "not yet"],at.x,at.y,302,64,_pick.bind(a,c,id),func(s,ink,active):
		var tone: Color = ink if active else WHITE if known else Style.MUTE
		if placing == id: s.draw_rect(Rect2(0,0,302,64),Color(GOLD,.9),false,3)
		Style.text(s,Moves.about(id,"name"),Rect2(16,3,240,36),25,tone,true)
		stars(s,Vector2(15,40),need,15,ink if active else GOLD if known else Style.MUTE,Color(ink,.20) if active else Color("ffffff20"))
		var slot: int = f.slots.find(id)
		if slot >= 0: badge(s,slot,Vector2(262,14),32)
		elif not known: Style.icon(s,"lock",Vector2(276,32),26,ink if active else Style.MUTE))
	b.focus_entered.connect(func():
		if shown != id:
			shown = id
			if is_instance_valid(stage): stage.play(id)
		if is_instance_valid(card): card.queue_redraw())
	return b

## The button of a favourite: a number key, or the right stick pushed one way.
static func badge(s: CanvasItem, slot: int, at: Vector2, size := 32.0) -> void:
	if not Prompts.pad:
		Style.glyph(s,Controls.key_name("move%d"%(slot+1)),at,size)
		return
	var middle := at+Vector2(size,size)*.5
	var way: Vector2 = [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT][slot]
	s.draw_circle(middle,size*.5,Style.blue("23406f"),true,-1,true)
	s.draw_circle(middle+way*size*.12,size*.24,WHITE,true,-1,true)
	s.draw_colored_polygon(PackedVector2Array([middle+way*size*.78,middle+way*size*.54+way.orthogonal()*size*.18,middle+way*size*.54-way.orthogonal()*size*.18]),GOLD)

func _card(s, c) -> void:
	var f := Flair.mine(c)
	var need: int = Moves.about(shown,"stars")
	Style.text(s,Moves.about(shown,"name").to_upper(),Rect2(26,6,350,56),42,WHITE,true)
	stars(s,Vector2(390,20),need,26)
	Style.prose(s,Moves.about(shown,"words"),Rect2(26,60,508,62),24,SOFT,2)
	var near: Array = Moves.about(shown,"near")
	Style.text(s,KINDS[Moves.about(shown,"kind")],Rect2(26,120,300,32),22,LIME)
	Style.text(s,"Best from %.1f to %.1f metres"%[near[0],near[1]],Rect2(270,120,264,32),22,SOFT,false,Style.RIGHT)
	var words := "Press to put it on a button" if need <= f.stars else "The skill school teaches it now" if need == int(f.stars)+1 else "Needs %d stars"%need
	Style.text(s,words,Rect2(26,152,508,34),23,GOLD if need <= f.stars+1 else Style.MUTE)

func _you(s, c) -> void:
	var f := Flair.mine(c)
	for k in 2:
		var y := 58+k*94
		var level: int = f.weak if k else f.stars
		Style.text(s,"Weaker foot" if k else "Skill moves",Rect2(24,y,220,36),27,WHITE)
		stars(s,Vector2(298,y+3),level,30)
		if level >= 5: Style.text(s,"There is nothing left to learn",Rect2(24,y+38,440,30),21,SOFT)
		else:
			var need := Flair.need(level,k == 1)
			var have: float = f.foot if k else f.xp
			Style.meter(s,Rect2(24,y+44,446,11),have/need,LIME)
			Style.text(s,"%d of %d to the next star"%[have,need],Rect2(24,y+56,446,28),20,SOFT,false,Style.RIGHT)
	var book: Dictionary = f.book
	var facts := [["Played",book.get("moves",0)],["Fooled",book.get("fooled",0)],["Nutmegs",book.get("megs",0)]]
	for k in 3:
		Style.text(s,facts[k][1],Rect2(24+k*150,238,140,42),36,WHITE,true)
		Style.text(s,facts[k][0],Rect2(24+k*150,274,140,26),19,SOFT)

# Up, right, down and left, like the stick.
func _slot(a, c, k: int):
	var wide := 248.0 if k%2 == 0 else 224.0
	var at: Vector2 = [Vector2(1454,580),Vector2(1586,676),Vector2(1454,772),Vector2(1346,676)][k]
	var b = a.row("Button %d"%(k+1),at.x,at.y,wide,82,_put_it.bind(a,c,k),func(s,ink,active):
		var id: String = Flair.mine(c).slots[k]
		Style.slab(s,Rect2(0,0,wide,82),Color(GOLD,.22) if placing != "" and not active else Color("ffffff12"),null,10) if not active else null
		badge(s,k,Vector2(12,24),34)
		Style.prose(s,Moves.about(id,"name") if id != "" else "Free",Rect2(56,12 if Style.measure(Moves.about(id,"name") if id != "" else "Free",24,true) > wide-64 else 24,wide-60,64),24,ink if active else WHITE if id != "" else Style.MUTE,2))
	b.set_meta("slot",k)
	return b

func _pick(a, c, id: String) -> void:
	if Moves.about(id,"stars") > Flair.mine(c).stars:
		if Moves.about(id,"stars") == int(Flair.mine(c).stars)+1:
			a.drills_ui.from = "moves"
			a.drills_ui.session = {}
			a.drills_ui.start(a,"flair")
		return
	placing = "" if placing == id else id
	a.canvas.propagate_call("queue_redraw")
	if placing != "": slots[maxi(0,Flair.mine(c).slots.find(id))].grab_focus()

func _put_it(a, c, k: int) -> void:
	if placing == "":
		var id: String = Flair.mine(c).slots[k]
		if id != "": rows[id].grab_focus()
		return
	var id := placing
	Flair.assign(c,k,id)
	c._save()
	placing = ""
	a.canvas.propagate_call("queue_redraw")
	rows[id].grab_focus()

## The page is left. Its buttons are gone with it.
func forget() -> void:
	placing = ""
	rows.clear()
	slots.clear()

## Back lets go of the move first. True when there was one.
func let_go(a) -> bool:
	if placing == "": return false
	var id := placing
	placing = ""
	if not rows.has(id) or not is_instance_valid(rows[id]) or not rows[id].is_inside_tree(): return false
	a.canvas.propagate_call("queue_redraw")
	rows[id].grab_focus()
	return true

func _paths(a, school) -> void:
	var list: Array = Moves.ORDER.map(func(id): return rows[id])
	for i in list.size():
		var b: Control = list[i]
		if i+2 < list.size(): b.focus_neighbor_bottom = b.get_path_to(list[i+2])
		if i > 1: b.focus_neighbor_top = b.get_path_to(list[i-2])
		if i%2 == 0 and i+1 < list.size(): b.focus_neighbor_right = b.get_path_to(list[i+1])
		elif i%2 == 0: b.focus_neighbor_right = b.get_path_to(slots[2])
		else:
			b.focus_neighbor_left = b.get_path_to(list[i-1])
			b.focus_neighbor_right = b.get_path_to(slots[0 if i < 6 else 3 if i < 12 else 2])
	# up, right, down, left of each slot
	var ways := [[-1,1,3,-2],[0,-1,2,3],[3,1,-3,-2],[0,1,2,-2]]
	for k in 4:
		for d in 4:
			var to: int = ways[k][d]
			var b: Control = slots[k]
			var side: int = [SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM,SIDE_LEFT][d]
			if to >= 0: b.set_focus_neighbor(side,b.get_path_to(slots[to]))
			elif to == -2: b.set_focus_neighbor(side,b.get_path_to(list[7]))
			elif to == -3: b.set_focus_neighbor(side,b.get_path_to(school))
	school.focus_neighbor_top = school.get_path_to(slots[2])
