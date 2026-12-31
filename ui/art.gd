extends Control
## Backdrop shared by the menus, plus the photographs used on tiles.

const Style = preload("res://ui/style.gd")
const ATLAS = preload("res://art/matchday.png")
const STADIUM = preload("res://art/backdrop.webp")
const FROST = preload("res://art/backdrop_soft.webp")
const DISPLAY = preload("res://art/Display.ttf")
const UI = preload("res://art/Interface.ttf")
static var LIME: Color:
	get: return Style.LIME
var dim := false
## Club colour that tints the light in career screens.
var glow := Color.TRANSPARENT

## Crops one quadrant of the atlas to `area`, keeping its proportions.
static func region(index: int, area: Rect2, anchor := 0.5) -> Rect2:
	var src = Rect2(3+768*(index%2),3+512*(index/2),762,506)
	var h = src.size.x*area.size.y/area.size.x
	if h<src.size.y:
		src.position.y += (src.size.y-h)*anchor
		src.size.y = h
	else:
		var w = src.size.y*area.size.x/area.size.y
		src.position.x += (src.size.x-w)*0.5
		src.size.x = w
	return src

static func photo(node, index: int, area: Rect2, anchor := 0.5):
	node.draw_texture_rect_region(ATLAS,area,region(index,area,anchor))

## The same crop on a plate with a trimmed corner.
static func plate(node: CanvasItem, texture: Texture2D, src: Rect2, area: Rect2, cut := 0.0, tone := Color.WHITE):
	var points = Style.shape(area,cut)
	var uvs = PackedVector2Array()
	var whole = texture.get_size()
	for p in points:
		uvs.append((src.position+src.size*(p-area.position)/area.size)/whole)
	node.draw_polygon(points,[tone],uvs,texture)

static func cover(texture: Texture2D, area: Rect2, focus := Vector2(.5,.5)) -> Rect2:
	var whole = texture.get_size()
	var ratio = minf(whole.x/area.size.x,whole.y/area.size.y)
	var span = area.size*ratio
	return Rect2((whole-span)*focus,span)

static func fade(node, area: Rect2, a: Color, b: Color, vertical := false):
	Style.fade(node,area,a,b,vertical)

static func logo(node, x, y, scale := 1.0):
	var held := Style.form	# the house logo looks the same in every league
	Style.form = Style.LEAN
	node.draw_set_transform(Vector2(x,y),0,Vector2.ONE*scale)
	for i in 3:
		Style.slab(node,Rect2(12*i-15,0,22,54),Color(LIME,.25+i*.25),null,0,15)
	Style.slab(node,Rect2(21,0,93,54),Style.HOT,LIME,0,15)
	node.draw_string(DISPLAY,Vector2(39,47),"FE",HORIZONTAL_ALIGNMENT_LEFT,-1,60,Color("061533"))
	node.draw_set_transform(Vector2.ZERO)
	Style.form = held

## Light from the top right corner that dies out before every other edge.
func _corner(area: Rect2, strength: float):
	var clear = Color(glow,0)
	var middle = area.position+area.size*Vector2(.62,.34)
	draw_polygon([area.position,Vector2(area.end.x,area.position.y),middle],[clear,Color(glow,strength),Color(glow,strength*.34)])
	draw_polygon([Vector2(area.end.x,area.position.y),area.end,middle],[Color(glow,strength),clear,Color(glow,strength*.34)])
	draw_polygon([area.end,Vector2(area.position.x,area.end.y),middle],[clear,clear,Color(glow,strength*.34)])
	draw_polygon([Vector2(area.position.x,area.end.y),area.position,middle],[clear,clear,Color(glow,strength*.34)])

func _draw():
	var area = Rect2(0,0,1920,1080)
	if dim:
		draw_texture_rect(FROST,area,false)
		draw_rect(area,Style.blue("04102ab8"))
		fade(self,Rect2(0,0,1920,230),Style.blue("0b2a63a0"),Style.blue("0b2a6300"),true)
		if glow.a>0:
			_corner(Rect2(760,0,1160,760),.26)
	else:
		draw_texture_rect(STADIUM,area,false)
		fade(self,Rect2(0,0,1920,340),Style.blue("030c22e0"),Style.blue("030c2200"),true)
		fade(self,Rect2(0,900,1920,180),Style.blue("020a1c00"),Style.blue("020a1ccc"),true)
		if glow.a>0:
			_corner(Rect2(760,0,1160,420),.34)
	# Slanted light bars repeat the angle of the logo.
	for i in 3:
		var x = 1420+84*i
		draw_colored_polygon([Vector2(x,0),Vector2(x+52,0),Vector2(x-250,1080),Vector2(x-302,1080)],Color("9db9ff0b"))
