extends Control
## Footer prompts. They show keys or controller buttons depending on which
## device was used last.

const Style = preload("res://ui/style.gd")
const KEYS = {"A":"ENTER","B":"ESC","LB":"Q","RB":"E","DPAD":"ARROWS","START":"ESC","VIEW":"C","X":"L"}
static var pad := false
## Other names for the keys, for prompts of the match instead of the menus.
var names := {}
var items := []
var detail := ""
var warn := false
## Dark plate behind the prompts, for use over the match.
var plate := false

func _ready():
	add_to_group("prompts")
	mouse_filter = Control.MOUSE_FILTER_IGNORE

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

func _draw():
	var x = 0.0
	var h = 34.0
	if plate:
		Style.slab(self,Rect2(Vector2.ZERO,size),Style.blue("0f2f63c8"),Style.blue("07193ad8"),0,size.y*Style.SLANT)
		x = 30.0
	for item in items:
		for key in item[0].split("+"):
			x += Style.glyph(self,key if pad else names.get(key,KEYS.get(key,key)),Vector2(x,(size.y-h)*.5),h,not pad)+6
		x += 6
		x += Style.text(self,item[1],Rect2(x,0,420,size.y),26,Style.WHITE)+34
	if detail!="":
		Style.text(self,detail,Rect2(x,0,size.x-x,size.y),25,Style.CORAL if warn else Style.SOFT,false,Style.RIGHT)
