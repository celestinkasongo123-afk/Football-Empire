extends RefCounted
## Emblems of leagues and tournaments. Every one is a drawing of this game, made of a frame and
## a sign for the country or the prize. None copies the logo of a real competition.

const Style = preload("res://ui/style.gd")
const FACE := preload("res://art/Interface.ttf")

## Frame and sign. A third word is printed below, for youth tournaments and the like.
const MARKS := {
	"en.1":["disc","crown"],"en.2":["shield","rose"],"en.4":["hex","oak"],"de.1":["square","wing"],
	"es.1":["none","bull"],"fr.1":["hex","rooster"],"it.1":["shield","laurel"],"nl.1":["diamond","tulip"],
	"pt.1":["disc","caravel"],"br.1":["diamond","southern"],"be.1":["shield","flame"],"sco.1":["none","thistle"],
	"at.1":["disc","peaks"],"at.2":["hex","peaks"],"gr.1":["square","column"],"tr.1":["disc","crescent"],
	"ar.1":["none","sun"],"jp.1":["none","rising"],"co.1":["shield","waves"],"cn.1":["disc","knot"],
	"mx.1":["square","pyramid"],"ma.1":["shield","star5"],"dz.1":["diamond","palm"],"eg.1":["hex","pyramid"],
	"Champions League":["none","starcup"],"Europa League":["none","comet"],"Copa Libertadores":["shield","torch"],
	"CAF Champions League":["hex","lion"],"AFC Champions League":["disc","lotus"],"World Cup":["none","globe"],
	"European Championship":["none","petals"],"Copa América":["disc","southern"],"Africa Cup of Nations":["none","lion"],
	"Asian Cup":["none","lotus"],"Gold Cup":["none","cup"],"Olympic Football Tournament":["none","torch"],
	"UEFA Youth League":["hex","starcup"],"U20 Copa Libertadores":["hex","torch","U20"],
	"CAF Youth Champions League":["disc","lion","U19"],"AFC Youth Champions League":["hex","lotus","U19"],
	"Youth Intercontinental Cup":["disc","globe","U20"],"Youth Cup":["shield","seed"],"Riviera Youth Cup":["disc","waves"],
	"Under-21 League":["square","seed","U21"],"Toulon Tournament":["disc","caravel","U21"],"U21 Finalissima":["disc","cup","U21"],
	"UEFA Nations League":["square","banners"],"African Nations League":["disc","banners"],"AFC Nations League":["hex","banners"],
	"CONCACAF Nations League":["shield","banners"],"International friendlies":["disc","hands"],"U18 friendly":["disc","hands","U18"]
}
## What stands for an event whose name only begins or ends like another.
const KIN := {"World Cup":"globe","European Championship":"petals","Copa América":"southern","Africa Cup of Nations":"lion","Asian Cup":"lotus","Gold Cup":"cup"}

static func of(key: String) -> Array:
	if MARKS.has(key): return MARKS[key]
	var tag := key.left(3) if key.begins_with("U18") or key.begins_with("U21") else "ROAD" if "qualifying" in key else ""
	for name in KIN: if name in key: return ["disc" if tag == "ROAD" else "shield",KIN[name],tag]
	return ["shield","cup"] if key != "" else ["disc","ball"]

static func ink(on: Color) -> Color: return Color("08122a") if on.srgb_to_linear().get_luminance() > .30 else Color("f7fbff")

## Draws it into a square of `size` around `at`. `look` is a palette of league_style.gd.
static func paint(c: CanvasItem, look: Dictionary, at: Vector2, size: float, flat := Color.TRANSPARENT) -> void:
	var mark: Array = look.get("mark",of(str(look.get("key",""))))
	var accent: Color = look.get("accent",Style.LIME)
	var stripe: Color = look.get("stripe",Color("2a63ff"))
	var base: Color = look.get("panel",Color("0c2650"))
	var framed: bool = mark[0] != "none"
	var tone := accent
	if flat.a > 0: tone = flat
	elif framed:
		_frame(c,mark[0],at,size*.5,accent)
		_frame(c,mark[0],at,size*.445,base.darkened(.25))
		tone = Color("f7fbff") if accent.get_luminance() > .86 else accent
	var tag: String = mark[2] if mark.size() > 2 else ""
	var lift := size*.07 if tag != "" else 0.0
	_sign(c,mark[1],at-Vector2(0,lift),size*(.60 if framed else .98)*(.86 if tag != "" else 1.0),tone,flat if flat.a > 0 else stripe if framed or mark[1] in ["sun","rising","comet","petals","lotus","starcup","globe","thistle","bull","lion","torch"] else accent)
	if tag != "":
		var high := size*.24
		var strip := Rect2(at.x-size*.33,at.y+size*.24,size*.66,high)
		Style.rounded(c,strip,flat if flat.a > 0 else accent,high*.3)
		Style.text(c,tag,strip,maxi(7,int(high*.86)),ink(accent) if flat.a <= 0 else base,true,Style.CENTRE)

static func ngon(n: int, at: Vector2, r: float, turn := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n: out.append(at+Vector2(sin(turn+TAU*i/n),-cos(turn+TAU*i/n))*r)
	return out

static func star(at: Vector2, r: float, points := 5, inner := .44, turn := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in points*2: out.append(at+Vector2(sin(turn+PI*i/points),-cos(turn+PI*i/points))*(r if i%2 == 0 else r*inner))
	return out

static func _fill(c: CanvasItem, points: PackedVector2Array, tone: Color) -> void:
	c.draw_colored_polygon(points,tone)
	var edge := points.duplicate()
	edge.append(points[0])
	c.draw_polyline(edge,Color(tone,tone.a*.6),1.0,true)

static func _frame(c: CanvasItem, kind: String, at: Vector2, r: float, tone: Color) -> void:
	match kind:
		"disc": c.draw_circle(at,r,tone,true,-1,true)
		"hex": _fill(c,ngon(6,at,r*1.06),tone)
		"diamond": _fill(c,ngon(4,at,r*1.12),tone)
		"square": Style.rounded(c,Rect2(at-Vector2.ONE*r*.92,Vector2.ONE*r*1.84),tone,r*.36)
		"shield":
			var out := PackedVector2Array([at+Vector2(-.82,-.92)*r,at+Vector2(.82,-.92)*r])
			for i in 9:
				var t := i/8.0
				out.append(at+Vector2(lerpf(.82,0,t*t),lerpf(.05,1.02,sin(t*PI*.5)))*r)
			for i in range(7,-1,-1):
				var t := i/8.0
				out.append(at+Vector2(-lerpf(.82,0,t*t),lerpf(.05,1.02,sin(t*PI*.5)))*r)
			_fill(c,out,tone)

## The signs live on a square from -1 to 1.
static func _sign(c: CanvasItem, id: String, at: Vector2, size: float, a: Color, b: Color) -> void:
	var k := size*.5
	var pt := func(x: float, y: float) -> Vector2: return at+Vector2(x,y)*k
	var poly := func(points: Array, tone: Color) -> void:
		var out := PackedVector2Array()
		for i in range(0,points.size(),2): out.append(pt.call(points[i],points[i+1]))
		_fill(c,out,tone)
	var dot := func(x: float, y: float, r: float, tone: Color) -> void: c.draw_circle(pt.call(x,y),r*k,tone,true,-1,true)
	var arc := func(x: float, y: float, r: float, from: float, to: float, w: float, tone: Color) -> void: c.draw_arc(pt.call(x,y),r*k,from,to,36,tone,maxf(1.2,w*k),true)
	var bar := func(x: float, y: float, u: float, v: float, w: float, tone: Color) -> void: c.draw_line(pt.call(x,y),pt.call(u,v),tone,maxf(1.2,w*k),true)
	var leaf := func(x: float, y: float, turn: float, far: float, wide: float, tone: Color) -> void:
		var out := PackedVector2Array()
		var dir := Vector2.from_angle(turn)
		var side := dir.orthogonal()
		for i in 9: out.append(at+(Vector2(x,y)+dir*far*i/8.0+side*wide*sin(PI*i/8.0))*k)
		for i in range(7,0,-1): out.append(at+(Vector2(x,y)+dir*far*i/8.0-side*wide*sin(PI*i/8.0))*k)
		_fill(c,out,tone)
	match id:
		"ball":
			c.draw_circle(at,k*.9,a,true,-1,true)
			_fill(c,ngon(5,at,k*.38),b)
			for i in 5: c.draw_line(at+Vector2(sin(TAU*i/5),-cos(TAU*i/5))*k*.38,at+Vector2(sin(TAU*i/5),-cos(TAU*i/5))*k*.88,b,maxf(1.2,k*.09),true)
		"crown":
			poly.call([-.88,-.42,-.44,.10,0,-.80,.44,.10,.88,-.42,.70,.50,-.70,.50],a)
			poly.call([-.70,.62,.70,.62,.66,.84,-.66,.84],b)
			for x in [-.88,0.0,.88]: dot.call(x,-.52 if x != 0 else -.86,.13,b)
		"rose":
			for i in 5: dot.call(sin(TAU*i/5)*.52,-cos(TAU*i/5)*.52,.38,a)
			for i in 5: dot.call(sin(TAU*(i+.5)/5)*.30,-cos(TAU*(i+.5)/5)*.30,.24,b)
			dot.call(0,0,.18,a)
		"oak":
			bar.call(0,.98,0,.2,.16,b)
			for row in [[0,-.55,.40],[-.42,-.20,.36],[.42,-.20,.36],[-.30,.24,.34],[.30,.24,.34],[0,.0,.42]]: dot.call(row[0],row[1],row[2],a)
		"wing":
			for i in 4:
				var y := -.78+i*.40
				poly.call([-.92+i*.16,y,.92-i*.10,y-.02+i*.04,.60-i*.12,y+.27,-.62+i*.16,y+.27],a if i%2 == 0 else b)
		"bull":
			dot.call(0,.02,.40,a)
			poly.call([-.30,.10,.30,.10,.17,.92,-.17,.92],a)
			arc.call(-.52,-.40,.46,.30,PI*1.05,.20,b)
			arc.call(.52,-.40,.46,-.05*PI,PI-.30,.20,b)
		"rooster":
			for i in 4: arc.call(-.62+i*.10,.10,.34+i*.16,PI*1.02,PI*1.62,.13,b if i%2 else a)
			poly.call([-.30,.62,-.10,.02,.34,-.34,.62,.10,.42,.62,.10,.80],a)
			dot.call(.50,-.40,.25,a)
			for i in 3: dot.call(.34+i*.16,-.70+absf(i-1)*.05,.11,b)
			poly.call([.72,-.46,.98,-.34,.72,-.26],b)
		"laurel":
			for side: float in [-1.0,1.0]:
				arc.call(0,0,.74,PI*.5 if side < 0 else -PI*.30,PI*1.30 if side < 0 else PI*.5,.07,a)
				for i in 5:
					var t := PI*(.60+i*.17)
					var x: float = side*absf(cos(t))*.74 if t < PI*1.5 else side*absf(cos(t))*.74
					leaf.call(x,sin(t)*.74,atan2(-1.0,side*.55*(1.0-i*.18)),.42,.12,a)
			_fill(c,star(pt.call(0,.04),k*.44),b)
		"tulip":
			bar.call(0,.96,0,.1,.12,b)
			leaf.call(0,.86,-PI*.80,.86,.16,b)
			leaf.call(0,.86,-PI*.20,.86,.16,b)
			poly.call([-.52,-.80,-.22,-.42,0,-.92,.22,-.42,.52,-.80,.50,-.10,.26,.26,-.26,.26,-.50,-.10],a)
		"caravel":
			poly.call([-.86,.36,.86,.36,.56,.76,-.56,.76],b)
			bar.call(0,.36,0,-.92,.09,a)
			poly.call([.08,-.84,.72,.18,.08,.22],a)
			poly.call([-.08,-.62,-.62,.18,-.08,.22],a)
			for i in 3: arc.call(-.5+i*.5,.80,.22,.15,PI-.15,.07,a)
		"southern":
			for row in [[0,-.72,.27],[.60,-.10,.23],[-.52,.04,.23],[0,.72,.30],[.22,.22,.15]]: _fill(c,star(pt.call(row[0],row[1]),k*row[2]),a if row[2] > .2 else b)
		"flame":
			poly.call([0,-.96,.42,-.34,.62,.22,.46,.72,0,.94,-.46,.72,-.62,.22,-.30,-.10,-.20,-.50],a)
			poly.call([.04,-.18,.30,.26,.22,.64,0,.78,-.24,.62,-.28,.28],b)
		"thistle":
			for i in 7: bar.call(0,-.02,sin((i-3)*.30)*.78,-cos((i-3)*.30)*.88,.13,a if i%2 == 0 else a.lightened(.35))
			dot.call(0,.10,.36,b)
			bar.call(0,.40,0,.98,.12,b)
			leaf.call(0,.78,-PI*.86,.66,.13,b)
			leaf.call(0,.78,-PI*.14,.66,.13,b)
		"peaks":
			poly.call([-.96,.66,-.30,-.42,.10,.24,.42,-.14,.96,.66],a)
			poly.call([-.30,-.42,-.06,-.02,-.24,.10,-.36,-.04,-.52,-.06],b)
			dot.call(.50,-.56,.18,b)
		"column":
			poly.call([-.84,-.84,.84,-.84,.66,-.58,-.66,-.58],a)
			for x in [-.44,0.0,.44]: poly.call([x-.14,-.48,x+.14,-.48,x+.14,.52,x-.14,.52],a)
			poly.call([-.72,.60,.72,.60,.88,.86,-.88,.86],b)
		"crescent":
			var moon := PackedVector2Array()
			for i in 25: moon.append(pt.call(-.10+cos(PI*(.27+i*1.46/24))*.82,sin(PI*(.27+i*1.46/24))*.82))
			for i in 25: moon.append(pt.call(.14+cos(PI*(1.60-i*1.20/24))*.64,sin(PI*(1.60-i*1.20/24))*.64))
			_fill(c,moon,a)
			_fill(c,star(pt.call(.46,0),k*.34,5,.44,PI*.5),b)
		"sun":
			for i in 16:
				var t := TAU*i/16
				poly.call([cos(t-.13)*.5,sin(t-.13)*.5,cos(t)*(1.0 if i%2 == 0 else .80),sin(t)*(1.0 if i%2 == 0 else .80),cos(t+.13)*.5,sin(t+.13)*.5],a if i%2 == 0 else b)
			dot.call(0,0,.44,a)
		"rising":
			for i in 9:
				var t := PI+PI*(i+.5)/9
				poly.call([cos(t-.10)*.46,.34+sin(t-.10)*.46,cos(t-.09)*1.0,.34+sin(t-.09)*1.0,cos(t+.09)*1.0,.34+sin(t+.09)*1.0,cos(t+.10)*.46,.34+sin(t+.10)*.46],a)
			var half := PackedVector2Array()
			for i in 17: half.append(pt.call(cos(PI+PI*i/16)*.38,.34+sin(PI+PI*i/16)*.38))
			_fill(c,half,b)
			for i in 3: bar.call(-.86+i*.16,.46+i*.18,.86-i*.16,.46+i*.18,.08,a)
		"waves":
			dot.call(0,-.56,.28,b)
			for i in 3:
				var line := PackedVector2Array()
				for n in 21: line.append(pt.call(-.86+n*.086,-.02+i*.34+sin(n*.62)*.12))
				c.draw_polyline(line,a,maxf(1.4,k*.15),true)
		"knot":
			for turn in [0.0,PI*.5]: for side: float in [-1.0,1.0]:
				var way := Vector2.from_angle(turn+PI*.25)
				var off: Vector2 = way.orthogonal()*side*.24
				bar.call(off.x-way.x*.74,off.y-way.y*.74,off.x+way.x*.74,off.y+way.y*.74,.13,a)
			for i in 4: arc.call(cos(PI*.25+i*PI*.5)*.74,sin(PI*.25+i*PI*.5)*.74,.24,PI*.25+i*PI*.5-PI*.5,PI*.25+i*PI*.5+PI*.5,.13,b)
		"pyramid":
			dot.call(.40,-.50,.30,b)
			for i in 4: poly.call([-.90+i*.20,.78-i*.36,.90-i*.20,.78-i*.36,.76-i*.20,.50-i*.36,-.76+i*.20,.50-i*.36],a)
		"star5":
			var tips := ngon(5,at,k*.92)
			for i in 5: c.draw_line(tips[i],tips[(i+2)%5],a if i%2 == 0 else b,maxf(1.4,k*.14),true)
		"palm":
			bar.call(-.06,.92,.06,-.10,.15,b)
			for i in 6: leaf.call(.06,-.14,-PI*(.02+i*.192)+(.35 if i == 0 else -.35 if i == 5 else 0.0),.86,.13,a)
		"starcup":
			poly.call([-.46,-.50,.46,-.50,.34,.18,.12,.42,-.12,.42,-.34,.18],a)
			arc.call(-.46,-.20,.26,PI*.5,PI*1.5,.10,a)
			arc.call(.46,-.20,.26,-PI*.5,PI*.5,.10,a)
			poly.call([-.09,.40,.09,.40,.30,.80,-.30,.80],a)
			_fill(c,star(pt.call(0,-.12),k*.26),b)
			for i in 5: _fill(c,star(pt.call(sin((i-2)*.42)*.92,.02-cos((i-2)*.42)*.92),k*.13),a)
		"comet":
			for i in 4: bar.call(-.90+i*.10,.62-i*.36,.20+i*.02,.02-i*.13,.14-i*.02,b if i%2 else a)
			dot.call(.40,-.30,.46,a)
			_fill(c,star(pt.call(.40,-.30),k*.30),b)
		"torch":
			poly.call([-.13,.16,.13,.16,.07,.98,-.07,.98],a)
			poly.call([-.42,-.02,.42,-.02,.22,.20,-.22,.20],a)
			poly.call([.10,-1.0,.16,-.70,.42,-.46,.40,-.16,.24,-.06,-.24,-.06,-.42,-.22,-.34,-.50,-.20,-.38,-.10,-.70],b)
			poly.call([.02,-.52,.20,-.30,.14,-.08,-.14,-.08,-.16,-.26],a)
		"lion":
			_fill(c,star(at,k*.98,12,.74),b)
			dot.call(0,.02,.56,a)
			for x in [-.22,.22]: dot.call(x,-.12,.08,b)
			poly.call([-.15,.12,.15,.12,0,.30],b)
			arc.call(-.13,.32,.13,0,PI,.06,b)
			arc.call(.13,.32,.13,0,PI,.06,b)
		"lotus":
			for turn in [-1.12,1.12]: leaf.call(0,.52,-PI*.5+turn,.96,.20,b)
			for turn in [-.58,.58]: leaf.call(0,.56,-PI*.5+turn,1.10,.24,a)
			leaf.call(0,.60,-PI*.5,1.40,.27,a.lightened(.30))
			bar.call(-.60,.80,.60,.80,.10,a)
		"globe":
			c.draw_circle(at,k*.80,b,true,-1,true)
			arc.call(0,0,.80,0,TAU,.09,a)
			for w in [.32,.80]:
				var line := PackedVector2Array()
				for n in 21: line.append(pt.call(cos(TAU*n/40-PI*.5)*w*.86,sin(TAU*n/40-PI*.5)*.80))
				if w < .5:
					c.draw_polyline(line,a,maxf(1.2,k*.07),true)
					for n in 21: line[n] = pt.call(-cos(TAU*n/40-PI*.5)*w*.86,sin(TAU*n/40-PI*.5)*.80)
					c.draw_polyline(line,a,maxf(1.2,k*.07),true)
			bar.call(-.78,0,.78,0,.07,a)
			for y in [-.40,.40]: bar.call(-.68,y,.68,y,.06,a)
			for side: float in [-1.0,1.0]: arc.call(0,0,.96,PI*.5-side*PI*.02 if side < 0 else PI*.10,PI*.90 if side < 0 else PI*.48,.08,a)
		"petals":
			for i in 8: leaf.call(cos(TAU*i/8)*.24,sin(TAU*i/8)*.24,TAU*i/8,.72,.20,a if i%2 == 0 else b)
			dot.call(0,0,.17,a)
		"cup":
			poly.call([-.54,-.80,.54,-.80,.42,.02,.12,.28,-.12,.28,-.42,.02],a)
			arc.call(-.54,-.44,.28,PI*.5,PI*1.5,.11,a)
			arc.call(.54,-.44,.28,-PI*.5,PI*.5,.11,a)
			poly.call([-.10,.26,.10,.26,.16,.60,-.16,.60],a)
			poly.call([-.46,.62,.46,.62,.52,.90,-.52,.90],b)
		"seed":
			bar.call(0,.92,0,-.10,.13,b)
			leaf.call(0,.10,-PI*.82,.96,.25,a)
			leaf.call(0,-.06,-PI*.20,.96,.25,a)
		"banners":
			for i in 3:
				var x := -.62+i*.62
				bar.call(x-.20,-.86,x-.20,.90,.09,a)
				poly.call([x-.18,-.82+i*.10,x+.34,-.66+i*.10,x-.18,-.18+i*.10],b if i == 1 else a)
		"hands":
			arc.call(0,0,.70,-PI*.40,PI*.42,.19,a)
			arc.call(0,0,.70,PI*.60,PI*1.42,.19,b)
			poly.call([.02,-.94,.02,-.42,-.38,-.72],a)
			poly.call([-.02,.94,-.02,.42,.38,.72],b)
