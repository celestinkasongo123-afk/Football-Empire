extends RefCounted
## Builds seating, roofs and LED ribbons around the pitch from one path.
##
## The path is a rounded rectangle. Every row is that path pushed outwards, so
## corners stay continuous and one mesh holds the full stand. Blocks separate
## aisles and let traditional grounds leave their corners open.
const SIDE := Vector2(61,41)
const ROW := .84
const SEAT := .6
const TUNNEL := 2.9
# Vertex alpha selects the surface in stand.gdshader.
const PLAIN := 1.0
const TREAD := .8
const SEATS := .6
const SOFFIT := .4
const LAMPS := .2
const SUITES := .06

# rows and rise per tier. radius rounds the inside corner of the front row.
const DESIGNS := {
	1:{"tiers":[[15,.46],[13,.62]],"radius":13.,"roof":"ring"},
	2:{"tiers":[[17,.47]],"radius":4.,"roof":"shed","open":true},
	3:{"tiers":[[9,.45]],"radius":4.,"roof":"main","open":true},
	4:{"tiers":[[16,.45],[19,.63]],"radius":19.,"roof":"ring"},
	5:{"tiers":[[27,.5]],"radius":24.,"roof":"none"},
	7:{"tiers":[[5,.45]],"radius":4.,"roof":"main","open":true}
}

# Club grounds. `kop` names an end that runs as one steep bank up to the roof,
# with its supporters holding cards that spell `word`.
const GROUNDS := {
	"Wall":{"tiers":[[17,.48],[16,.62]],"radius":5.,"roof":"ring","kop":1,"word":"BVB","sign":"SÜDTRIBÜNE"},
	"Kop":{"tiers":[[15,.47],[14,.60]],"radius":4.,"roof":"ring","kop":1,"word":"LFC","sign":"THE KOP"},
	"Gallery":{"tiers":[[13,.46],[12,.58],[14,.66]],"radius":14.,"roof":"ring","roof_tone":"e4e9f1","led":2},
	"Halo":{"tiers":[[15,.42],[14,.50]],"radius":24.,"roof":"ring","roof_tone":"eef2f6","seats":["274a9a","3f97ad","cfa74b"]},
	"Towers":{"tiers":[[13,.46],[12,.60],[11,.68]],"radius":7.,"roof":"ring","roof_tone":"7d8794"},
	"Grand":{"tiers":[[13,.45],[10,.56],[10,.64]],"radius":17.,"roof":"ring","roof_tone":"d9e1ea"},
	"Pavilion":{"tiers":[[11,.46],[10,.60]],"radius":8.,"roof":"ring"},
	"Compact":{"tiers":[[16,.49]],"radius":6.,"roof":"ring"},
	"Terrace":{"tiers":[[15,.47]],"radius":4.,"roof":"shed","open":true},
	"Local":{"tiers":[[8,.45]],"radius":4.,"roof":"main","open":true}
}
const NAMED := {"Signal Iduna Park":"Wall","Anfield":"Kop","Santiago Bernabéu":"Gallery","San Siro":"Towers",
	"Lotto Park":"Pavilion","Maracanã":"Halo","Mineirão":"Halo","Estádio Olímpico":"Halo","Stadio Olimpico":"Halo"}
# Five by seven letters for the card displays, one bit per block of seats.
const GLYPHS := {"B":[30,17,17,30,17,17,30],"V":[17,17,17,17,17,10,4],"L":[16,16,16,16,16,16,31],
	"F":[31,16,16,30,16,16,16],"C":[15,16,16,16,16,16,15]}

## Layout for a club ground from its directory entry in world/grounds.gd.
static func ground(profile: Dictionary) -> Dictionary:
	var key: String = NAMED.get(profile.name,"")
	if key == "":
		key = ["Compact","Compact","Pavilion","Local","Grand","Halo"][profile.style]
		if profile.style == 1 and profile.roof == 2: key = "Terrace"
	var out: Dictionary = GROUNDS[key].duplicate(true)
	out.name = key
	# Neighbouring grounds of the same type still differ in height and seat bands.
	out.tiers[-1][0] += profile.rows
	out.stripe = profile.stripe
	return out

class Block:
	var base := PackedVector2Array()
	var out := PackedVector2Array()
	var side := 0
	var corner := false
	func at(i: int, d: float) -> Vector3:
		return Vector3(base[i].x+out[i].x*d,0,base[i].y+out[i].y*d)
	func marks(d: float) -> PackedFloat32Array:
		var run := PackedFloat32Array([0.])
		for i in range(1,base.size()):
			run.append(run[i-1]+at(i-1,d).distance_to(at(i,d)))
		return run

var design: Dictionary
var blocks: Array[Block] = []
var team: Color
var rival: Color
var stand := SurfaceTool.new()
var ribbon := SurfaceTool.new()
var top := 0.0
var depth := 0.0
var roof_height := 0.0
var lip := 0.0
var lamps: Array[Vector3] = []
var covered := false

## Where the home end holds up cards: position, and whether it is in a letter.
var cards := []

func plan(layout: Dictionary, home: Color, away: Color) -> void:
	design = layout
	team = home
	rival = away
	var r: float = design.radius
	var flat := SIDE-Vector2.ONE*r
	# Far side, east end, near side, west end, walked in one direction.
	_run(Vector2(-flat.x,-SIDE.y),Vector2(flat.x,-SIDE.y),0)
	_turn(Vector2(flat.x,-flat.y),r,-PI/2)
	_run(Vector2(SIDE.x,-flat.y),Vector2(SIDE.x,flat.y),1)
	_turn(flat,r,0)
	_run(Vector2(flat.x,SIDE.y),Vector2(-flat.x,SIDE.y),2)
	_turn(Vector2(-flat.x,flat.y),r,PI/2)
	_run(Vector2(-SIDE.x,flat.y),Vector2(-SIDE.x,-flat.y),3)
	_turn(-flat,r,PI)

func _run(a: Vector2, b: Vector2, side: int) -> void:
	var length := a.distance_to(b)
	var cuts := []
	var count := maxi(1,roundi(length/11.5))
	for i in count+1:
		cuts.append(length*i/count)
	if side == 0:
		# Keep the players' tunnel clear of seats and steps.
		cuts = cuts.filter(func(v): return absf(v-length*.5)>TUNNEL+2.)
		cuts.append_array([length*.5-TUNNEL,length*.5+TUNNEL])
		cuts.sort()
	var along := (b-a)/length
	var out := Vector2(along.y,-along.x)
	for i in cuts.size()-1:
		var block := Block.new()
		block.side = side
		block.base = PackedVector2Array([a+along*cuts[i],a+along*cuts[i+1]])
		block.out = PackedVector2Array([out,out])
		blocks.append(block)

func _turn(centre: Vector2, r: float, start: float) -> void:
	if design.get("open",false):
		return
	for half in 2:
		var block := Block.new()
		block.corner = true
		block.side = [1,2,3,0][roundi((start+PI/2)/(PI/2))] if half else [0,1,2,3][roundi((start+PI/2)/(PI/2))]
		for i in 6:
			var angle := start+PI/4*(half+i/5.)
			var out := Vector2(cos(angle),sin(angle))
			block.base.append(centre+out*r)
			block.out.append(out)
		blocks.append(block)

func _is_kop(block: Block) -> bool:
	return block.side==int(design.get("kop",-1)) and not block.corner

func _is_tunnel(block: Block) -> bool:
	return block.side==0 and not block.corner and absf(block.base[0].x+block.base[1].x)<.1

func _quad(points: Array, colour: Color, kind: float, uv: Array, extra := Vector2.ZERO, normal := Vector3.ZERO) -> void:
	# Points run a, b, c, d around the face.
	if normal == Vector3.ZERO:
		normal = (points[2]-points[0]).cross(points[1]-points[0]).normalized()
	stand.set_normal(normal)
	stand.set_color(Color(colour,kind))
	stand.set_uv2(extra)
	for i in [0,1,2,0,2,3]:
		stand.set_uv(uv[i])
		stand.add_vertex(points[i])

func _strip(block: Block, d0: float, y0: float, d1: float, y1: float, colour: Color, kind: float, end_colour := Color.TRANSPARENT) -> void:
	# A band following the block, from (d0, y0) to (d1, y1) in profile.
	var a := block.marks(d0)
	var b := block.marks(d1)
	for i in block.base.size()-1:
		var p := [block.at(i,d0)+Vector3.UP*y0,block.at(i,d1)+Vector3.UP*y1,
			block.at(i+1,d1)+Vector3.UP*y1,block.at(i+1,d0)+Vector3.UP*y0]
		var uv := [Vector2(a[i],0),Vector2(b[i],1),Vector2(b[i+1],1),Vector2(a[i+1],0)]
		var normal: Vector3 = (p[2]-p[0]).cross(p[1]-p[0]).normalized()
		if end_colour.a == 0:
			_quad(p,colour,kind,uv,Vector2(lerpf(a[-1],b[-1],.5),0),normal)
			continue
		stand.set_normal(normal)
		stand.set_uv2(Vector2(a[-1],0))
		for n in [0,1,2,0,2,3]:
			stand.set_color(Color(end_colour if n in [1,2] else colour,kind))
			stand.set_uv(uv[n])
			stand.add_vertex(p[n])

func _led(block: Block, d: float, y: float, height: float, start: float, row: float, scale := 1.0) -> float:
	var run := block.marks(d)
	for i in block.base.size()-1:
		var a := block.at(i,d)+Vector3.UP*y
		var b := block.at(i+1,d)+Vector3.UP*y
		var up := Vector3.UP*height
		ribbon.set_normal(Vector3(-block.out[i].x,0,-block.out[i].y))
		ribbon.set_color(Color(row/8.,scale,0))
		var x0 := start+run[i]
		var x1 := start+run[i+1]
		for item in [[a,x0,1],[a+up,x0,0],[b+up,x1,0],[a,x0,1],[b+up,x1,0],[b,x1,1]]:
			# Keep lettering readable for a viewer standing on the pitch.
			ribbon.set_uv(Vector2(item[1],item[2]))
			ribbon.add_vertex(item[0])
	return start+run[-1]

## Returns the seated positions as dictionaries of parallel arrays.
func build(rng: RandomNumberGenerator, fill: float) -> Dictionary:
	stand.begin(Mesh.PRIMITIVE_TRIANGLES)
	ribbon.begin(Mesh.PRIMITIVE_TRIANGLES)
	var people := {"at":PackedVector3Array(),"away":PackedByteArray(),"shade":PackedFloat32Array(),"kop":PackedByteArray(),"capacity":0}
	var concrete := Color("4a525f")
	var dark := Color("161d2b")
	covered = design.roof != "none"
	var tiers: Array = design.tiers
	# A single bank has to meet the roof where the stacked tiers do.
	var bank := [0,0.]
	if design.has("kop"):
		var span := 0.
		var climb := 0.
		for tier in tiers:
			span += tier[0]*ROW
			climb += (tier[0]-1)*tier[1]
		span -= 1.9*(tiers.size()-1)
		climb += 5.7*(tiers.size()-1)
		bank[0] = int(span/ROW)
		bank[1] = climb/(bank[0]-1)
	var bands: Array = design.get("seats",[])
	var stripe: int = design.get("stripe",0)
	var d := 0.
	var y := 1.15
	var total := 0
	for tier in tiers: total += tier[0]
	var row_index := 0
	for level in tiers.size():
		var start := 0.
		for block in blocks:
			var rows: int = tiers[level][0]
			var rise: float = tiers[level][1]
			var kop := _is_kop(block)
			if kop:
				if level: continue
				rows = bank[0]
				rise = bank[1]
			var tunnel := _is_tunnel(block)
			# Visitors sit behind the far goal, opposite the home end.
			var colour := rival if block.side==(3 if design.has("kop") else 1) else team
			if not (tunnel and level==0):
				_strip(block,d,y-rise-1.4 if level else 0.,d,y,dark,PLAIN)
				_strip(block,d-.02,y,d-.02,y+.52,colour.darkened(.25),PLAIN)
				_strip(block,d-.06,y+.52,d+.04,y+.58,Color("c8d2de"),PLAIN)
			if level:
				# Hospitality glazing under the ribbon of the upper deck.
				_strip(block,d+.15,y-4.6,d+.15,y-1.5,Color("ffcf8a"),SUITES)
				start = _led(block,d-.1,y-1.45,1.05,start,6 if design.tiers.size()>1 else 0,.8)
			for r in rows:
				if tunnel and level==0 and r<5: continue
				var shade := 1.-.42*float(row_index+r)/total if covered else 1.-.12*r/rows
				var step := y+r*rise
				var near := d+r*ROW
				_strip(block,near,step-rise if r else step,near,step,concrete.darkened(1-shade*.72),TREAD)
				_strip(block,near,step,near+ROW,step,concrete.darkened(1-shade),TREAD)
				var paint := colour if bands.is_empty() else Color(bands[(row_index+r)*bands.size()/total])
				var tone := paint.lerp(Color("2a3140"),.38).darkened(.42 if (r+level+stripe)%7 else .22).darkened(1-shade)
				_strip(block,near+.50,step+.06,near+.63,step+.47,tone,SEATS)
				_seat(people,block,near+.42,step,shade,rng,.995 if kop else fill,bank[0]-1-r if kop else -1)
			if tunnel and level==0:
				_strip(block,d+5*ROW,0,d+5*ROW,y+5*rise,dark,PLAIN)
		row_index += tiers[level][0]
		d += tiers[level][0]*ROW
		y += (tiers[level][0]-1)*tiers[level][1]
		if level<tiers.size()-1:
			for block in blocks:
				if _is_kop(block): continue
				_strip(block,d,y,d+1.2,y,concrete.darkened(.5),PLAIN)
				_strip(block,d+1.2,y,d+1.2,y+1.9,dark,PLAIN)
			d -= 1.9
			y += 5.7
	depth = d
	top = y
	if design.has("kop"): _flanks(bank)
	_walls()
	match str(design.roof):
		"ring": _ring_roof()
		"shed": _shed([0,1,2,3])
		"main": _shed([0])
		_: _rim()
	return people

# Close the gaps where the single bank meets the stacked tiers beside it.
func _flanks(bank: Array) -> void:
	for i in blocks.size():
		for end in 2:
			var beside := blocks[posmod(i+(1 if end else -1),blocks.size())]
			if _is_kop(blocks[i]) == _is_kop(beside): continue
			var block := blocks[i]
			var n := block.base.size()-1 if end else 0
			var steps := []
			if _is_kop(block):
				for r: int in bank[0]: steps.append([r*ROW,1.15+r*bank[1]])
			else:
				var d := 0.
				var y := 1.15
				for tier in design.tiers:
					for r: int in tier[0]: steps.append([d+r*ROW,y+r*tier[1]])
					d += tier[0]*ROW-1.9
					y += (tier[0]-1)*tier[1]+5.7
			for step in steps:
				var up: Vector3 = Vector3.UP*(float(step[1])+.55)
				var a := block.at(n,step[0])
				var b := block.at(n,step[0]+ROW)
				_quad([a,a+up,b+up,b],Color("1b2536"),PLAIN,[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO])
				_quad([b,b+up,a+up,a],Color("1b2536"),PLAIN,[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO])

# Whether a seat on the single bank belongs to a letter of the display.
func _lettered(z: float, row: int) -> bool:
	var word: String = design.get("word","")
	if word == "" or row < 3: return false
	var line := (row-3)/3
	var column := floori((z+30.6)/3.6)
	if line > 6 or column < 0 or column > 16 or column%6 == 5: return false
	return bool(GLYPHS[word[column/6]][line] & (16 >> (column%6)))

func _seat(people: Dictionary, block: Block, d: float, y: float, shade: float, rng: RandomNumberGenerator, fill: float, bank_row := -1) -> void:
	var run := block.marks(d)
	var length := run[-1]
	# Aisles stay clear, except on a standing end.
	var margin := .75 if bank_row<0 else .1
	var count := int((length-margin*2)/SEAT)
	var segment := 0
	for k in count:
		var x := margin+(k+.5)*(length-margin*2)/count
		while segment<run.size()-2 and x>run[segment+1]:
			segment += 1
		people.capacity += 1
		if rng.randf()>fill: continue
		var t := (x-run[segment])/maxf(.001,run[segment+1]-run[segment])
		var point := block.at(segment,d).lerp(block.at(segment+1,d),t)
		point.y = y
		people.at.append(point)
		people.away.append(int(block.side==(3 if design.has("kop") else 1)))
		people.kop.append(int(bank_row>=0))
		if bank_row>=0: cards.append([point,_lettered(point.z,bank_row)])
		people.shade.append(shade)

func _walls() -> void:
	# Outer shell, then the exposed ends of separate stands.
	var shell := Color("1b2536")
	var crown := top+(4.6 if covered else 1.3)
	for block in blocks:
		_strip(block,depth,top,depth+2.4,top,Color("39424f"),PLAIN)
		if block.side!=0 and str(design.roof)=="main":
			_strip(block,depth+2.4,0,depth+2.4,top+1.2,shell,PLAIN)
			continue
		_strip(block,depth+2.4,0,depth+2.4,crown,shell,PLAIN)
		if covered:
			_strip(block,depth+2.3,top+.9,depth+2.3,top+2.5,Color("ffdca0"),SUITES)
	if not design.get("open",false): return
	for i in blocks.size():
		var block := blocks[i]
		for end in 2:
			var neighbour := blocks[posmod(i+(1 if end else -1),blocks.size())]
			if neighbour.side==block.side: continue
			var n := block.base.size()-1 if end else 0
			var level: Array = design.tiers[0]
			for r: int in level[0]:
				var h: float = 1.15+r*level[1]+.55
				var a := block.at(n,r*ROW)
				var b := block.at(n,(r+1)*ROW)
				_quad([a,a+Vector3.UP*h,b+Vector3.UP*h,b],shell,PLAIN,[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO])

func _ring_roof() -> void:
	var back := depth+2.4
	var reach := depth*.64
	lip = back-reach
	var eave := top+4.6
	roof_height = eave+3.4
	var start := 0.
	for block in blocks:
		# Soffit panels are lit from the walkway behind the last row.
		_strip(block,lip,roof_height,back,eave,team.lerp(Color("1a2233"),.5),SOFFIT,team.lerp(Color("dfe8f5"),.12))
		_strip(block,back+.6,eave+.4,lip-.2,roof_height+1.7,Color(design.get("roof_tone","aebccd")),PLAIN)
		_strip(block,lip,roof_height-.95,lip,roof_height,Color.WHITE,LAMPS)
		_strip(block,lip+.25,roof_height-.95,lip,roof_height-.95,Color("d8e4f2"),PLAIN)
		start = _led(block,lip-.05,roof_height,.8,start,8,1.0)
		var run := block.marks(lip)
		for n in maxi(1,roundi(run[-1]/6.)):
			var x := (n+.5)*run[-1]/maxi(1,roundi(run[-1]/6.))
			var i := 0
			while i<run.size()-2 and x>run[i+1]: i += 1
			lamps.append(block.at(i,lip-.1).lerp(block.at(i+1,lip-.1),(x-run[i])/(run[i+1]-run[i]))+Vector3.UP*(roof_height-.5))

func _shed(sides: Array) -> void:
	var back := depth+2.4
	lip = maxf(1.5,back-depth*.86)
	var eave := top+4.4
	roof_height = eave+.7
	for block in blocks:
		if block.side not in sides: continue
		_strip(block,lip,roof_height,back,eave,Color("26303f"),SOFFIT,team.darkened(.3))
		_strip(block,back+.5,eave+.3,lip-.2,roof_height+.6,Color("8d9bad"),PLAIN)
		_strip(block,lip,roof_height-.45,lip,roof_height,Color.WHITE,LAMPS)
		_strip(block,lip-.1,roof_height,lip-.1,roof_height+1.15,team,PLAIN)
		lamps.append(block.at(0,lip-.1).lerp(block.at(1,lip-.1),.5)+Vector3.UP*(roof_height-.3))

func _rim() -> void:
	roof_height = top+1.3
	lip = depth
	for block in blocks:
		_strip(block,depth+2.35,top+.95,depth+2.35,top+1.75,team,PLAIN)

## What keeps the sun off the pitch: rows, back walls and roofs in a few hundred triangles.
## `tall` lowers it, for a sun so low that everything would lie in the shade.
func shade(tall := 1.0) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var roof := str(design.roof)
	for block in blocks:
		var roofed: bool = roof == "ring" or roof == "shed" or roof == "main" and block.side == 0
		var rows := [[0.0,1.15],[depth,top],[depth+2.4,0.0]]
		var sheets := [rows]
		if roofed: sheets.append([[lip-.2,roof_height*tall],[depth+2.4,(roof_height-1.0)*tall],[depth+2.4,0.0]])
		for sheet in sheets: for n in sheet.size()-1: for i in block.base.size()-1:
			var a := block.at(i,sheet[n][0])+Vector3.UP*minf(sheet[n][1],roof_height*tall)
			var b := block.at(i+1,sheet[n][0])+Vector3.UP*minf(sheet[n][1],roof_height*tall)
			var c := block.at(i+1,sheet[n+1][0])+Vector3.UP*minf(sheet[n+1][1],roof_height*tall)
			var d := block.at(i,sheet[n+1][0])+Vector3.UP*minf(sheet[n+1][1],roof_height*tall)
			# Both sides. The one that faces away from the light would not count alone.
			for p in [a,b,c,a,c,d,c,b,a,d,c,a]: tool.add_vertex(p)
	return tool.commit()

## Pitch-side LED boards, stopping either side of the technical area.
func boards(start_x: float) -> void:
	var x := 0.
	for spec in [[Vector2(-55,-37.4),Vector2(-start_x,-37.4)],[Vector2(start_x,-37.4),Vector2(55,-37.4)],
			[Vector2(57.4,-35),Vector2(57.4,35)],[Vector2(55,37.4),Vector2(-55,37.4)],[Vector2(-57.4,35),Vector2(-57.4,-35)]]:
		var block := Block.new()
		var along: Vector2 = (spec[1]-spec[0]).normalized()
		var out := Vector2(along.y,-along.x)
		block.base = PackedVector2Array(spec)
		block.out = PackedVector2Array([out,out])
		x = _led(block,0,.06,.94,x,0)
		var a := block.at(0,.16)
		var b := block.at(1,.16)
		var up := Vector3.UP*1.02
		_quad([b,b+up,a+up,a],Color("0b0f18"),PLAIN,[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO])
		_quad([block.at(0,-.02)+up,block.at(0,.16)+up,block.at(1,.16)+up,block.at(1,-.02)+up],Color("0b0f18"),PLAIN,[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO])
	# Index last. Vertices added to an indexed tool would be skipped.
	stand.index()
	ribbon.index()
