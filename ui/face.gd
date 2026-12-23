extends Control
## Shows one portrait from the headshot renderer, or a quiet outline until ready.

const Style = preload("res://ui/style.gd")
var faces
var player: Dictionary
var kit: Dictionary
var plate := true

static func outline(c: CanvasItem, area: Rect2, tone: Color):
	var middle = area.get_center()
	var r = area.size.y*.19
	c.draw_circle(middle-Vector2(0,area.size.y*.12),r,tone,true,-1,true)
	var points = PackedVector2Array()
	for i in 21:
		points.append(Vector2(middle.x,area.end.y)+Vector2(cos(PI+PI*i/20)*area.size.y*.36,sin(PI+PI*i/20)*area.size.y*.27))
	c.draw_colored_polygon(points,tone)

static func paint(c: CanvasItem, area: Rect2, source, who: Dictionary, strip: Dictionary, tone := Color("ffffff2a")):
	var picture = source.portrait(who,strip) if source else null
	if picture:
		c.draw_texture_rect(picture,area,false)
	else:
		outline(c,area,tone)

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if faces: faces.ready_for.connect(func(_key): queue_redraw())

func _draw():
	var area = Rect2(Vector2.ZERO,size)
	if plate:
		var tone = Style.vivid(kit.get("shirt",Style.BLUE))
		Style.slab(self,area,Color(tone,.55).darkened(.35),Color(tone,.20).darkened(.6))
	var edge = minf(size.x,size.y)
	paint(self,Rect2((size.x-edge)*.5,size.y-edge,edge,edge),faces,player,kit)
