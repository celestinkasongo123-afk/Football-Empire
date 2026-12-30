extends Control
## Footer prompts. They show keys or controller buttons depending on which
## device was used last.

const Style = preload("res://ui/style.gd")
const Controls = preload("res://game/controls.gd")
const KEYS = {"A":"ENTER","B":"ESC","LB":"Q","RB":"E","DPAD":"ARROWS","START":"ESC","VIEW":"C","X":"L","Y":"SPACE"}
static var pad := false
## Other names for the keys, for prompts of the match instead of the menus.
var names := {}
var items := []
var detail := ""
var warn := false
## Dark plate behind the prompts, for use over the match.
var plate := false

## The way back can also be clicked. Where it was drawn, and whether the mouse is on it.
var way := Rect2()
var near := false

func _ready():
	add_to_group("prompts")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(func():
		near = true
		queue_redraw())
	mouse_exited.connect(func():
		near = false
		queue_redraw())

## Everything else on the bar lets the mouse through.
func _has_point(point: Vector2) -> bool: return way.has_point(point)

func _gui_input(event: InputEvent):
	if not (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed): return
	accept_event()
	var press = InputEventAction.new()
	press.action = "pause_game" if items.any(func(item): return item[0]=="START") else "ui_cancel"
	press.pressed = true
	Input.parse_input_event(press)

## Call with every input event. Redraws the prompts when the device changes.
static func watch(event: InputEvent, tree: SceneTree):
	var now = pad
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value)>.5):
		now = true
	elif event is InputEventKey or event is InputEventMouseButton:
		now = false
	if now!=pad:
		pad = now
		tree.call_group("prompts","queue_redraw")

## Prompts of a match follow the buttons that were chosen, those of the menus do not change.
func word(key: String) -> String:
	if key=="VIEW" or not names.is_empty(): return Controls.shown(key,pad)
	return key if pad else KEYS.get(key,key)

func _draw():
	var x = 0.0
	var h = 34.0
	if plate:
		Style.slab(self,Rect2(Vector2.ZERO,size),Style.blue("0f2f63c8"),Style.blue("07193ad8"),0,size.y*Style.SLANT)
		x = 30.0
	way = Rect2()
	for item in items:
		var start = x
		var back = item[0] in ["B","START"]
		for key in item[0].split("+"):
			x += Style.glyph(self,word(key),Vector2(x,(size.y-h)*.5),h,not pad)+6
		x += 6
		x += Style.text(self,item[1],Rect2(x,0,420,size.y),26,Style.LIME if back and near else Style.WHITE)+34
		if back: way = Rect2(start-10,0,x-start-4,size.y)
	mouse_filter = Control.MOUSE_FILTER_STOP if way.has_area() else Control.MOUSE_FILTER_IGNORE
	if detail!="":
		Style.text(self,detail,Rect2(x,0,size.x-x,size.y),25,Style.CORAL if warn else Style.SOFT,false,Style.RIGHT)
