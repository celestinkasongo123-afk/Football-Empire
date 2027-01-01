extends RefCounted
## The shared Football Empire look: palette, type, slanted panels, meters,
## button prompts and line icons. Screens draw with these helpers so every
## page keeps the same shapes, spacing and emphasis.

const DISPLAY := preload("res://art/Display.ttf")
const UI := preload("res://art/Interface.ttf")

const NAVY := Color("061735")
const WHITE := Color("f7fbff")
const SOFT := Color("b4caee")
const MUTE := Color("7f9ac8")
const GOLD := Color("ffd35c")
const CORAL := Color("ff7d5e")
const BLUE := Color("2a63ff")
const LINE := Color("7ea6ea")
const PLATE := Color("0c2650")
const DEEP := Color("071a3a")
# The same angle as the italic headline type and the logo bars.
const SLANT := .28

const LEFT := HORIZONTAL_ALIGNMENT_LEFT
const CENTRE := HORIZONTAL_ALIGNMENT_CENTER
const RIGHT := HORIZONTAL_ALIGNMENT_RIGHT

static var boxes := {}

# ---- league colours ----

const HOUSE := Color("cbff40")
## Accent of the page, with a lighter and a darker step for lit plates.
static var LIME := HOUSE
static var HOT := Color("e0ff8a")
static var WARM := Color("b4ec24")
## Main buttons carry the second colour of a league.
static var ACT := Color("3a78ff")
static var dye := {}
## Shape of the plates of a competition: slanted, slanted back, square, round, notched, arrow.
enum {LEAN,BACK,FLAT,ROUND,NOTCH,ARROW}
static var form := LEAN
static var league := {}

## Pages that belong to a league or tournament take its accent and hue. An empty
## palette brings back the house colours.
static func theme(palette: Dictionary) -> void:
	if league.get("key","") == palette.get("key",""): return
	league = palette
	dye.clear()
	LIME = palette.get("accent",HOUSE)
	form = palette.get("form",LEAN)
	HOT = Color("e0ff8a") if palette.is_empty() else LIME.lightened(.38)
	WARM = Color("b4ec24") if palette.is_empty() else LIME.darkened(.13)
	ACT = Color("3a78ff") if palette.is_empty() else Color(palette.stripe).lerp(Color(palette.panel),.12)

## Plate of a main button. Returns the ink that reads on it.
static func action(c: CanvasItem, area: Rect2, cut: float) -> Color:
	slab(c,area,ACT.lightened(.06),ACT.darkened(.24),cut)
	return NAVY if ACT.srgb_to_linear().get_luminance() > .36 else WHITE

## A house blue, moved to the hue of the league on screen. Luminance is kept,
## so text stays as readable as it is on the original.
static func blue(hex: String) -> Color:
	if league.is_empty(): return Color(hex)
	if not dye.has(hex):
		var from := Color(hex)
		var hue: Color = league.panel
		var full := Color.from_hsv(hue.h,clampf(hue.s,.30,.86)*clampf(from.s/.86,.2,1.),1).srgb_to_linear()
		var level := from.srgb_to_linear().get_luminance()/maxf(full.get_luminance(),.001)
		var out := Color(full.r*level,full.g*level,full.b*level)
		var peak := maxf(out.r,maxf(out.g,out.b))
		if peak > 1: out = out.lerp(Color.WHITE,1-1/peak).clamp()
		out = out.linear_to_srgb()
		dye[hex] = Color(out,from.a)
	return dye[hex]

# ---- shapes ----

## The outline of a leaning plate in the shape of the competition on screen.
static func formed(area: Rect2, lean: float) -> PackedVector2Array:
	var p := area.position
	var q := area.end
	var k := minf(absf(lean),minf(26.0,minf(area.size.x,area.size.y)*.45))
	match form:
		BACK: return PackedVector2Array([p,Vector2(q.x-lean,p.y),q,Vector2(p.x+lean,q.y)])
		NOTCH: return PackedVector2Array([Vector2(p.x+k,p.y),Vector2(q.x,p.y),Vector2(q.x,q.y-k),Vector2(q.x-k,q.y),Vector2(p.x,q.y),Vector2(p.x,p.y+k)])
		ARROW: return PackedVector2Array([p,Vector2(q.x-k,p.y),Vector2(q.x,p.y+area.size.y*.5),Vector2(q.x-k,q.y),Vector2(p.x,q.y),Vector2(p.x+k,p.y+area.size.y*.5)])
		ROUND:
			# A little less than half, or two corners would share a point and nothing is drawn.
			var r := minf(24.0,minf(area.size.x,area.size.y)*.48)
			var out := PackedVector2Array()
			for corner in 4:
				var at := Vector2(q.x-r if corner in [0,1] else p.x+r,p.y+r if corner in [0,3] else q.y-r)
				for n in 7: out.append(at+Vector2.from_angle(-PI*.5+PI*.5*corner+PI*.5*n/6.0)*r)
			return out
	return PackedVector2Array([p,Vector2(q.x,p.y),q,Vector2(p.x,q.y)])

static func shape(area: Rect2, cut := 0.0, lean := 0.0) -> PackedVector2Array:
	var p := area.position
	var q := area.end
	var out := PackedVector2Array([Vector2(p.x+lean,p.y),Vector2(q.x,p.y)])
	if cut > 0:
		out.append(Vector2(q.x-lean*(1-cut/area.size.y),q.y-cut))
		out.append(Vector2(q.x-lean-cut*.62,q.y))
	else:
		out.append(Vector2(q.x-lean,q.y))
	out.append(Vector2(p.x,q.y))
	return out

## A plate with a vertical gradient. `cut` trims the lower right corner and
## `lean` tilts both sides. Slanted edges get a feathered line, because the
## Compatibility renderer has no canvas multisampling.
static func slab(c: CanvasItem, area: Rect2, top: Color, bottom = null, cut := 0.0, lean := 0.0) -> void:
	var end: Color = top if bottom == null else bottom
	if form != LEAN and lean > 0 and cut <= 0:
		var ring := formed(area,lean)
		var shades := PackedColorArray()
		for p in ring: shades.append(top.lerp(end,(p.y-area.position.y)/maxf(area.size.y,1)))
		c.draw_polygon(ring,shades)
		if form != FLAT:
			ring.append(ring[0])
			c.draw_polyline(ring,Color(top.lerp(end,.5),top.a*.5),1.2,true)
		return
	var points := shape(area,cut,lean)
	var tones := PackedColorArray()
	for p in points:
		tones.append(top.lerp(end,(p.y-area.position.y)/maxf(area.size.y,1)))
	c.draw_polygon(points,tones)
	if cut > 0 or lean != 0:
		var last := points.size()-1
		c.draw_line(points[1],points[2],Color(tones[1],tones[1].a*.6),1.2,true)
		if cut > 0:
			c.draw_line(points[2],points[3],Color(end,end.a*.6),1.2,true)
		if lean != 0:
			c.draw_line(points[last],points[0],Color(tones[0],tones[0].a*.6),1.2,true)

static func frame(c: CanvasItem, area: Rect2, tone: Color, width := 2.0, cut := 0.0, lean := 0.0) -> void:
	var points := shape(area,cut,lean)
	points.append(points[0])
	points.append(points[1])
	c.draw_polyline(points,tone,width,true)

static func fade(c: CanvasItem, area: Rect2, from: Color, to: Color, vertical := false) -> void:
	var p := area.position
	var u := Vector2(area.size.x,0)
	var v := Vector2(0,area.size.y)
	c.draw_polygon([p,p+u,p+u+v,p+v],[from,from,to,to] if vertical else [from,to,to,from])

static func rounded(c: CanvasItem, area: Rect2, tone: Color, radius: float, border := Color.TRANSPARENT, width := 0) -> void:
	var key := [tone,int(radius),border,width]
	if not boxes.has(key):
		var box := StyleBoxFlat.new()
		box.bg_color = tone
		box.set_corner_radius_all(int(radius))
		box.border_color = border
		box.set_border_width_all(width)
		boxes[key] = box
	c.draw_style_box(boxes[key],area)

## The short lime bar that marks a heading.
static func tick(c: CanvasItem, x: float, y: float, h: float, tone := LIME, w := 9.0) -> void:
	slab(c,Rect2(x,y,w+h*SLANT,h),tone,null,0,h*SLANT)

# ---- type ----

static func measure(value, px: int, display := false) -> float:
	return (DISPLAY if display else UI).get_string_size(str(value),LEFT,-1,px).x

## Draws one line centred vertically in `area`. Long text shrinks a little
## before it is shortened, so names stay readable. Returns the drawn width.
static func text(c: CanvasItem, value, area: Rect2, px: int, tone := WHITE, display := false,
		align := LEFT, least := .74) -> float:
	var font: Font = DISPLAY if display else UI
	var line := str(value)
	var width := font.get_string_size(line,LEFT,-1,px).x
	if width*(least+.05) > area.size.x:
		# Clubs are called by their short name before anything is cut off.
		line = brief(line)
		width = font.get_string_size(line,LEFT,-1,px).x
	if width > area.size.x and width > 0:
		px = maxi(roundi(px*least),floori(px*area.size.x/width))
		width = font.get_string_size(line,LEFT,-1,px).x
		while width > area.size.x+1 and line.length() > 2:
			line = line.left(-2).strip_edges()+"…"
			width = font.get_string_size(line,LEFT,-1,px).x
	var x := area.position.x
	if align == CENTRE:
		x += (area.size.x-width)*.5
	elif align == RIGHT:
		x += area.size.x-width
	c.draw_string(font,Vector2(x,area.position.y+area.size.y*.5+px*.35),line,LEFT,-1,px,tone)
	return width

## A person in little space keeps the last name: "M. Holmgren Pedersen".
static func person(c: CanvasItem, name: String, area: Rect2, px: int, tone := WHITE, display := false, align := LEFT) -> float:
	var font: Font = DISPLAY if display else UI
	if " " in name and font.get_string_size(name,LEFT,-1,px).x*.79 > area.size.x: name = name[0]+". "+name.substr(name.find(" ")+1)
	return text(c,name,area,px,tone,display,align)

## What people call clubs with a long name.
const BRIEF := {"Manchester United":"Man United","Manchester City":"Man City","Nottingham Forest":"Nott'm Forest","Tottenham Hotspur":"Tottenham","Brighton & Hove Albion":"Brighton","Wolverhampton Wanderers":"Wolves","Preston North End":"Preston","West Bromwich Albion":"West Brom","Charlton Athletic":"Charlton","Queens Park Rangers":"QPR","Sheffield Wednesday":"Sheff Wed","Sheffield United":"Sheff United","Huddersfield Town":"Huddersfield",
	"Borussia Mönchengladbach":"M'gladbach","Borussia Dortmund":"Dortmund","1. FC Heidenheim 1846":"Heidenheim","Bayer 04 Leverkusen":"Leverkusen","TSG 1899 Hoffenheim":"Hoffenheim","Eintracht Frankfurt":"Frankfurt","Eintracht Braunschweig":"Braunschweig","1. FC Kaiserslautern":"Kaiserslautern","SpVgg Greuther Fürth":"Greuther Fürth",
	"Rayo Vallecano de Madrid":"Rayo Vallecano","Real Racing Club de Santander":"Racing Santander","RCD Espanyol de Barcelona":"Espanyol","RC Deportivo La Coruña":"La Coruña","Club Atlético de Madrid":"Atlético Madrid","Real Sociedad de Fútbol":"Real Sociedad","Real Betis Balompié":"Real Betis","Olympique de Marseille":"Marseille","Olympique Lyonnais":"Lyon","Racing Club de Lens":"Lens","Argentinos Juniors":"Argentinos","Sarmiento de Junín":"Sarmiento","Belgrano de Córdoba":"Belgrano","RC Strasbourg Alsace":"Strasbourg","Stade Rennais FC 1901":"Rennes","Paris Saint-Germain":"Paris SG",
	"FC Internazionale Milano":"Inter","US Sassuolo Calcio":"Sassuolo","SC Cambuur-Leeuwarden":"Cambuur","Feyenoord Rotterdam":"Feyenoord","CF Estrela da Amadora":"Estrela Amadora","Sporting Clube de Portugal":"Sporting CP","Sporting Clube de Braga":"Braga","Sport Lisboa e Benfica":"Benfica","Académico de Viseu":"Académico Viseu","SC Corinthians Paulista":"Corinthians","SK Austria Klagenfurt":"Klagenfurt","Kapfenberger SV 1919":"Kapfenberg","Schwarz-Weiß Bregenz":"Bregenz",
	"Union Saint-Gilloise":"Union SG","İstanbul Başakşehir":"Başakşehir","Independiente Rivadavia":"Ind. Rivadavia","San Martín de San Juan":"San Martín SJ","Instituto de Córdoba":"Instituto","Gimnasia de La Plata":"Gimnasia LP","Operário Ferroviário PR":"Operário","Grêmio Novorizontino SP":"Novorizontino","Independiente Medellín":"Ind. Medellín","Zhejiang Professional":"Zhejiang","Tianjin Jinmen Tiger":"Tianjin","Deportivo Guadalajara":"Guadalajara","Smouha Sporting Club":"Smouha","Ittihad El Iskandary":"Al Ittihad","SV Werder Bremen":"Werder","Sanfrecce Hiroshima":"Sanfrecce","Bosnia and Herzegovina":"Bosnia"}

static func brief(line: String) -> String:
	var loud := line == line.to_upper()
	for name in BRIEF:
		var at := line.findn(name)
		if at >= 0: line = line.left(at)+(BRIEF[name].to_upper() if loud else BRIEF[name])+line.substr(at+name.length())
	for part in [" FC"," AFC"," CF"," SC"]:
		for end in [",","."," and",":"," in"," win"," beat"]: line = line.replace(part+end,end)
		line = line.trim_suffix(part)
	return line

## Several lines of body copy. Returns the height used.
static func prose(c: CanvasItem, value: String, area: Rect2, px: int, tone := SOFT, lines := -1) -> float:
	c.draw_multiline_string(UI,area.position+Vector2(0,px),value,LEFT,area.size.x,px,lines,tone)
	return UI.get_multiline_string_size(value,LEFT,area.size.x,px,lines).y

## A headline over several lines. The type shrinks until it fits. Returns its height.
static func banner(c: CanvasItem, value: String, area: Rect2, px: int, tone := WHITE, lines := 3, align := LEFT) -> float:
	var high := 0.0
	while true:
		high = DISPLAY.get_multiline_string_size(value,align,area.size.x,px,-1).y
		if px <= 20 or high <= minf(area.size.y,DISPLAY.get_height(px)*lines+2): break
		px -= 2
	if c: c.draw_multiline_string(DISPLAY,area.position+Vector2(0,DISPLAY.get_ascent(px)),value,align,area.size.x,px,lines,tone)
	return high

# ---- panels and parts ----

static func panel(c: CanvasItem, area: Rect2, title := "", note := "", accent := LIME, cut := 26.0) -> void:
	slab(c,area,blue("0d2a57f0"),blue("071a3af4"),cut)
	c.draw_rect(Rect2(area.position,Vector2(area.size.x,2)),Color("ffffff30"))
	frame(c,area,Color(LINE,.24),1.4,cut)
	if title != "":
		var y := area.position.y+20
		tick(c,area.position.x+26,y+4,26,accent,7)
		var used := text(c,title.to_upper(),Rect2(area.position.x+50,y,area.size.x-80,34),32,WHITE,true)
		if note != "" and area.size.x-96-used > 70:
			text(c,note,Rect2(area.position.x+70+used,y,area.size.x-96-used,34),24,SOFT,false,RIGHT)

## Filled chip with slanted ends.
static func chip(c: CanvasItem, area: Rect2, value, tone := LIME, ink := NAVY, px := 24, display := false) -> void:
	slab(c,area,tone,null,0,area.size.y*SLANT)
	text(c,value,area.grow_individual(-6,0,-6,0),px,ink,display,CENTRE)

static func meter(c: CanvasItem, area: Rect2, ratio: float, tone := LIME, back := Color("ffffff1c")) -> void:
	var lean := area.size.y*SLANT
	slab(c,area,back,null,0,lean)
	var w := area.size.x*clampf(ratio,0,1)
	if w > lean+1:
		slab(c,Rect2(area.position,Vector2(w,area.size.y)),tone,null,0,lean)

## Colour for a rating or attribute, from weak to outstanding.
static func grade(value: float) -> Color:
	if value >= 84: return HOUSE
	if value >= 76: return Color("7fe06b")
	if value >= 68: return Color("4fc3f7")
	if value >= 60: return Color("ffc857")
	return CORAL

## Match rating colour, on the 1 to 10 scale.
static func score(value: float) -> Color:
	if value >= 8: return HOUSE
	if value >= 7: return Color("7fe06b")
	if value >= 6: return Color("ffc857")
	return CORAL

static func rating(c: CanvasItem, area: Rect2, value, tone := Color.TRANSPARENT, px := 30) -> void:
	var back := grade(float(value)) if tone.a == 0 else tone
	slab(c,area,back.lightened(.10),back.darkened(.10),0,area.size.y*SLANT)
	text(c,value,area,px,NAVY,true,CENTRE)

## W, D or L as a coloured square. Letters keep it readable without colour.
static func outcome(c: CanvasItem, area: Rect2, letter: String) -> void:
	var tone: Color = {"W":Color("49c96d"),"D":Color("7489ab"),"L":Color("e8584f")}.get(letter,Color("ffffff14"))
	rounded(c,area,tone,5)
	if letter in ["W","D","L"]:
		text(c,letter,area,roundi(area.size.y*.72),WHITE,false,CENTRE)

## Tick or cross for a condition.
static func check(c: CanvasItem, at: Vector2, ok: bool, r := 16.0) -> void:
	c.draw_circle(at,r,Color("49c96d") if ok else Color("e8584f"),true,-1,true)
	if ok: c.draw_polyline(PackedVector2Array([at+Vector2(-.46,.05)*r,at+Vector2(-.12,.40)*r,at+Vector2(.48,-.38)*r]),Color.WHITE,r*.24,true)
	else:
		for way in [-1,1]: c.draw_line(at+Vector2(-.36,-.36*way)*r,at+Vector2(.36,.36*way)*r,Color.WHITE,r*.24,true)

## Two-sided comparison bar that grows outwards from the middle.
static func duel(c: CanvasItem, area: Rect2, left: float, right: float, a: Color, b: Color) -> void:
	var half := area.size.x*.5-4
	var top := maxf(left+right,.0001)
	var y := area.position.y
	var h := area.size.y
	var mid := area.position.x+area.size.x*.5
	c.draw_rect(Rect2(mid-4-half,y,half,h),Color("ffffff18"))
	c.draw_rect(Rect2(mid+4,y,half,h),Color("ffffff18"))
	c.draw_rect(Rect2(mid-4-half*left/top,y,half*left/top,h),a)
	c.draw_rect(Rect2(mid+4,y,half*right/top,h),b)

## Readable version of a club colour on the dark interface.
static func vivid(tone: Color) -> Color:
	if tone.get_luminance() > .34:
		return tone
	return Color.from_hsv(tone.h,minf(tone.s,.72),maxf(tone.v,.96)) if tone.s > .12 else Color("d5def0")

# ---- prompts ----

const PAD := {"A":"58b947","B":"e5483c","X":"2f7fe6","Y":"efa92a"}

## Draws one controller button or key and returns its width.
## `plain` draws a letter as a keyboard key even when a pad button shares it.
static func glyph(c: CanvasItem, key: String, at: Vector2, size := 34.0, plain := false) -> float:
	var middle := at+Vector2(size,size)*.5
	if PAD.has(key) and not plain:
		c.draw_circle(middle,size*.5,Color(PAD[key]),true,-1,true)
		c.draw_arc(middle,size*.5-1,PI*1.05,PI*1.95,24,Color("ffffff70"),2,true)
		text(c,key,Rect2(at,Vector2(size,size)),roundi(size*.74),WHITE,false,CENTRE)
		return size
	if key in ["LS","DPAD"]:
		c.draw_circle(middle,size*.5,blue("23406f"),true,-1,true)
		if key == "LS":
			c.draw_circle(middle,size*.30,WHITE,true,-1,true)
		else:
			c.draw_rect(Rect2(middle-Vector2(size*.10,size*.30),Vector2(size*.20,size*.60)),SOFT)
			c.draw_rect(Rect2(middle-Vector2(size*.30,size*.10),Vector2(size*.60,size*.20)),SOFT)
		return size
	if key in ["LB","RB","LT","RT","START","VIEW"]:
		var wide := glyph_width(key,size)
		rounded(c,Rect2(at,Vector2(wide,size)),blue("23406f"),size*.34,Color("8fa9d4"),2)
		text(c,key,Rect2(at,Vector2(wide,size-1)),roundi(size*.60),WHITE,false,CENTRE)
		return wide
	var width := maxf(size,measure(key,roundi(size*.64))+size*.56)
	rounded(c,Rect2(at,Vector2(width,size)),Color("eaf1ff"),size*.20,Color("8fa9d4"),2)
	text(c,key,Rect2(at,Vector2(width,size-1)),roundi(size*.64),NAVY,false,CENTRE)
	return width

static func glyph_width(key: String, size := 34.0) -> float:
	if PAD.has(key) or key in ["LS","DPAD"]:
		return size
	return maxf(size,measure(key,roundi(size*.64))+size*.56)

# ---- icons ----

## The colour of a weather icon on a dark ground.
static func sky_tone(id: String) -> Color:
	return {"sun":GOLD,"moon":Color("c9d6ff"),"rain":Color("7fc4ff"),"storm":Color("7fc4ff"),"snow":Color("dff1ff"),"wind":Color("a9e3d2")}.get(id,Color("c3cede"))

## Line icons on a 48 unit grid, drawn around `at`.
static func icon(c: CanvasItem, id: String, at: Vector2, size := 48.0, tone := WHITE) -> void:
	var k := size/48.0
	var w := maxf(2.0,3.4*k)
	var pt := func(x: float, y: float) -> Vector2: return at+Vector2(x-24,y-24)*k
	var line := func(points: Array) -> void:
		var out := PackedVector2Array()
		for i in range(0,points.size(),2):
			out.append(pt.call(points[i],points[i+1]))
		c.draw_polyline(out,tone,w,true)
		for p in [out[0],out[-1]]:
			c.draw_circle(p,w*.5,tone,true,-1,true)
	var ring := func(x: float, y: float, r: float, from := 0.0, to := TAU) -> void:
		c.draw_arc(pt.call(x,y),r*k,from,to,40,tone,w,true)
	var dot := func(x: float, y: float, r: float) -> void:
		c.draw_circle(pt.call(x,y),r*k,tone,true,-1,true)
	var cloud := func(y: float) -> void:
		ring.call(16,y,8,PI*.5,PI*1.55)
		ring.call(25,y-6,9.5,PI*1.08,PI*1.92)
		ring.call(35,y+.5,7.5,PI*1.5,PI*2.5)
		line.call([16,y+8,35,y+8])
	match id:
		"sun":
			ring.call(24,24,9)
			for n in 8:
				var ray := Vector2.from_angle(n*PI/4)
				line.call([24+ray.x*14,24+ray.y*14,24+ray.x*20,24+ray.y*20])
		"moon":
			ring.call(24,24,16,deg_to_rad(-8),deg_to_rad(278))
			ring.call(33.5,16.5,12.6,deg_to_rad(66),deg_to_rad(206))
		"cloud": cloud.call(26)
		"rain":
			cloud.call(18)
			for x in [15,25,35]: line.call([x,33,x-4,42])
		"storm":
			cloud.call(18)
			line.call([27,29,20,37,27,37,21,45])
			line.call([13,33,10,40])
			line.call([38,33,35,40])
		"snow":
			for n in 3:
				var arm := Vector2.from_angle(PI*.5+n*PI/3)*18
				line.call([24-arm.x,24-arm.y,24+arm.x,24+arm.y])
				for side in [-1,1]:
					var end: Vector2 = Vector2(24,24)+arm*side
					for turn in [-1,1]:
						var twig: Vector2 = (-arm*side).normalized().rotated(turn*.72)*7
						var root: Vector2 = end-arm*side*.28
						line.call([root.x,root.y,root.x-twig.x,root.y-twig.y])
		"fog":
			for row in [[10,38,12],[6,34,21],[14,42,30],[9,36,39]]: line.call([row[0],row[2],row[1],row[2]])
		"wind":
			line.call([6,19,28,19])
			ring.call(28,13.5,5.5,-PI*.9,PI*.5)
			line.call([6,27,36,27])
			ring.call(36,21,6,-PI*.75,PI*.5)
			line.call([10,35,24,35])
			ring.call(24,39.5,4.5,-PI*.5,PI*.8)
		"ball":
			ring.call(24,24,18)
			line.call([24,16,31.5,21.5,28.6,30.4,19.4,30.4,16.5,21.5,24,16])
			for spoke in [[24,16,24,6.5],[31.5,21.5,40,18.5],[28.6,30.4,34,38],[19.4,30.4,14,38],[16.5,21.5,8,18.5]]:
				line.call(spoke)
		"calendar":
			line.call([8,12,40,12,40,41,8,41,8,12])
			line.call([8,21,40,21])
			line.call([16,7,16,14])
			line.call([32,7,32,14])
			for x in [16,24,32]:
				dot.call(x,28,2.2)
			for x in [16,24]:
				dot.call(x,35,2.2)
		"transfer":
			line.call([8,17,38,17])
			line.call([30,9,39,17,30,25])
			line.call([40,32,10,32])
			line.call([18,24,9,32,18,40])
		"tactics":
			line.call([7,8,41,8,41,40,7,40,7,8])
			ring.call(16,30,4.5)
			line.call([29,13,36,20])
			line.call([36,13,29,20])
			line.call([20,26,27,31,34,28])
			line.call([30,33.5,35,28,28.5,25])
		"shirt":
			line.call([17,8,8,13,5,23,12,25,12,41,36,41,36,25,43,23,40,13,31,8])
			ring.call(24,7,7.2,0,PI)
		"globe":
			ring.call(24,24,18)
			line.call([6,24,42,24])
			for side in [-1,1]:
				var arc := []
				for i in 13:
					var t := -PI/2+PI*i/12
					arc.append_array([24+side*8.5*cos(t),24+18*sin(t)])
				line.call(arc)
			line.call([9,15,39,15])
			line.call([9,33,39,33])
		"trophy":
			line.call([14,7,34,7,33,19,30,26,24,30,18,26,15,19,14,7])
			ring.call(12,14,5.6,PI*.45,PI*1.62)
			ring.call(36,14,5.6,-PI*.62,PI*.55)
			line.call([24,30,24,36])
			line.call([15,41,33,41])
			line.call([19,36,29,36])
		"chart":
			line.call([7,7,7,41,41,41])
			line.call([13,32,21,23,28,28,40,13])
			line.call([32,12,40.5,12.5,40.5,21])
		"save":
			line.call([8,8,33,8,40,15,40,40,8,40,8,8])
			line.call([15,8,15,18,30,18,30,8])
			line.call([15,40,15,27,33,27,33,40])
		"gear":
			ring.call(24,24,6.2)
			for i in 8:
				var a := i*PI/4
				line.call([24+13*cos(a),24+13*sin(a),24+19*cos(a),24+19*sin(a)])
			ring.call(24,24,13)
		"pad":
			line.call([14,14,34,14,40,18,44,34,40,39,35,37,30,31,18,31,13,37,8,39,4,34,8,18,14,14])
			line.call([16,18,16,26])
			line.call([12,22,20,22])
			dot.call(33,19,2.3)
			dot.call(29,24,2.3)
		"exit":
			line.call([26,8,9,8,9,40,26,40])
			line.call([20,24,41,24])
			line.call([33,15,42,24,33,33])
		"news":
			line.call([7,10,34,10,34,40,11,40,7,36,7,10])
			line.call([34,18,41,18,41,36,37,40,33,40])
			line.call([13,18,28,18])
			line.call([13,25,28,25])
			line.call([13,32,22,32])
		"bin":
			line.call([11,14,37,14])
			line.call([19,14,20,8,28,8,29,14])
			line.call([14,14,16,40,32,40,34,14])
			line.call([21,21,21,33])
			line.call([27,21,27,33])
		"cross":
			line.call([12,12,36,36])
			line.call([36,12,12,36])
		"target":
			ring.call(24,24,18)
			ring.call(24,24,10)
			dot.call(24,24,3.4)
		"forward":
			line.call([9,12,22,24,9,36])
			line.call([23,12,36,24,23,36])
			line.call([41,12,41,36])
		"person":
			ring.call(24,15,8)
			line.call([8,41,9,34,15,29,33,29,39,34,40,41])
		"people":
			ring.call(18,16,7)
			line.call([5,40,6,33,11,29,25,29,30,33,31,40])
			ring.call(34,17,5.4,-PI*.75,PI*.65)
			line.call([36,29,41,32,43,39])
		"search":
			ring.call(21,21,13)
			line.call([31,31,41,41])
		"star":
			var star := []
			for i in 11:
				var r := 19.0 if i%2==0 else 8.2
				star.append_array([24+r*sin(i*PI/5),25-r*cos(i*PI/5)])
			line.call(star)
		"medal":
			ring.call(24,31,11)
			line.call([17,22,11,6,20,6,24,14,28,6,37,6,31,22])
		"clock":
			ring.call(24,24,18)
			line.call([24,13,24,24,32,29])
		"whistle":
			ring.call(17,29,11)
			line.call([17,18,42,18,42,26,27.5,26])
			line.call([24,8,26,12])
			line.call([33,7,32,12])
			dot.call(17,29,3)
		"cone":
			line.call([20,8,28,8,37,38,11,38,20,8])
			line.call([17,20,31,20])
			line.call([14,29,34,29])
			line.call([6,41,42,41])
		"plus":
			line.call([24,9,24,39])
			line.call([9,24,39,24])
		"file":
			line.call([10,6,30,6,38,14,38,42,10,42,10,6])
			line.call([29,6,29,15,38,15])
			line.call([16,24,32,24])
			line.call([16,32,28,32])
		"heart":
			line.call([5,25,14,25,19,14,27,36,32,25,43,25])
		"love","loved":
			var heart := PackedVector2Array()
			for i in 41:
				var t := TAU*i/40.0
				heart.append(pt.call(24+1.12*16*pow(sin(t),3),22-1.12*(13*cos(t)-5*cos(2*t)-2*cos(3*t)-cos(4*t))))
			if id == "loved": c.draw_colored_polygon(heart.slice(0,40),tone)
			else: c.draw_polyline(heart,tone,w,true)
		"share":
			line.call([10,24,10,40,38,40,38,24])
			line.call([24,30,24,8])
			line.call([15,16,24,7,33,16])
		"speed":
			line.call([5,16,17,16])
			line.call([3,25,14,25])
			line.call([7,34,18,34])
			line.call([24,9,40,24,24,39])
		"shield":
			line.call([24,6,40,11,39,27,24,42,9,27,8,11,24,6])
		"stadium":
			line.call([5,18,24,10,43,18,43,34,24,41,5,34,5,18])
			line.call([12,22,24,17,36,22,36,30,24,34,12,30,12,22])
		"mail":
			line.call([6,11,42,11,42,38,6,38,6,11])
			line.call([7,13,24,27,41,13])
		"talk":
			line.call([7,9,41,9,41,33,24,33,15,41,15,33,7,33,7,9])
			line.call([15,18,33,18])
			line.call([15,25,27,25])
		"cup":
			line.call([12,10,36,10,33,30,30,33,18,33,15,30,12,10])
			ring.call(37,19,6,-PI*.55,PI*.5)
			line.call([13,41,35,41])
		"bag":
			line.call([7,17,41,17,41,39,7,39,7,17])
			line.call([17,17,17,10,31,10,31,17])
			line.call([7,26,41,26])
		"bed":
			line.call([6,12,6,39])
			line.call([6,33,42,33,42,39])
			line.call([42,33,42,25,20,25,20,33])
			dot.call(13,25,3.6)
		"book":
			line.call([24,13,18,9,6,9,6,37,18,37,24,41,30,37,42,37,42,9,30,9,24,13])
			line.call([24,13,24,41])
		"building":
			line.call([10,41,10,8,30,8,30,41])
			line.call([30,20,39,20,39,41])
			line.call([6,41,42,41])
			for x in [16,24]: for y in [16,24,32]: dot.call(x,y,1.9)
		"flag":
			line.call([11,42,11,7])
			line.call([11,9,22,6,30,12,40,9,40,26,30,29,22,23,11,26])
		"flower":
			dot.call(24,17,3.4)
			for i in 6: ring.call(24+8.4*cos(i*TAU/6),17+8.4*sin(i*TAU/6),4.6)
			line.call([24,30,24,43])
			line.call([24,39,32,33])
		"house":
			line.call([5,24,24,7,43,24])
			line.call([11,20,11,41,37,41,37,20])
			line.call([20,41,20,29,28,29,28,41])
		"lock":
			line.call([10,21,38,21,38,41,10,41,10,21])
			ring.call(24,17,9,PI,TAU)
			line.call([15,17,15,21])
			line.call([33,17,33,21])
			dot.call(24,31,3)
		"mic":
			line.call([18,12,18,22])
			line.call([30,12,30,22])
			ring.call(24,12,6,PI,TAU)
			ring.call(24,22,6,0,PI)
			ring.call(24,22,13,0,PI)
			line.call([24,35,24,42])
			line.call([16,42,32,42])
		"pen":
			line.call([8,40,11,30,33,8,40,15,18,37,8,40])
			line.call([28,13,35,20])
		"seed":
			line.call([24,42,24,20])
			line.call([24,26,12,24,8,12,20,14,24,26])
			line.call([24,20,30,9,41,7,38,18,24,22])
		"warning":
			line.call([24,7,43,40,5,40,24,7])
			line.call([24,19,24,28])
			dot.call(24,34,2.4)
		"cap":
			line.call([4,19,24,10,44,19,24,28,4,19])
			line.call([13,24,13,34,24,39,35,34,35,24])
			line.call([42,20,42,32])
		"camera":
			line.call([6,14,30,14,30,35,6,35,6,14])
			line.call([30,22,42,15,42,34,30,27])
		"swap":
			line.call([15,40,15,9])
			line.call([7,17,15,8,23,17])
			line.call([33,8,33,39])
			line.call([25,31,33,40,41,31])

static func chevron(c: CanvasItem, at: Vector2, size := 9.0, tone := WHITE, width := 3.4) -> void:
	c.draw_polyline(PackedVector2Array([at+Vector2(-size*.5,-size),at+Vector2(size*.5,0),at+Vector2(-size*.5,size)]),tone,width,true)
