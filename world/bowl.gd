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

func plan(venue: int, home: Color, away: Color) -> void:
	design = DESIGNS[venue]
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
	var people := {"at":PackedVector3Array(),"away":PackedByteArray(),"shade":PackedFloat32Array(),"capacity":0}
	var concrete := Color("4a525f")
	var dark := Color("161d2b")
	covered = design.roof != "none"
	var tiers: Array = design.tiers
	var d := 0.
	var y := 1.15
	var total := 0
	for tier in tiers: total += tier[0]
	var row_index := 0
	for level in tiers.size():
		var rows: int = tiers[level][0]
		var rise: float = tiers[level][1]
		var start := 0.
		for block in blocks:
			var tunnel := _is_tunnel(block)
			var colour := rival if block.side==1 else team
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
				var tone := colour.lerp(Color("2a3140"),.38).darkened(.42 if (r+level)%7 else .22).darkened(1-shade)
				_strip(block,near+.50,step+.06,near+.63,step+.47,tone,SEATS)
				_seat(people,block,near+.42,step,shade,rng,fill)
			if tunnel and level==0:
				_strip(block,d+5*ROW,0,d+5*ROW,y+5*rise,dark,PLAIN)
		row_index += rows
		d += rows*ROW
		y += (rows-1)*rise
		if level<tiers.size()-1:
			for block in blocks:
				_strip(block,d,y,d+1.2,y,concrete.darkened(.5),PLAIN)
				_strip(block,d+1.2,y,d+1.2,y+1.9,dark,PLAIN)
			d -= 1.9
			y += 5.7
	depth = d
	top = y
	_walls()
	match str(design.roof):
		"ring": _ring_roof()
		"shed": _shed([0,1,2,3])
		"main": _shed([0])
		_: _rim()
	return people

func _seat(people: Dictionary, block: Block, d: float, y: float, shade: float, rng: RandomNumberGenerator, fill: float) -> void:
	var run := block.marks(d)
	var length := run[-1]
	var count := int((length-1.5)/SEAT)
	var segment := 0
	for k in count:
		var x := .75+(k+.5)*(length-1.5)/count
		while segment<run.size()-2 and x>run[segment+1]:
			segment += 1
		people.capacity += 1
		if rng.randf()>fill: continue
		var t := (x-run[segment])/maxf(.001,run[segment+1]-run[segment])
		var point := block.at(segment,d).lerp(block.at(segment+1,d),t)
		point.y = y
		people.at.append(point)
		people.away.append(int(block.side==1))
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
		_strip(block,back+.6,eave+.4,lip-.2,roof_height+1.7,Color("aebccd"),PLAIN)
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
