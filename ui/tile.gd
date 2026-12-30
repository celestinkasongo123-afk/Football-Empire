extends Button
## Menu tile or tab. One tile is focused at a time and takes the lime plate;
## everything drawn on it switches to dark ink so it stays readable.

const Art = preload("res://ui/art.gd")
const Style = preload("res://ui/style.gd")
static var LIME: Color:
	get: return Style.LIME
var photo := -1
var picture: Texture2D
var tab := false
var current := false
var caption := ""
var anchor := 0.5
var title := "":
	set(value):
		title = value
		_call_it()
var note := "":
	set(value):
		note = value
		_call_it()
var badge := ""
var mark := ""
var px := 34
## Draws extra content: receives this tile, the ink colour and focus state.
var content: Callable
var glow := 1.0:
	set(value):
		glow = value
		queue_redraw()

func _init():
	for state in ["normal","hover","focus","pressed","hover_pressed"]:
		add_theme_stylebox_override(state,StyleBoxEmpty.new())
	# `text` is there for screen readers. Everything visible is drawn below.
	for state in ["font_color","font_hover_color","font_focus_color","font_pressed_color","font_hover_pressed_color","font_disabled_color","font_outline_color"]:
		add_theme_color_override(state,Color.TRANSPARENT)
	add_theme_font_size_override("font_size",1)
	clip_text = true
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	gui_input.connect(preload("res://ui/pad.gd").hover.bind(self))
	focus_entered.connect(_focused)
	focus_exited.connect(queue_redraw)

func _ready(): _call_it()

# Drawn text is invisible to screen readers, so name the control for them.
func _call_it():
	if tab: accessibility_name = caption
	elif title!="": accessibility_name = title.replace("\n"," ")+("" if note=="" else ". "+note)

func _focused():
	if OS.has_environment("FE_TEST") or tab:
		glow = 1.0
		return
	glow = 0.0
	create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_property(self,"glow",1.0,.18)

func _tab(active: bool):
	var area = Rect2(Vector2.ZERO,size)
	var lean = size.y*Style.SLANT
	var tone = Style.WHITE
	if active:
		Style.slab(self,area,Style.HOT,Style.WARM,0,lean)
		tone = Style.NAVY
	elif current:
		Style.slab(self,area,Style.blue("2a63ff70"),Style.blue("2a63ff18"),0,lean)
		Style.slab(self,Rect2(0,size.y-5,size.x-lean+1,5),LIME)
		tone = LIME
	Style.text(self,caption,area,30,tone,true,Style.CENTRE)

func _draw():
	var active = has_focus()
	if tab:
		_tab(active)
		return
	var area = Rect2(Vector2.ZERO,size)
	var cut = clampf(size.y*.16,16,40)
	var pictured = photo>=0 or picture!=null
	var ink = Style.WHITE
	if pictured:
		if picture:
			Art.plate(self,picture,Art.cover(picture,area,Vector2(.5,anchor)),area,cut)
		else:
			Art.plate(self,Art.ATLAS,Art.region(photo,area,anchor),area,cut)
		Style.slab(self,area,Style.blue("05122a10"),Style.blue("040f27b8"),cut)
		Art.fade(self,Rect2(0,0,size.x*.78,size.y),Style.blue("04102ae8"),Style.blue("04102a00"))
	elif active:
		Style.slab(self,area,Style.HOT,Style.WARM,cut)
		ink = Style.NAVY
	else:
		Style.slab(self,area,Style.blue("14376ff2"),Style.blue("0a2149f6"),cut)
		draw_rect(Rect2(0,0,size.x,2),Color("ffffff2e"))
	if active:
		for i in 3:
			Style.frame(self,area.grow(3.0+i*3),Color(LIME,(.36-.10*i)*glow),4,cut)
		if pictured:
			Style.frame(self,area.grow(-1),LIME,5,cut)
	else:
		Style.frame(self,area,Color(Style.LINE,.30),1.5,cut)
	if badge!="":
		var wide = Style.measure(badge,24)+34
		Style.chip(self,Rect2(34,32,wide,38),badge)
	if title!="":
		_words(active,pictured,ink)
	if content.is_valid():
		content.call(self,ink,active)

func _words(active: bool, pictured: bool, ink: Color):
	var lines = title.split("\n")
	var step = px*.94
	if pictured:
		# A slanted plate runs in behind the title of the focused picture.
		var foot = size.y-(px*.60 if note!="" else px*.34)
		var top = foot-step*lines.size()
		var x = 40.0
		if note!="": foot -= px*.12
		if active:
			for i in lines.size():
				var wide = (Style.measure(lines[i],px,true)+86)*glow
				var y = top+i*step
				Style.slab(self,Rect2(0,y,wide+step*Style.SLANT,step*.985),Style.HOT,Style.WARM,0,step*Style.SLANT)
				draw_rect(Rect2(0,y,step*Style.SLANT+2,step*.985),Style.HOT.lerp(Style.WARM,.5))
		for i in lines.size():
			Style.text(self,lines[i],Rect2(x,top+i*step,size.x-x-30,step),px,Style.NAVY if active else (LIME if i>0 else Style.WHITE),true)
		if note!="":
			Style.text(self,note,Rect2(x+3,size.y-px*.62,size.x-x-60,px*.44),clampi(roundi(px*.30),24,32),Style.WHITE)
		return
	var left = 26.0
	if mark!="" and size.y<130:
		# Short tiles keep the icon beside the words.
		Style.icon(self,mark,Vector2(left+24,size.y*.5),46,ink if active else LIME)
		left += 66
		if note=="":
			Style.text(self,title,Rect2(left,0,size.x-left-22,size.y),px,ink,true)
		else:
			Style.text(self,title,Rect2(left,size.y*.5-px*.98,size.x-left-22,px),px,ink,true)
			Style.text(self,note,Rect2(left,size.y*.5+px*.12,size.x-left-22,px*.8),24,ink if active else Style.SOFT)
		return
	var y = 20.0
	if mark!="":
		Style.icon(self,mark,Vector2(left+26,50),52,ink if active else LIME)
		y = size.y-(px*1.15+(34 if note!="" else 8))-lines.size()*step+step
	for i in lines.size():
		Style.text(self,lines[i],Rect2(left,y+i*step,size.x-left-24,step),px,ink,true)
	if note!="":
		Style.text(self,note,Rect2(left,y+lines.size()*step+2,size.x-left-24,30),24,ink if active else Style.SOFT)
