extends CanvasLayer
## The picture is wiped away with the colours and the crest of a club when it jumps to
## another place: corners, free kicks, penalties, replays, the next kick-off. It lies over all
## pages, so the page underneath can change while nothing of it can be seen.

const Style = preload("res://ui/style.gd")
const HOLD := .05
const OUT := .36
var sheet := Control.new()
var clock := -1.0
var lead := .18
var tones := [Color("0f2f63"),Color("07193a")]
var crest: Callable

func _init() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(sheet)
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.draw.connect(_draw_it)
	sheet.visible = false

func running() -> bool: return clock >= 0

## Covers the picture within `seconds`, or at once with 0, and goes on by itself.
func sweep(seconds: float, colours: Array, badge := Callable()) -> void:
	if clock >= 0 and clock < lead+HOLD: return
	lead = seconds
	tones = colours
	crest = badge
	clock = 0.0
	sheet.visible = true
	sheet.queue_redraw()

func _process(dt: float) -> void:
	if clock < 0: return
	# A long step would make it jump, the change underneath takes a moment.
	clock += minf(dt,.034)
	if clock > lead+HOLD+OUT:
		clock = -1.0
		sheet.visible = false
	sheet.queue_redraw()

func _draw_it() -> void:
	if clock < 0: return
	var k := sheet.size/Vector2(1920,1080)
	sheet.draw_set_transform(Vector2.ZERO,0.0,k)
	var lean := 1080*Style.SLANT
	var wide := 1920.0+lean*2+420
	# From the left into the picture, a moment of rest, and out on the right.
	var at := 0.0
	if clock < lead: at = lerpf(-wide,-lean-210,ease(clock/maxf(.001,lead),.45))
	elif clock < lead+HOLD: at = -lean-210+(clock-lead)*160
	else: at = lerpf(-lean-210+HOLD*160,1920+260,ease((clock-lead-HOLD)/OUT,2.4))
	Style.slab(sheet,Rect2(at-150,0,wide*.2,1080),tones[1].darkened(.35),tones[1].darkened(.5),0,lean)
	Style.slab(sheet,Rect2(at,0,wide,1080),tones[0],tones[0].darkened(.42),0,lean)
	Style.slab(sheet,Rect2(at+wide-150,0,150,1080),tones[1],tones[1].darkened(.2),0,lean)
	Style.slab(sheet,Rect2(at+wide+10,0,46,1080),Style.LIME,Style.LIME.darkened(.2),0,lean)
	if crest.is_valid():
		var middle := at+wide*.5
		crest.call(sheet,Rect2(middle-150,390,280,300))
