extends RefCounted
## Squad screen: the 4–3–3 on a pitch in match slot order, the bench below and
## a player panel that turns into a comparison once a card is pinned.

const Keeper = preload("res://career/keeper.gd")
const Roles = preload("res://career/roles.gd")
const Style = preload("res://ui/style.gd")
const Face = preload("res://ui/face.gd")
const Skills = preload("res://ui/moves.gd")
const Flair = preload("res://career/flair.gd")
const DEVELOPMENT = preload("res://career/development.gd")
# Card centres inside the pitch panel by pitch spot, as in game/match.gd.
const CENTRES = [
	Vector2(580,502),Vector2(172,368),Vector2(402,394),Vector2(758,394),Vector2(988,368),
	Vector2(580,268),Vector2(404,206),Vector2(812,236),
	Vector2(196,88),Vector2(580,76),Vector2(964,88)
]
const LINKS = [[0,2],[0,3],[1,2],[3,4],[2,5],[3,5],[1,6],[4,7],[5,6],[5,7],[6,8],[7,10],[6,9],[7,9],[8,9],[9,10]]
const PANEL = Rect2(94,214,1160,572)
const CARD = Vector2(172,130)
const SIDE = Rect2(1272,214,554,734)

class Pitch extends Control:
	const CUT := 26.0
	## Field position to panel position: u runs across, v from our goal line up.
	func at(u: float, v: float) -> Vector2:
		var depth := 1.0+v*.62
		return Vector2(size.x*.5+u*size.x*.64/depth, -912.0+1514.0/depth)
	func edge(points: Array, tone: Color, width := 2.2):
		var out := PackedVector2Array()
		for i in points.size()-1:
			for k in 9:
				var p: Vector2 = points[i].lerp(points[i+1],k/8.0)
				out.append(at(p.x,p.y))
		draw_polyline(out,tone,width,true)
	func _draw():
		var ink := Color("bff5dc66")
		Style.slab(self,Rect2(Vector2.ZERO,size),Color("0a3a45"),Color("0b4b40"),CUT)
		for i in 10:
			var a := at(-1,i/10.0)
			var b := at(1,i/10.0)
			var c := at(1,(i+1)/10.0)
			var d := at(-1,(i+1)/10.0)
			draw_colored_polygon(PackedVector2Array([a,b,c,d]),Color("11695299") if i%2==0 else Color("0d564699"))
		edge([Vector2(-1,0),Vector2(-1,1),Vector2(1,1),Vector2(1,0)],ink)
		edge([Vector2(-1,.5),Vector2(1,.5)],ink)
		for goal in [0,1]:
			var way := 1.0 if goal==0 else -1.0
			for box in [[.59,.157],[.27,.052]]:
				edge([Vector2(-box[0],goal),Vector2(-box[0],goal+way*box[1]),Vector2(box[0],goal+way*box[1]),Vector2(box[0],goal)],ink)
			var arc := PackedVector2Array()
			for i in 17:
				var t := lerpf(.93,PI-.93,i/16.0)
				arc.append(at(cos(t)*.27,goal+way*(.105+sin(t)*.0872)))
			draw_polyline(arc,ink,2.2,true)
		var ring := PackedVector2Array()
		for i in 49:
			ring.append(at(cos(i*TAU/48)*.27,.5+sin(i*TAU/48)*.0872))
		draw_polyline(ring,ink,2.2,true)
		for link in LINKS:
			draw_line(CENTRES[link[0]],CENTRES[link[1]],Color("d4ffea40"),2.4,true)
		Style.fade(self,Rect2(0,0,size.x,150),Style.blue("04172acc"),Style.blue("04172a00"),true)
		Style.frame(self,Rect2(Vector2.ZERO,size),Color(Style.LINE,.34),1.5,CUT)

class Card extends Button:
	var player: Dictionary
	var kit: Dictionary
	var faces
	var tone: Color
	var pinned := false
	var today := ""	# another position for the next match
	func _init():
		for state in ["normal","hover","focus","pressed","hover_pressed"]:
			add_theme_stylebox_override(state,StyleBoxEmpty.new())
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)
	func _ready():
		accessibility_name = "%s, %s, %d overall"%[player.name,player.position,player.rating]
		if faces: faces.ready_for.connect(func(_key): queue_redraw())
	func _draw():
		var area := Rect2(Vector2.ZERO,size)
		var active := has_focus()
		var ink := Style.NAVY if active or pinned else Style.WHITE
		Style.slab(self,Rect2(Vector2(3,6),size),Color("020b1e78"),null,16)
		if active:
			for i in 3: Style.frame(self,area.grow(2.0+i*2.5),Color(Style.LIME,.34-.1*i),3.4,16)
			Style.slab(self,area,Color("e2ff92"),Style.WARM,16)
		elif pinned:
			Style.slab(self,area,Color("ffe596"),Color("f5bd38"),16)
		else:
			Style.slab(self,area,Style.blue("16396f"),Style.blue("0a2148"),16)
			Style.fade(self,Rect2(size.x*.34,2,size.x*.66-2,size.y-34),Color(tone,0),Color(tone,.42))
			draw_rect(Rect2(0,0,size.x,2),Color("ffffff38"))
		var edge := size.y-26.0
		Face.paint(self,Rect2(size.x-edge-2,size.y-32-edge+2,edge,edge),faces,player,kit)
		Style.text(self,player.rating,Rect2(11,6,58,40),42,ink if active or pinned else Style.grade(player.rating),true)
		Style.text(self,today if today!="" else player.position,Rect2(12,45,56,26),25,ink if today in ["",player.position] else Style.GOLD if not active and not pinned else ink)
		Style.text(self,"#%d"%player.get("shirt",player.number),Rect2(12,71,56,22),19,ink if active or pinned else Style.SOFT)
		var foot := Rect2(0,size.y-32,size.x,32)
		Style.slab(self,foot,Color("ffffff52") if active or pinned else Style.blue("061737f0"),null,16 if active or pinned else 16)
		var surname: String = player.name.get_slice(" ",player.name.get_slice_count(" ")-1)
		Style.text(self,surname,Rect2(8,size.y-33,size.x-22,30),25,ink,false,Style.CENTRE)
		preload("res://ui/medical.gd").mark(self,player,Vector2(size.x-22,20),26)
		var energy: float = player.get("fitness",100)/100.0
		draw_rect(Rect2(0,size.y-4,(size.x-10)*energy,4),Style.NAVY if active or pinned else Color("49c96d") if energy>.7 else Color("ffc857") if energy>.45 else Style.CORAL)

var cards: Array = []
var details: Control
var selected := -1
var shown := 9
var hint: Label
var manager: bool

func show_panel(app):
	app.clear("formation")
	app.home.base(app,true)
	var tabs = app.home.hub_nav(app,"Squad")
	manager = app.career.mode=="manager"
	selected = -1
	cards.clear()
	var pitch = app.put(Pitch.new(),PANEL.position.x,PANEL.position.y,PANEL.size.x,PANEL.size.y)
	pitch.clip_contents = true
	pitch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lineup = app.career.squad()
	var plan = app.Styles.title(app.style_of(app.career.kit_id(app.career.club_id))).to_upper()+("" if app.career.tactic==0 else "   •   "+app.TACTICS[app.career.tactic+1].to_upper())
	app.paint(PANEL.position.x,PANEL.end.y-92,300,92,func(s):
		Style.text(s,"4–3–3",Rect2(26,6,200,48),46,Style.LIME,true)
		Style.text(s,plan,Rect2(28,50,264,30),23,Style.WHITE))
	app.home.type(app,"BENCH",98,790,25,120,Style.LIME,true)
	hint = app.home.type(app,"",196,791,24,1056,Style.SOFT,false,HORIZONTAL_ALIGNMENT_RIGHT)
	details = app.paint(SIDE.position.x,SIDE.position.y,SIDE.size.x,SIDE.size.y,_details.bind(app))
	app.follow_faces(details)
	var star_slot = DEVELOPMENT.PLACES[9] if manager else DEVELOPMENT.role_slot(app.career.Roles.today(app.career))
	var kit = app.club_kit()
	var tone = app.home.tone_of(app)
	for i in lineup.size():
		var card = Card.new()
		card.player = lineup[i]
		if i==9 and not manager: card.today = app.career.Roles.today(app.career)
		card.kit = kit
		card.faces = app.faces
		card.tone = tone
		var place = DEVELOPMENT.place(i,9,star_slot)
		if place<11:
			var at = PANEL.position+CENTRES[place]-CARD*.5
			app.put(card,at.x,at.y,CARD.x,CARD.y)
		else:
			app.put(card,94+(place-11)*167.0,826,158,122)
		card.gui_input.connect(app.pad.hover.bind(card))
		card.focus_entered.connect(_preview.bind(app,i))
		card.pressed.connect(_select.bind(app,i))
		cards.append(card)
	app.home.footer(app,app.home._status(app.career),app.career.save_error,app.home.SUBTABS)
	_link_controls(tabs,star_slot)
	app.first = cards[9]
	cards[9].grab_focus()

# CanvasLayer siblings are separate focus roots. Supply spatial navigation
# explicitly so every card is reachable, including after a role change.
func _link_controls(tabs,star_slot):
	var by_place = cards.duplicate()
	for i in 11: by_place[DEVELOPMENT.place(i,9,star_slot)] = cards[i]
	var top = tabs.filter(func(t): return t.current)[0]
	by_place.append(top)
	# left, up, right, down in pitch order. Index 18 is the open tab.
	var routes = [
		[2,5,3,13],[4,6,2,11],[1,6,0,12],[0,7,4,14],[3,7,1,16],
		[6,9,7,0],[7,8,5,2],[5,10,6,3],[10,18,9,6],[8,18,10,5],[9,18,8,7],
		[17,1,12,18],[11,2,13,18],[12,0,14,18],[13,0,15,18],[14,3,16,18],
		[15,4,17,18],[16,4,11,18]
	]
	for i in routes.size():
		var control = by_place[i]
		for side in 4:
			control.set_focus_neighbor(side,control.get_path_to(by_place[routes[i][side]]))
		control.focus_next = control.get_path_to(by_place[(i+1)%by_place.size()])
		control.focus_previous = control.get_path_to(by_place[i-1])
	for i in tabs.size():
		tabs[i].focus_neighbor_left = tabs[i].get_path_to(tabs[i-1])
		tabs[i].focus_neighbor_right = tabs[i].get_path_to(tabs[(i+1)%tabs.size()])
		tabs[i].focus_neighbor_bottom = tabs[i].get_path_to(by_place[9])

func _select(app,i):
	if manager and selected>=0 and (i<11)!=(selected<11):
		var starter = mini(i,selected)
		var reserve = maxi(i,selected)
		if app.career.select_starter(starter,reserve):
			show_panel(app)
			cards[starter].grab_focus()
			hint.text = "Could not save lineup" if app.career.save_error else "Starting XI updated   •   "+cards[starter].player.name+" starts"
		else:
			hint.text = "Goalkeepers can only swap with goalkeepers."
		return
	selected = i if selected!=i else -1
	for j in cards.size():
		cards[j].pinned = j==selected
		cards[j].queue_redraw()
	_preview(app,i)

func _preview(app,i):
	shown = i
	if selected<0:
		hint.text = "Select a starter and a reserve to swap." if manager else "Select a player to compare."
	else:
		var action = "Choose a reserve" if selected<11 else "Choose a starter"
		hint.text = cards[selected].player.name+" selected   •   "+(action if manager else "Move to another card to compare")
	details.queue_redraw()

func _details(s,app):
	var area = Rect2(Vector2.ZERO,SIDE.size)
	Style.panel(s,area,"","",Style.LIME)
	if shown>=cards.size(): return
	if selected>=0 and selected!=shown:
		_compare(s,app,cards[selected].player,cards[shown].player)
		return
	var p = cards[shown].player
	var tone = cards[shown].tone
	Style.fade(s,Rect2(2,2,550,262),Color(tone,.10),Color(tone,.58))
	Style.fade(s,Rect2(2,170,550,94),Style.blue("061a3a00"),Style.blue("061a3ad0"),true)
	Style.text(s,p.position,Rect2(274,-4,270,220),190,Color("ffffff14"),true,Style.RIGHT)
	Face.paint(s,Rect2(268,6,258,258),app.faces,p,cards[shown].kit)
	Style.chip(s,Rect2(26,24,154,34),"STARTING XI" if shown<11 else "BENCH",Style.LIME if shown<11 else Style.GOLD,Style.NAVY,22)
	Style.text(s,p.rating,Rect2(26,66,170,104),112,Style.grade(p.rating),true)
	Style.text(s,"OVERALL",Rect2(29,166,160,28),23,Style.SOFT)
	Style.text(s,p.position+"   •   "+p.nation,Rect2(28,204,270,40),29,Style.WHITE,true)
	var also = Roles.list(p).slice(1,4)
	if also.size(): Style.text(s,"Also  "+"  ".join(also),Rect2(28,236,250,28),22,Style.GOLD)
	Style.text(s,p.name.to_upper(),Rect2(28,272,500,50),46,Style.WHITE,true)
	var facts = ["Age %d"%p.age,p.foot+" foot"]
	if p.has("height_cm"): facts.append("%d cm"%p.height_cm)
	if p.has("dob"): facts.append("Born "+p.dob)
	Style.text(s,"   •   ".join(facts),Rect2(29,314,496,32),24,Style.SOFT)
	if p.position != "GK":
		for i in 2:
			Style.text(s,["Skill moves","Weaker foot"][i],Rect2(29+i*254,342,130,26),20,Style.MUTE)
			Skills.stars(s,Vector2(29+i*254+124,346),Flair.weak(p) if i else Flair.stars(p),17)
	for i in 2:
		var x = 29+i*254
		var value = p.fitness if i==0 else p.potential
		Style.text(s,["FITNESS","POTENTIAL"][i],Rect2(x,372,140,28),21,Style.MUTE)
		Style.text(s,value,Rect2(x+140,370,102,30),28,Style.WHITE,true,Style.RIGHT)
		Style.meter(s,Rect2(x,403,242,9),value/100.0,Color("49c96d") if i==0 and value>70 else Style.GOLD)
	s.draw_rect(Rect2(28,424,498,1.5),Color(Style.LINE,.35))
	for j in DEVELOPMENT.TRAITS.size():
		var field = DEVELOPMENT.TRAITS[j]
		var y = 438+j*48
		var value = Keeper.shown(p,field)
		Style.text(s,Keeper.label(p,field),Rect2(29,y,150,40),27,Style.WHITE)
		Style.meter(s,Rect2(182,y+14,266,13),value/100.0,Style.grade(value))
		Style.text(s,value,Rect2(456,y,70,40),36,Style.grade(value),true,Style.RIGHT)

func _compare(s,app,left,right):
	for i in 2:
		var p = [left,right][i]
		var x = 2+i*275
		var tone = Style.GOLD if i==0 else Style.LIME
		Style.fade(s,Rect2(x,2,275,250),Color(tone,.06),Color(tone,.26),true)
		Face.paint(s,Rect2(x+24,24,228,228),app.faces,p,cards[0].kit)
		Style.text(s,p.rating,Rect2(x+(18 if i==0 else 176),12,82,70),68,tone,true,Style.LEFT if i==0 else Style.RIGHT)
		Style.text(s,p.position,Rect2(x+(20 if i==0 else 176),78,80,30),26,Style.WHITE,false,Style.LEFT if i==0 else Style.RIGHT)
		s.draw_rect(Rect2(x,252,275,5),tone)
		Style.text(s,p.name.get_slice(" ",p.name.get_slice_count(" ")-1).to_upper(),Rect2(x+16,262,243,44),38,Style.WHITE,true,Style.CENTRE)
		Style.text(s,"Age %d   •   %s"%[p.age,p.nation],Rect2(x+10,304,255,30),22,Style.SOFT,false,Style.CENTRE)
	for j in 8:
		var field = (DEVELOPMENT.TRAITS+["fitness","potential"])[j]
		var y = 346+j*47
		var a = Keeper.shown(left,field) if j<6 else left[field]
		var b = Keeper.shown(right,field) if j<6 else right[field]
		Style.text(s,a,Rect2(24,y,70,38),35,Style.GOLD if a>=b else Style.MUTE,true)
		Style.text(s,b,Rect2(460,y,70,38),35,Style.LIME if b>=a else Style.MUTE,true,Style.RIGHT)
		Style.text(s,Keeper.label(left,field) if j<6 else field.capitalize(),Rect2(152,y-3,250,30),24,Style.WHITE,false,Style.CENTRE)
		Style.duel(s,Rect2(100,y+28,354,8),maxf(a-20,1),maxf(b-20,1),Color(Style.GOLD,1.0 if a>=b else .42),Color(Style.LIME,1.0 if b>=a else .42))
