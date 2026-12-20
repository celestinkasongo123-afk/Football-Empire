extends Control

const ATLAS = preload("res://art/matchday.png")
const DISPLAY = preload("res://art/Display.ttf")
const UI = preload("res://art/Interface.ttf")
const LIME = Color("cbff40")
var dim := false
var brand = {}

static func photo(node, index:int, area:Rect2, anchor:=0.5):
	# Each photograph occupies a quadrant. Crop inside it to prevent edge bleed.
	var src = Rect2(3+768*(index%2),3+512*(index/2),762,506)
	var h = src.size.x*area.size.y/area.size.x
	if h<src.size.y:
		src.position.y += (src.size.y-h)*anchor
		src.size.y = h
	else:
		var w = src.size.y*area.size.x/area.size.y
		src.position.x += (src.size.x-w)*0.5
		src.size.x = w
	node.draw_texture_rect_region(ATLAS,area,src)

static func fade(node, area:Rect2, a:Color, b:Color, vertical:=false):
	var p = area.position
	var u = Vector2(area.size.x,0)
	var v = Vector2(0,area.size.y)
	node.draw_polygon([p,p+u,p+u+v,p+v],[a,a,b,b] if vertical else [a,b,b,a])

static func logo(node,x,y,accent=LIME):
	node.draw_set_transform(Vector2(x,y),0)
	for i in 3:
		var u = Vector2(12*i,0)
		node.draw_colored_polygon([u,u+Vector2(7,0),u+Vector2(-8,54),u+Vector2(-15,54)],Color(accent,.25+i*.25))
	node.draw_colored_polygon([Vector2(36,0),Vector2(114,0),Vector2(99,54),Vector2(21,54)],accent)
	node.draw_string(DISPLAY,Vector2(39,47),"FE",HORIZONTAL_ALIGNMENT_LEFT,-1,60,Color("061533"))
	node.draw_set_transform(Vector2.ZERO)

func _draw():
	photo(self,3,Rect2(0,0,1920,1080),0.8)
	fade(self,Rect2(0,0,1920,1080),Color("02112ae0"),Color("08164f45"),true)
	if dim:
		draw_rect(Rect2(0,0,1920,1080),Color("091831cb"))
	else:
		fade(self,Rect2(0,795,1920,285),Color("02112900"),Color("020c21ee"),true)
	for i in 3:
		var x = 1370+70*i
		draw_colored_polygon([Vector2(x,0),Vector2(x+53,0),Vector2(x-310,1080),Vector2(x-363,1080)],Color("668aff0a"))

	if not brand.is_empty():
		fade(self,Rect2(0,0,1920,1080),Color(brand.base,.89),Color(brand.panel,.55))
		for j in 6:
			var pos = 80*j+1190
			var drift = [470,-220,0,830][brand.layout]
			var point = Vector2(pos,0)
			var v = Vector2(-drift,1080)
			var w = Vector2(17 if j%2 else 49,0)
			draw_colored_polygon([point,point+w,point+w+v,point+v],Color(brand.stripe,.15))
		draw_rect(Rect2(0,0,1920,7),brand.stripe)
