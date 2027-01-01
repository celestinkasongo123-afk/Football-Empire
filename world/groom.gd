extends RefCounted
## Hair made of strands. tools/athlete/groom.py stores each hairstyle as a small picture
## of points. The strips themselves are built by the graphics card (groom.gdshader), so
## a style costs nothing to load: only a sheet of empty strips is made here, once for
## each size, and shared by everybody.

const PATH := "res://art/athlete/groom.bin"
const JOINT := Vector3(0,1.664853,-0.049658)	# skull joint in the meshes of the head
const SHARE := [.40,.66,.85]	# of the strips in a match, by the quality of the graphics
static var quality := 1
static var parts := {}	# style -> [{count, steps, kind, points}]
static var sheets := {}

static func _load() -> void:
	if not parts.is_empty(): return
	var file := FileAccess.open(PATH,FileAccess.READ)
	var size := file.get_32()
	var data := file.get_buffer(file.get_length()-4).decompress(size,FileAccess.COMPRESSION_DEFLATE)
	var at := 2
	for n in data.decode_u16(0):
		var letters := data[at]
		var name := data.slice(at+1,at+1+letters).get_string_from_ascii()
		at += letters+5
		var list := []
		var many := data[at]
		at += 1
		for k in many:
			var count := data.decode_u16(at)
			var steps := data[at+2]
			var tall := 2*steps+(8 if data[at+3] == 4 else 1)
			var bytes := count*tall*4
			var part := {"count":count,"steps":steps,"kind":data[at+3],"points":ImageTexture.create_from_image(Image.create_from_data(count,tall,false,Image.FORMAT_RGBA8,data.slice(at+4,at+4+bytes)))}
			at += 4+bytes
			if part.kind == 4:
				# Three corners and two weights for each strip, on the close and on the light head.
				part.seats = []
				for mesh in 2:
					part.seats.append(data.slice(at,at+count*10))
					at += count*10
			list.append(part)
		parts[name] = list

static func has(style: String) -> bool:
	_load()
	return parts.has(style)

## Empty strips: x is the number of the strip, y the way from root to tip, z the side.
const FIBRES := 5
const SPIRAL := ["curls","ringlets","wavy","flowing"]

static func sheet(count: int,rows: int,sides: int,fringe := false) -> ArrayMesh:
	var key := Vector3i(count,rows,-sides if fringe else sides)
	if sheets.has(key): return sheets[key]
	var verts := PackedVector3Array()
	var index := PackedInt32Array()
	var extras := count*FIBRES if fringe else 0
	var quads := sides if sides > 2 else 1
	verts.resize(rows*(count*(sides+int(fringe))+extras*2))
	index.resize((rows-1)*(count*quads+extras)*6)
	var v := 0
	var i := 0
	for strip in count+extras:
		var first := v
		var width := sides+int(fringe) if strip < count else 2
		var spans := quads if strip < count else 1
		for r in rows:
			for s in width:
				verts[v] = Vector3(strip,r/float(rows-1),s/float(spans))
				v += 1
		for r in rows-1:
			for s in spans:
				var a := first+r*width+s
				var b := first+r*width+(s+1)%width
				index[i] = a
				index[i+1] = b
				index[i+2] = a+width
				index[i+3] = b
				index[i+4] = b+width
				index[i+5] = a+width
				i += 6
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.custom_aabb = AABB(Vector3(-.20,-.24,-.20),Vector3(.40,.52,.44))
	sheets[key] = mesh
	return mesh

## Where a face carries the first `count` whiskers, kept with the face.
static func _seats(face: Mesh, part: Dictionary, light: bool, count: int) -> ImageTexture:
	var key := "whiskers%d"%count
	if face.has_meta(key): return face.get_meta(key)
	var verts: PackedVector3Array = face.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var seats: PackedByteArray = part.seats[1 if light else 0]
	var corner := seats.slice(0,part.count*6)
	var share := seats.slice(part.count*6)
	var out := PackedFloat32Array()
	out.resize(count*3)
	for i in count:
		var a := verts[corner.decode_u16(i*6)]
		var b := verts[corner.decode_u16(i*6+2)]
		var c := verts[corner.decode_u16(i*6+4)]
		var p := a+(b-a)*(share.decode_u16(i*4)/65535.0)+(c-a)*(share.decode_u16(i*4+2)/65535.0)-JOINT
		out[i*3] = p.x
		out[i*3+1] = p.y
		out[i*3+2] = p.z
	var texture := ImageTexture.create_from_image(Image.create_from_data(count,1,false,Image.FORMAT_RGBF,out.to_byte_array()))
	face.set_meta(key,texture)
	return texture

## A beard for this face. Which whiskers grow is decided by the material, see
## athlete_look.gd. `longest` is the length of its longest whiskers in metres.
static func beard(face: Mesh, close: bool, longest: float, prepare: Callable) -> MeshInstance3D:
	_load()
	var part: Dictionary = parts.beard[0]
	var count: int = part.count if close else ceili(part.count*[.24,.38,.55][quality])
	var node := MeshInstance3D.new()
	node.name = "Beard"
	node.mesh = sheet(_round(count),(7 if longest > .012 else 5) if close else (4 if longest > .012 else 3),2)
	var look := ShaderMaterial.new()
	look.shader = preload("res://world/shaders/beard_close.gdshader") if close else preload("res://world/shaders/beard.gdshader")
	look.set_shader_parameter("points",part.points)
	look.set_shader_parameter("count",count)
	look.set_shader_parameter("steps",part.steps)
	look.set_shader_parameter("roots",_seats(face,part,not close,count))
	look.set_shader_parameter("widen",1.0 if close else [2.0,1.65,1.40][quality])
	prepare.call(look)
	node.material_override = look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

## Counts come in steps, so that many styles share a sheet.
static func _round(n: int) -> int: return ceili(n/250.0)*250

## Hangs the strips of a style under `host`. `close` is for portraits.
static func dress(host: Node3D, style: String, close: bool, prepare: Callable) -> Array:
	_load()
	var made := []
	for part: Dictionary in parts.get(style,[]):
		var rope: bool = part.kind == 3
		var share: float = 1.0 if close or rope else SHARE[quality]
		var count := ceili(part.count*share)
		# Spirals need a row for every point, or they turn into zigzag.
		var rows: int = maxi(4,part.steps/2) if rope else clampi(ceili(part.steps*(.72 if style in SPIRAL else .55)),3,8 if style in SPIRAL else 5)

		var total := count
		if close:
			rows = 2*part.steps-1
			if not rope: total += count/2
		var node := MeshInstance3D.new()
		node.name = "Strands"
		node.mesh = sheet(total if rope else _round(total),rows,(8 if close else 6) if rope else 2,close and rope)
		var look := ShaderMaterial.new()
		look.shader = preload("res://world/shaders/groom_close.gdshader") if close and not rope else preload("res://world/shaders/groom.gdshader")
		look.set_shader_parameter("points",part.points)
		look.set_shader_parameter("count",count)
		look.set_shader_parameter("steps",part.steps)
		look.set_shader_parameter("kind",part.kind)
		look.set_shader_parameter("widen",1.0 if close or rope else [1.55,1.22,1.12][quality])
		if not close and not rope:
			look.set_shader_parameter("thin_out",Vector2(.42,1.55))
			look.set_shader_parameter("bare",.013)
			look.set_shader_parameter("sink",.0032)
		prepare.call(look,part.kind)
		node.material_override = look
		if not close: node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		host.add_child(node)
		made.append(node)
	return made
