extends Button
## Standard button. The label comes from `text`, so a screen can write
## "Shadows    /    High   ›" and get the value and arrow set on the right.

const Style := preload("res://ui/style.gd")
static var slash: RegEx

## Icon name from Style.icon, drawn before the label.
var mark := "":
	set(value):
		mark = value
		queue_redraw()
## Main action on a page: headline type on a bright plate.
var strong := false
## Selected tab, or a pinned row.
var chosen := false:
	set(value):
		chosen = value
		queue_redraw()
var centred := false
## Large value in club colours for destructive or notable choices.
var tint := Color.TRANSPARENT
var px := 0
## Steps the value: receives -1 or 1. Bumpers use it anywhere; left and right
## use it when `sideways` is set.
var nudge: Callable
var sideways := false
## Draws the row itself instead of the label. Receives this button, the ink
## colour and the focus state.
var content: Callable
var bare := false	# no plate of its own
## Where the two arrows of a stepping row were drawn. A click on one of them
## steps that way, a click anywhere else presses the row.
var arrows := Vector2(-1,-1)
## The arrow under the mouse: -1, 0 or 1.
var hot := 0
signal stepped

func _init() -> void:
	for state in ["normal","hover","focus","pressed","hover_pressed","disabled"]:
		add_theme_stylebox_override(state,StyleBoxEmpty.new())
	# The engine keeps `text` for accessibility; the plate draws the visible copy.
	for state in ["font_color","font_hover_color","font_focus_color","font_pressed_color","font_hover_pressed_color","font_disabled_color","font_outline_color"]:
		add_theme_color_override(state,Color.TRANSPARENT)
	add_theme_font_size_override("font_size",1)
	clip_text = true
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	mouse_exited.connect(func():
		hot = 0
		queue_redraw())

## Which way a click at `x` steps.
func way_at(x: float) -> int:
	if arrows.x < 0 or disabled or not nudge.is_valid(): return 0
	if absf(x-arrows.x) <= 38: return -1
	return 1 if x >= arrows.y-38 else 0

## Draws both arrows and remembers where they are.
func stepper(left: float, right: float, y: float, tone: Color, px := 9.0) -> void:
	arrows = Vector2(left,right)
	for way: int in [-1,1]:
		var at := Vector2(left if way < 0 else right,y)
		if hot == way: draw_circle(at,px*2.1,Color(tone,.22),true,-1,true)
		Style.chevron(self,at,way*(px*1.2 if hot == way else px),tone)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var over := way_at(event.position.x)
		if over != hot:
			hot = over
			queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var way := way_at(event.position.x)
		if way != 0:
			accept_event()
			grab_focus()
			stepped.emit()
			nudge.call(way)
			return
	if sideways and nudge.is_valid():
		for way in [["ui_left",-1],["ui_right",1]]:
			if event.is_action_pressed(way[0],true):
				accept_event()
				nudge.call(way[1])
				return

## Splits the text into a label, a value and whether an arrow follows.
func parts() -> Array:
	if slash == null:
		slash = RegEx.create_from_string("\\s{2,}/\\s{2,}")
	var raw := text.strip_edges()
	var arrow := raw.ends_with("›") or raw.ends_with("→")
	if arrow: raw = raw.left(-1).strip_edges()
	var found := slash.search(raw)
	if found:
		return [raw.left(found.get_start()),raw.substr(found.get_end()).strip_edges(),arrow]
	return [raw,"",arrow]

func _draw() -> void:
	var active := has_focus()
	if bare:
		# Somebody else drew what lies below, only the content goes on top.
		if content.is_valid(): content.call(self,Style.WHITE,active)
		return
	var area := Rect2(Vector2.ZERO,size)
	var cut := minf(18.0,size.y*.28)
	var ink := Style.WHITE
	var value_ink := Style.LIME
	if disabled:
		Style.slab(self,area,Style.blue("0b1f42b0"),Style.blue("081937b0"),cut)
		ink = Style.MUTE
	elif active:
		for i in 3:
			Style.frame(self,area.grow(2.0+i*2.5),Color(Style.LIME,.30-.09*i),3,cut)
		Style.slab(self,area,Style.HOT,Style.WARM,cut)
		ink = Style.NAVY
		value_ink = Style.NAVY
	elif chosen:
		Style.slab(self,area,Style.blue("1c4c97"),Style.blue("12356f"),cut)
		draw_rect(Rect2(0,size.y-5,size.x-cut*.62,5),Style.LIME)
	elif strong:
		ink = Style.action(self,area,cut)
	else:
		Style.slab(self,area,Style.blue("15366a"),Style.blue("0e2852"),cut)
		draw_rect(Rect2(0,0,size.x,1.5),Color("ffffff24"))
		draw_rect(Rect2(0,0,5,size.y),Color(Style.LINE,.62) if tint.a == 0 else tint)
	if content.is_valid():
		content.call(self,ink,active)
		return
	var part := parts()
	var font_px := px if px else mini(31 if not strong else 36,roundi(size.y*(.43 if not strong else .47)))
	var left := 26.0
	var right := size.x-22.0
	if mark != "":
		Style.icon(self,mark,Vector2(left+size.y*.22,size.y*.5),size.y*.50,ink if active or disabled else Style.LIME)
		left += size.y*.58+4
	var steps: bool = nudge.is_valid() and part[1] != ""
	if part[2] and not steps:
		Style.chevron(self,Vector2(right-6,size.y*.5),font_px*.30,ink if active or strong else Style.LIME)
		right -= 26
	if steps: right -= 34
	if part[1] != "":
		var room := right-left
		var wide := minf(Style.measure(part[1],font_px),room*.58)
		Style.text(self,part[1],Rect2(right-wide,0,wide,size.y),font_px,value_ink,false,Style.RIGHT)
		if steps: stepper(right-wide-24,size.x-28,size.y*.5,ink if active else Style.LIME,minf(9,font_px*.30))
		right -= wide+(48 if steps else 18)
	Style.text(self,part[0].to_upper() if strong else part[0],Rect2(left,0,right-left,size.y),font_px,ink,strong,Style.CENTRE if centred else Style.LEFT)
