extends RefCounted

# 4–3–3 in match slot order. The player's selected position transposes two
# slots in Player Career, mirroring game/match.gd without changing the roster.
const DEVELOPMENT = preload("res://career/development.gd")
const CENTRES = [
	Vector2(675,720),Vector2(237,572),Vector2(469,633),Vector2(881,633),Vector2(1113,572),
	Vector2(675,486),Vector2(390,436),Vector2(960,436),
	Vector2(257,292),Vector2(675,292),Vector2(1093,292)
]
const GOLD = Color("ffd670")
const HIGHLIGHT = Color("cbff40")
const CARD = Color("172d4c")
const LIGHT = Color("eff4ff")

class Pitch extends Control:
	func _draw():
		var ink = Color("82dec95a")
		for i in 10:
			draw_rect(Rect2(0,i*60,1130,60),Color("0b5256") if i%2==0 else Color("0d5a5a"))
		draw_rect(Rect2(25,16,1080,568),ink,false,2)
		draw_line(Vector2(25,300),Vector2(1105,300),ink,2)
		draw_arc(Vector2(565,300),90,0,TAU,72,ink,2,true)
		draw_circle(Vector2(565,300),5,ink)
		for i in 2:
			draw_set_transform(Vector2(565,16+i*568),PI*i)
			draw_rect(Rect2(-264,0,528,110),ink,false,2)
			draw_rect(Rect2(-148,0,296,47),ink,false,2)
			draw_arc(Vector2(0,74),61,0.65,PI-0.65,48,ink,2,true)
			draw_circle(Vector2(0,74),4,ink)
		draw_set_transform(-position)
		for edge in [[0,2],[0,3],[1,2],[3,4],[2,5],[3,5],[1,6],[4,7],[5,6],[5,7],[6,8],[7,10],[6,9],[7,9],[8,9],[9,10]]:
			draw_line(CENTRES[edge[0]],CENTRES[edge[1]],Color("9ee9cf85"),3,true)

# Lightweight original vector portraits follow the same kit and appearance
# choices as the 3D athletes. No cameras or 3D player instances in this menu.
class Portrait extends Control:
	var kit: Dictionary
	var player: Dictionary
	func _poly(points:Array, c:Color):
		draw_colored_polygon(PackedVector2Array(points),c)
	func _draw():
		var seed_id = player.number*7
		var skin = Color(["f0b28d","d48b58","995438","62382b"][player.get("skin",seed_id%4)])
		var cut = player.get("hair",(seed_id/3)%4)
		var hair = Color(["261a15","573221","1a1515","382e29"][cut])
		var shirt = Color("ffce36") if player.position=="GK" else kit.shirt
		var trim = CARD if player.position=="GK" else kit.trim
		draw_set_transform(Vector2(size.x/2,0),0,Vector2.ONE*size.y/100)
		_poly([Vector2(-50,100),Vector2(-44,82),Vector2(-15,69),Vector2(15,69),
			Vector2(44,82),Vector2(50,100)],shirt)
		_poly([Vector2(-39,80),Vector2(0,93),Vector2(39,80),Vector2(35,78),
			Vector2(0,88),Vector2(-35,78)],trim)
		draw_rect(Rect2(-11,51,22,22),skin.darkened(0.18))
		draw_circle(Vector2(0,69),12,skin.darkened(0.18))
		for s in [-1,1]:
			draw_circle(Vector2(s*22,42),5,skin.darkened(0.12))
		var jaw = 15+player.id%4
		draw_circle(Vector2(0,31),23,skin)
		_poly([Vector2(-23,31),Vector2(-jaw,57),Vector2(-7,66),Vector2(7,66),
			Vector2(jaw,57),Vector2(23,31)],skin)
		_poly([Vector2(15,27),Vector2(23,31),Vector2(jaw,57),Vector2(7,66),Vector2(0,66),
			Vector2(11,56)],Color("4e27252a"))
		match cut:
			0:
				_poly([Vector2(-22,39),Vector2(-24,20),Vector2(-16,8),Vector2(15,8),
					Vector2(24,20),Vector2(22,39),Vector2(17,23),Vector2(-17,23)],hair)
			1:
				_poly([Vector2(-22,38),Vector2(-24,19),Vector2(-14,10),Vector2(19,2),
					Vector2(26,14),Vector2(22,38),Vector2(17,21),Vector2(-17,25)],hair)
				draw_line(Vector2(-12,16),Vector2(16,8),hair.lightened(.15),3)
			2:
				for n in 9:
					draw_circle(Vector2(21*cos(PI*n/8.0),29-18*sin(PI*n/8.0)),10,hair)
				draw_circle(Vector2(0,18),8,hair)
			3:
				draw_arc(Vector2(0,31),22,PI*1.1,PI*1.9,36,hair,3,true)
		for s in [-1,1]:
			draw_line(Vector2(s*5,36),Vector2(s*15,34),hair,3,true)
			draw_circle(Vector2(s*10,41),2.1,Color("18191e"))
		draw_line(Vector2(0,43),Vector2(-2,50),skin.darkened(.3),2)
		draw_line(Vector2(-6,55),Vector2(6,55),skin.darkened(.53),2,true)

class CardButton extends Button:
	var player: Dictionary
	var pinned := false
	func _draw():
		var base = HIGHLIGHT if has_focus() else GOLD if pinned else CARD
		var ink = CARD if pinned or has_focus() else LIGHT
		var font = ThemeDB.fallback_font
		var width = size.x
		draw_rect(Rect2(0,5,width,size.y),Color("06182f73"))
		draw_rect(Rect2(Vector2.ZERO,size),base)
		draw_rect(Rect2(0,0,5,size.y),GOLD if pinned else Color("5281ff"))
		draw_string(font,Vector2(14,34),str(player.rating),HORIZONTAL_ALIGNMENT_LEFT,58,29,ink)
		draw_string(font,Vector2(14,59),player.position,HORIZONTAL_ALIGNMENT_LEFT,62,19,ink)
		draw_string(font,Vector2(14,81),"#%d"%player.get("shirt",player.number),HORIZONTAL_ALIGNMENT_LEFT,62,16,ink)
		var name_text = player.name.get_slice(" ",player.name.get_slice_count(" ")-1)
		draw_rect(Rect2(0,88,width,32),Color("ffffff12"))
		draw_string(font,Vector2(5,111),name_text,HORIZONTAL_ALIGNMENT_CENTER,width-10,20,ink)

var cards: Array = []
var details: Control
var selected := -1
var hint: Label
var manager: bool

func show_panel(app):
	app.clear("formation")
	app.header("Squad   /   "+app.career.club)
	app.label("4 – 3 – 3     /     "+app.TACTICS[app.career.tactic+1].to_upper(),1050,142,26,app.LIME,390,true)
	manager = app.career.mode=="manager"
	selected = -1
	cards.clear()
	app.put(Pitch.new(),110,215,1130,600)
	app.rect(1260,215,550,600,app.PANEL)
	app.label("BENCH",110,839,25,GOLD,165,true)
	hint = app.label("",294,839,23,app.DIM,1516)
	details = app.put(Control.new(),1260,215,550,600)
	details.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lineup = app.career.squad()
	var star_slot = 9 if manager else DEVELOPMENT.role_slot(lineup[9].position)
	for i in lineup.size():
		var card = CardButton.new()
		card.player = lineup[i]
		card.tooltip_text = card.player.name
		card.flat = true
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for state in ["normal","hover","focus","pressed"]:
			card.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		var place = star_slot if i==9 else 9 if i==star_slot else i
		var pos = CENTRES[place]-Vector2(83,60) if place<11 else Vector2(110+245*(place-11),899)
		var w = 166 if i<11 else 230
		app.put(card,pos.x,pos.y,w,120)
		var portrait = Portrait.new()
		portrait.player = card.player
		portrait.kit = app.club_kit()
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		portrait.position = Vector2(w-94 if i<11 else 95,1)
		portrait.size = Vector2(89,87)
		card.add_child(portrait)
		card.gui_input.connect(app.pad.hover.bind(card))
		card.focus_entered.connect(_preview.bind(app,i))
		card.focus_exited.connect(card.queue_redraw)
		card.pressed.connect(_select.bind(app,i))
		cards.append(card)
	var back = app.button("Back",108,app.hub,1510,300,73)
	_link_controls(back,star_slot)
	cards[9].grab_focus()

# CanvasLayer siblings are separate focus roots. Supply spatial navigation
# explicitly so every card is reachable, including after a role change.
func _link_controls(back,star_slot):
	var by_place = cards.duplicate()
	by_place[9] = cards[star_slot]
	by_place[star_slot] = cards[9]
	by_place.append(back)
	# left, up, right, down in pitch order. Index 18 is the Back button.
	var routes = [
		[2,5,3,13],[4,6,2,11],[1,6,0,12],[0,7,4,14],[3,7,1,15],
		[6,9,7,0],[7,8,5,2],[5,10,6,3],[10,18,9,6],[8,18,10,5],[9,18,18,7],
		[17,1,12,8],[11,2,13,8],[12,0,14,9],[13,3,15,10],[14,4,16,10],
		[15,4,17,18],[16,18,11,18],[10,17,8,10]
	]
	for i in by_place.size():
		var control = by_place[i]
		for side in 4:
			control.set_focus_neighbor(side,control.get_path_to(by_place[routes[i][side]]))
		control.focus_next = control.get_path_to(by_place[(i+1)%by_place.size()])
		control.focus_previous = control.get_path_to(by_place[i-1])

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

func _text(app,value,x,y,size_px,color,width,strong=false):
	var l = Label.new()
	l.text = str(value)
	l.add_theme_font_size_override("font_size",size_px)
	if strong:
		l.add_theme_font_override("font",app.bold)
	l.add_theme_color_override("font_color",color)
	l.position = Vector2(x,y)
	l.size = Vector2(width,1.5*size_px)
	l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	details.add_child(l)

func _bar(x,y,w,h,color):
	var strip = ColorRect.new()
	strip.position = Vector2(x,y)
	strip.size = Vector2(w,h)
	strip.color = color
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	details.add_child(strip)

func _preview(app,i):
	var p = cards[i].player
	cards[i].queue_redraw()
	for child in details.get_children():
		child.free()
	var comparing = selected>=0 and selected!=i
	var other = cards[selected].player if selected>=0 else {}
	if selected<0:
		hint.text = "Select a starter and a reserve to swap." if manager else "Select a player to compare attributes, then focus another card."
	else:
		var action = "Choose a reserve" if selected<11 else "Choose a starter"
		hint.text = other.name+" selected   •   "+(action if manager else "Focus another card to compare")+"   •   Select again to clear"
	_bar(0,0,550,6,app.LIME)
	_text(app,("STARTING XI" if i<11 else "BENCH")+("   /   "+p.dob if p.has("uid") else ""),29,28,20,GOLD,398,true)
	_text(app,p.name,27,72,34,app.PAPER,400,true)
	_text(app,str(p.rating),431,36,59,app.LIME,110,true)
	_text(app,"OVR",446,117,20,app.DIM,103,true)
	_text(app,"%s    •    %s    •    Age %d"%[p.position,p.nation,p.age],29,134,23,app.DIM,400)
	_text(app,"%s foot    /    %d fitness    /    %d potential"%[p.foot,p.fitness,p.potential],29,181,21,app.DIM,508)
	_bar(29,233,492,2,Color("375178"))
	for j in DEVELOPMENT.TRAITS.size():
		var field = DEVELOPMENT.TRAITS[j]
		var y = 261+j*54
		var val = p[field]
		_text(app,field.capitalize(),29,y,23,app.PAPER,165)
		_bar(185,y+13,174,10,app.INK)
		_bar(185,y+13,174*val/100.0,10,app.LIME if val>=75 else Color("719cff"))
		_text(app,val,383,y,23,app.PAPER,60,true)
		if comparing:
			var diff = val-other[field]
			_text(app,"%+d"%diff,456,y,21,app.LIME if diff>=0 else Color("ffad76"),85,true)
