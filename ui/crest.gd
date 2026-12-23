extends Control
## Generated club badge. The emblem and colours follow the same rules as the
## badge printed on the match shirt, so a club looks the same in both places.

const Style = preload("res://ui/style.gd")
const Kits = preload("res://game/kits.gd")
const TEXT = ["NFC","EMC","WBU","RDG","KVA","HIL","HAV","STM","ASH","OAK","RIV","CAL"]
const PREFIXES = ["REAL","FC","AC","AS","SC","SV","RC","RSC","AFC","CF","SSC","CD"]
const NOVELTY = Color("f4c542")
static var emblems := []
static var textures := {}

var club := 0
var primary := Color.WHITE
var code := ""

static func outline(inset := 0.0) -> PackedVector2Array:
	var points = PackedVector2Array([Vector2(60,3),Vector2(113,15),Vector2(108,78),Vector2(94,102),Vector2(60,125),Vector2(26,102),Vector2(12,78),Vector2(7,15)])
	for i in points.size():
		points[i] = points[i].move_toward(Vector2(60,60),inset)
	return points

static func _emblem(kind: int) -> Array:
	if emblems.is_empty():
		var field = outline(14)
		var bars = [[Vector2(31,0),Vector2(43,0),Vector2(43,130),Vector2(31,130)],[Vector2(54,0),Vector2(66,0),Vector2(66,130),Vector2(54,130)],[Vector2(77,0),Vector2(89,0),Vector2(89,130),Vector2(77,130)]]
		var chevrons = [[Vector2(0,66),Vector2(60,24),Vector2(120,66),Vector2(120,46),Vector2(60,4),Vector2(0,46)],[Vector2(0,116),Vector2(60,82),Vector2(120,116),Vector2(120,136),Vector2(60,102),Vector2(0,136)]]
		var ring = []
		for i in 41: ring.append(Vector2(60,60)+Vector2.from_angle(i*TAU/40)*43)
		for i in 41: ring.append(Vector2(60,60)+Vector2.from_angle(-i*TAU/40)*31)
		var half = [[Vector2(0,0),Vector2(120,0),Vector2(0,132)]]
		for group in [bars,chevrons,[ring],half]:
			var pieces = []
			for piece in group:
				pieces.append_array(Geometry2D.intersect_polygons(field,PackedVector2Array(piece)))
			emblems.append(pieces)
	return emblems[kind]

static func short(name: String) -> String:
	var words = name.to_upper().split(" ",false)
	if name.begins_with("Real Madrid"): return "RMA"
	if name.begins_with("Real Sociedad"): return "RSO"
	if words.size()>1 and words[0] in PREFIXES:
		return words[0].left(1)+words[1].left(2)
	return name.left(3).to_upper()

static func _path(points: PackedVector2Array) -> String:
	var out := "M"
	for p in points:
		out += "%.2f %.2f "%[p.x,p.y]
	return out+"Z"

static func _hex(tone: Color) -> String:
	return "#"+tone.to_html(false)

## The badge without its letters, rasterised once with smooth edges.
static func texture(index: int) -> Texture2D:
	if not textures.has(index):
		var kit = Kits._club(index)
		var id: int = kit.club
		var trim: Color = kit.trim if Kits.distance(kit.shirt,kit.trim)>.35 else NOVELTY
		var field: Color = kit.shirt
		var svg = '<svg xmlns="http://www.w3.org/2000/svg" width="240" height="256" viewBox="0 0 120 128"><defs>'
		svg += '<linearGradient id="f" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient>'%[_hex(field.lightened(.10)),_hex(field.darkened(.24))]
		svg += '<linearGradient id="t" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient></defs>'%[_hex(trim.lightened(.12)),_hex(trim.darkened(.22))]
		svg += '<path d="%s" fill="url(#t)" stroke="url(#t)" stroke-width="3" stroke-linejoin="round"/>'%_path(outline(2))
		svg += '<path d="%s" fill="%s"/>'%[_path(outline(5.5)),_hex(Style.NAVY)]
		svg += '<path d="%s" fill="url(#f)"/>'%_path(outline(9))
		for piece in _emblem(posmod(id/4+id,4)):
			svg += '<path d="%s" fill="url(#t)"/>'%_path(piece)
		svg += '<path d="M60 12 L104 22 L101 46 L19 58 L16 22 Z" fill="#ffffff" fill-opacity=".14"/>'
		svg += '<rect x="7" y="43" width="106" height="37" fill="url(#t)"/><rect x="7" y="45.6" width="106" height="31.8" fill="%s"/></svg>'%_hex(Style.NAVY)
		var image = Image.new()
		image.load_svg_from_string(svg)
		image.generate_mipmaps()
		textures[index] = ImageTexture.create_from_image(image)
	return textures[index]

## Draws the badge for a club into `area`, keeping its proportions.
static func paint(c: CanvasItem, area: Rect2, index: int, letters: String) -> void:
	var scale = minf(area.size.x/120.0,area.size.y/128.0)
	var place = Rect2(area.position+(area.size-Vector2(120,128)*scale)*.5,Vector2(120,128)*scale)
	c.draw_texture_rect(texture(index),place,false)
	Style.text(c,letters,Rect2(place.position+Vector2(12,45)*scale,Vector2(96,33)*scale),maxi(6,roundi(34*scale)),Style.WHITE,true,Style.CENTRE)

func _draw():
	paint(self,Rect2(Vector2.ZERO,size),club,code)
