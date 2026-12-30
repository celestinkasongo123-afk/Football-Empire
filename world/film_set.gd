extends Node3D
## A furnished place for scenes, made by tools/sets. Geometry and marks come from
## art/sets/NAME.bin, the light that was baked for it from art/sets/NAME.webp.

const ART := "res://art/sets/"
static var shader := preload("res://world/shaders/film_set.gdshader")
static var tiles := {}
static var kept := {}	# the last few sets, ready to be put up again

var marks := {}		# name to [x, y, z, yaw, height of the seat or -1]
var sheets := {}	# name to picture
var lamps := []
var materials: Array[ShaderMaterial] = []
var size := AABB()
var name_ := ""

## Places outside: a panorama, the light of its sky and sun, marks and a few things to stand around.
## sun: pitch and yaw in degrees, power, colour. fill: the light from the side of the camera.
# People who were not planned when a room was furnished.
const MORE := {"kitroom":{"c":[-.95,0,.85,-.85,-1]},"classroom":{"x":[-.70,0,-1.95,2.85,-1]},"office":{"c":[1.55,0,.35,.75,-1]},"kitchen":{"x":[1.55,0,-.75,2.19,-1]}}
const AWAY := 1.5	# the actors stand this far from where the picture was taken
const OUTDOORS := {
	"pitch":{"sun":[-62,40,.62,"f2f5ff"],"fill":.30,"sky":"c2ccd8","ambient":.62,"marks":{"you":[0,0,-1.6,3.5],"a":[1.05,0,-1.75,2.5],"b":[-1.2,0,-2.0,3.9],"c":[2.4,0,-3.0,2.6],"d":[-2.6,0,-3.2,3.8],"e":[.4,0,-4.2,3.1],"x":[3.4,0,-1.2,1.9],"up.you":[0,0,-1.5,-1.0],"up.a":[1.1,0,-2.0,2.1]},"things":[["dirty_football",[.55,0,-1.1],.4],["painted_wooden_bench",[-3.1,0,-1.9],2.2]]},
	"arena":{"sun":[-38,165,.95,"fff4e2"],"fill":.42,"sky":"b9cbe6","ambient":.60,"marks":{"you":[0,0,-1.8,3.3],"a":[1.1,0,-1.7,2.6],"b":[-1.3,0,-2.2,3.8],"c":[2.6,0,-3.4,2.7],"d":[-2.6,0,-3.4,3.7],"e":[.6,0,-4.6,3.2],"up.you":[0,0,-1.6,-1.0],"up.a":[1.1,0,-2.1,2.1]},"things":[["dirty_football",[-.6,0,-1.2],.4]]},
	"street":{"flat":6.5,"sun":[-58,-35,.70,"ffc27a"],"fill":.26,"sky":"8a6a44","ambient":.50,"night":true,"marks":{"you":[0,0,-1.6,3.4],"a":[1.05,0,-1.7,2.5],"b":[-1.25,0,-2.0,3.9],"c":[2.3,0,-2.8,2.6],"d":[-2.5,0,-2.9,3.8],"e":[.4,0,-3.9,3.1],"up.you":[0,0,-1.5,-1.0],"up.a":[1.1,0,-2.0,2.1]},"things":[["street_lamp_01",[-3.4,0,-3.2],.4],["covered_car",[5.4,0,-4.6],1.2]]},
	"square":{"flat":13.0,"sun":[-52,30,.72,"ffd08a"],"fill":.30,"sky":"8a6a3a","ambient":.50,"night":true,"crowd":[-9,-13,18,7],"marks":{"you":[0,0,-1.8,3.3],"a":[1.1,0,-1.9,2.7],"b":[-1.2,0,-2.0,3.7],"up.you":[0,0,-1.6,-1.0],"up.a":[1.1,0,-2.1,2.1]},"things":[["street_lamp_01",[3.6,0,-3.6],.4]]},
	"roof":{"flat":6.0,"sun":[-14,160,.62,"ffb48a"],"fill":.34,"sky":"8f93b8","ambient":.58,"marks":{"you":[0,0,-1.5,3.4],"a":[1.05,0,-1.6,2.5],"b":[-1.2,0,-1.9,3.9],"up.you":[0,0,-1.5,-1.0],"up.a":[1.1,0,-2.0,2.1]},"things":[["outdoor_table_chair_set_01",[-2.6,0,-2.3],.5],["plastic_crate_01",[2.4,0,-2.6],.7]]},
	"quay":{"flat":7.0,"sun":[-9,150,.85,"ffb070"],"fill":.36,"sky":"b79ab0","ambient":.60,"marks":{"you":[-.25,0,-1.75,3.14,.44],"a":[.35,0,-1.75,3.14,.44],"b":[1.5,0,-2.2,2.4],"up.you":[0,0,-1.5,-1.0],"up.a":[1.1,0,-2.0,2.1]},"things":[["painted_wooden_bench",[.05,0,-1.95],0.0]]},
	"beach":{"sun":[-30,170,.80,"ffeed2"],"fill":.44,"sky":"b8c2cc","ambient":.66,"marks":{"you":[0,0,-1.7,3.4],"a":[1.15,0,-1.8,2.5],"b":[-1.3,0,-2.2,3.9],"c":[2.4,0,-3.2,2.6],"up.you":[0,0,-1.5,-1.0],"up.a":[1.1,0,-2.0,2.1]},"things":[["dirty_football",[.6,0,-1.2],.4]]},
	"coast":{"sun":[-8,152,1.0,"ffc890"],"fill":.34,"sky":"a8bcd8","ambient":.55,"turn":.02,"marks":{"you":[0,0,-1.6,3.4],"a":[1.1,0,-1.7,2.5],"b":[-1.25,0,-2.0,3.9],"up.you":[0,0,-1.5,-1.0],"up.a":[1.1,0,-2.0,2.1]},"things":[]},
	"plaza":{"flat":9.0,"sun":[-55,35,.70,"f4f7ff"],"fill":.34,"sky":"bcc8d6","ambient":.62,"marks":{"you":[0,0,-1.7,3.4],"a":[1.05,0,-1.8,2.5],"b":[-1.25,0,-2.1,3.9],"c":[2.4,0,-3.2,2.6],"up.you":[0,0,-1.5,-1.0],"up.a":[1.1,0,-2.0,2.1]},"things":[["CoffeeCart_01",[-3.2,0,-3.0],.8]]},
	"garden":{"flat":9.0,"sun":[-52,-30,1.05,"fff2d6"],"fill":.36,"sky":"b8d0ec","ambient":.58,"marks":{"you":[-.55,0,-1.15,3.14],"a":[.9,0,-1.3,2.6],"b":[-1.7,0,-1.7,3.7],"c":[2.1,0,-2.4,2.6],"up.you":[0,0,-1.0,-1.0],"up.a":[1.1,0,-1.5,2.1]},"things":[["wooden_picnic_table",[.4,0,-3.4],.4],["dirty_football",[1.7,0,-.8],0]]},
	"carpark":{"flat":10.0,"sun":[-36,-40,.60,"ffd2a0"],"fill":.30,"sky":"8a6f90","ambient":.55,"night":true,"marks":{"you":[0,0,-1.6,3.4],"a":[1.05,0,-1.7,2.5],"b":[-1.25,0,-2.0,3.9],"up.you":[0,0,-1.5,-1.0],"up.a":[1.1,0,-2.0,2.1]},"things":[["covered_car",[-3.4,0,-3.6],.35],["covered_car",[4.2,0,-4.4],-.3]]},
	"night":{"sun":[-48,30,.62,"b8a0ff"],"fill":.36,"sky":"6a5a90","ambient":.55,"night":true,"marks":{"you":[0,0,-1.5,3.4],"a":[1.05,0,-1.6,2.5],"b":[-1.2,0,-1.9,3.9],"up.you":[0,0,-1.5,-1.0],"up.a":[1.1,0,-2.0,2.1]},"things":[]}}

static func exists(place: String) -> bool: return OUTDOORS.has(place) or ResourceLoader.exists(ART+place+".webp")

static func panorama(place: String) -> Texture2D: return load(ART+"far_"+place+".webp")

func _outdoors(place: String) -> void:
	var plan: Dictionary = OUTDOORS[place]
	set_meta("open",true)
	marks = plan.marks.duplicate(true)
	for key in marks:
		if marks[key].size() == 4: marks[key].append(-1)
		marks[key][2] -= AWAY
	# The ground is flat as far as the first walls, then the picture rises like a bowl.
	var flat: float = plan.get("flat",12.0)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := [[.0,.0],[flat*.3,.0],[flat*.65,.0],[flat,.0],[flat*1.22,flat*.10],[flat*1.5,flat*.42],[flat*1.8,flat*1.1],[flat*1.9,flat*2.0],[flat*1.5,flat*3.0],[0.0,flat*3.8]]
	for r in rings.size()-1:
		for k in 48:
			var a := TAU*k/48.0
			var b := TAU*(k+1)/48.0
			var p := func(row: Array, w: float) -> Vector3: return Vector3(cos(w)*row[0],row[1],sin(w)*row[0])
			for v in [p.call(rings[r],a),p.call(rings[r],b),p.call(rings[r+1],b),p.call(rings[r],a),p.call(rings[r+1],b),p.call(rings[r+1],a)]: tool.add_vertex(v)
	var bowl := MeshInstance3D.new()
	bowl.mesh = tool.commit()
	bowl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = preload("res://world/shaders/far.gdshader")
	m.set_shader_parameter("far",panorama(place))
	m.set_shader_parameter("turn",plan.get("turn",0.0))
	m.set_shader_parameter("shade",.42 if absf(plan.sun[0]) > 20 else .30)
	bowl.material_override = m
	materials.append(m)
	bowl.set_meta("sky",true)
	add_child(bowl)
	bowl.layers = 1 << 16	# only the sun throws shadows on it
	for side in 2:
		var lamp := DirectionalLight3D.new()
		lamp.rotation_degrees = Vector3(plan.sun[0],plan.sun[1],0) if side == 0 else Vector3(-24,-28 if plan.sun[1] > 0 else 28,0)
		lamp.light_energy = plan.sun[2]*1.35 if side == 0 else plan.fill*1.7
		lamp.light_color = Color(plan.sun[3]) if side == 0 else Color(plan.sky).lerp(Color.WHITE,.45)
		lamp.shadow_enabled = side == 0
		lamp.shadow_opacity = .62
		lamp.shadow_blur = 2.2
		lamp.directional_shadow_max_distance = 16.0
		if side == 1: lamp.light_cull_mask = 0xFFFFF & ~(1 << 16)
		add_child(lamp)
		lamps.append(lamp)
	for row in plan.things:
		var thing := loose(row[0])
		thing.position = Vector3(row[1][0],row[1][1],row[1][2]-AWAY)
		thing.rotation.y = row[2]
		add_child(thing)
	size = AABB(Vector3(-12,0,-12),Vector3(24,9,24))

## One piece of furniture on its own.
static func loose(name: String) -> MeshInstance3D:
	if not kept.has("loose"): kept["loose"] = _read("loose")
	var node := MeshInstance3D.new()
	for group in kept["loose"].groups: if group.name == name: node.mesh = group.mesh
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("tile",_tile("props"))
	m.set_shader_parameter("baked",0.0)
	node.material_override = m
	return node

## place: which set. one and two: colours of the club.
func build(place: String, one: Color, two: Color) -> void:
	name_ = place
	if OUTDOORS.has(place):
		_outdoors(place)
		return
	if not kept.has(place):
		if kept.size() > 4: for key in kept.keys(): if key != "loose":
			kept.erase(key)
			break
		kept[place] = _read(place)
	var plan: Dictionary = kept[place]
	marks = plan.head.marks.merged(MORE.get(place,{}))
	for group in plan.groups:
		var node := MeshInstance3D.new()
		node.mesh = group.mesh
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := ShaderMaterial.new()
		m.shader = shader
		m.set_shader_parameter("tile",_tile(group.tile))
		m.set_shader_parameter("light",load(ART+place+".webp"))
		m.set_shader_parameter("one",one)
		m.set_shader_parameter("two",two)
		node.material_override = m
		materials.append(m)
		add_child(node)
		size = node.get_aabb() if size.size == Vector3.ZERO else size.merge(node.get_aabb())
	for name in plan.head.sheets:
		var row: Dictionary = plan.head.sheets[name]
		var quad := QuadMesh.new()
		quad.size = Vector2(row.size[0],row.size[1])
		var sheet := MeshInstance3D.new()
		sheet.mesh = quad
		sheet.position = Vector3(row.at[0],row.at[1],row.at[2])
		sheet.rotation = Vector3(row.pitch,row.yaw,0)
		sheet.visible = false
		add_child(sheet)
		sheets[name] = sheet
	for row in plan.head.lights:
		var lamp: Light3D = SpotLight3D.new() if row.kind == "spot" else OmniLight3D.new()
		lamp.position = Vector3(row.at[0],row.at[1],row.at[2])
		lamp.light_energy = row.power
		lamp.light_color = Color(row.tint)
		if row.kind == "spot":
			lamp.spot_range = row.reach
			lamp.spot_angle = row.angle
			lamp.spot_attenuation = .7
			lamp.shadow_enabled = row.shadow
			lamp.shadow_blur = 1.6
			lamp.shadow_opacity = .8
			lamp.look_at_from_position(lamp.position,Vector3(row.aim[0],row.aim[1],row.aim[2]))
		else:
			lamp.omni_range = row.reach
			lamp.omni_attenuation = .8
		add_child(lamp)
		lamps.append(lamp)

## Hangs a picture into the set: a screen, a view from a window, a poster.
func show_sheet(name: String, image: Texture2D, bright := 1.0, clear := false) -> void:
	if not sheets.has(name): return
	var m := StandardMaterial3D.new()
	m.albedo_texture = image
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(bright,bright,bright)
	if clear: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sheets[name].material_override = m
	sheets[name].visible = true

## A piece of a panorama behind a window. turn and high: where it begins, both as shares of the picture.
func show_view(name: String, place_: String, turn := .5, high := .42, bright := 1.0, wide := 1.0) -> void:
	if not sheets.has(name): return
	show_sheet(name,panorama(place_),bright)
	var m: StandardMaterial3D = sheets[name].material_override
	var box: Vector2 = (sheets[name].mesh as QuadMesh).size
	var share := Vector2(clampf(box.x*.038,.06,.42)*wide,0)
	share.y = share.x*box.y/box.x*(3072.0/890.0)
	m.uv1_scale = Vector3(share.x,share.y,1)
	m.uv1_offset = Vector3(turn-share.x*.5,clampf(high-share.y*.5,0,maxf(0,1-share.y)),0)
	m.texture_repeat = true

## All lamps of the set together, 1 is as it was built.
func dim(share: float, tint := Color.WHITE) -> void:
	for m in materials:
		m.set_shader_parameter("power",share)
		m.set_shader_parameter("mood",tint)

static func _tile(name: String) -> Texture2D:
	if not tiles.has(name):
		if name == "plain":
			var white := Image.create(4,4,false,Image.FORMAT_RGB8)
			white.fill(Color.WHITE)
			tiles[name] = ImageTexture.create_from_image(white)
		else: tiles[name] = load(ART+("props" if name == "props" else "tile_"+name)+".webp")
	return tiles[name]

static func _read(place: String) -> Dictionary:
	var file := FileAccess.get_file_as_bytes(ART+place+".bin")
	var raw := file.slice(4).decompress(file.decode_u32(0),FileAccess.COMPRESSION_ZSTD)
	var at := raw.decode_u32(0)+4
	var head: Dictionary = JSON.parse_string(raw.slice(4,at).get_string_from_utf8())
	var groups := []
	# See tools/sets/pack.py for how the numbers are written.
	var step: float = head.reach/32767.0*head.fine.p
	var soft: float = head.fine.n/127.0
	var light: float = head.fine.l/65535.0
	for row in head.groups:
		var many: int = row.verts
		var points := PackedVector3Array()
		var normals := PackedVector3Array()
		var uv := PackedVector2Array()
		var uv2 := PackedVector2Array()
		var tints := PackedColorArray()
		for list in [points,normals,uv,uv2,tints]: list.resize(many)
		var span: float = row.span/32767.0*head.fine.t
		var n := at+many*14
		var c := n+many*3
		var x := 0
		var y := 0
		var z := 0
		var u := 0
		var v := 0
		var s := 0
		var t := 0
		var r := 0
		var g := 0
		var b := 0
		var o := 0
		for i in many:
			var h := at+i
			var w := raw[h]<<8|raw[h+many]
			x += w>>1^-(w&1)
			w = raw[h+many*2]<<8|raw[h+many*3]
			y += w>>1^-(w&1)
			w = raw[h+many*4]<<8|raw[h+many*5]
			z += w>>1^-(w&1)
			points[i] = Vector3(x,y,z)*step
			w = raw[h+many*6]<<8|raw[h+many*7]
			u += w>>1^-(w&1)
			w = raw[h+many*8]<<8|raw[h+many*9]
			v += w>>1^-(w&1)
			uv[i] = Vector2(u,v)*span
			w = raw[h+many*10]<<8|raw[h+many*11]
			s += w>>1^-(w&1)
			w = raw[h+many*12]<<8|raw[h+many*13]
			t += w>>1^-(w&1)
			uv2[i] = Vector2(s,t)*light
			normals[i] = Vector3(raw.decode_s8(n+i),raw.decode_s8(n+many+i),raw.decode_s8(n+many*2+i))*soft
			r = r+raw[c+i]&255
			g = g+raw[c+many+i]&255
			b = b+raw[c+many*2+i]&255
			o = o+raw[c+many*3+i]&255
			tints[i] = Color8(r,g,b,o)
		var faces := PackedInt32Array()
		var corners: int = row.faces*3
		faces.resize(corners)
		var first := c+many*4
		var newest := 0
		for k in corners:
			var back := raw[first+k]<<8|raw[first+corners+k] if not row.wide else raw[first+k]<<16|raw[first+corners+k]<<8|raw[first+corners*2+k]
			# Godot sees a triangle from the side on which it runs clockwise.
			faces[k if k%3 == 0 else k+1 if k%3 == 1 else k-1] = newest-back
			if back == 0: newest += 1
		at = first+corners*(3 if row.wide else 2)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TEX_UV] = uv
		arrays[Mesh.ARRAY_TEX_UV2] = uv2
		arrays[Mesh.ARRAY_COLOR] = tints
		arrays[Mesh.ARRAY_INDEX] = faces
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		groups.append({"tile":row.tile,"mesh":mesh,"name":row.get("name","")})
	return {"head":head,"groups":groups}
