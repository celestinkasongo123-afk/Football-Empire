extends RefCounted

const Groom := preload("res://world/groom.gd")
const LIDS := [
	[102,60,57,54,1,0,6,9,12,15,18],
	[2499,2457,2454,2451,2398,2397,2403,2406,2409,2412,2415]]
static var corners: Array[Vector3i] = []
static var weights := PackedVector3Array()
static var traits := PackedColorArray()

static func _anchors(reference: Mesh,mask: Texture2D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7183
	for row in LIDS:
		for j in row.size()-1:
			var count := 5 if j == 0 or j >= 7 else 14
			for k in count:
				var t := (k+rng.randf())/count
				corners.append(Vector3i(row[j],row[j+1],row[j]))
				weights.append(Vector3(1.0-t,t,0.0))
				traits.append(Color(1.0,(j+t)/(row.size()-1),rng.randf(),rng.randf()))

	var img := mask.get_image()
	if img.is_compressed(): img.decompress()
	var arrays := reference.surface_get_arrays(0)
	var pos: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i in range(0,indices.size(),3):
		var a := indices[i]
		var b := indices[i+1]
		var c := indices[i+2]
		var centre := (pos[a]+pos[b]+pos[c])/3.0-Groom.JOINT
		if centre.z > -.06 or centre.y < .037 or centre.y > .078 or uv[a].x > .715: continue
		var area := 500000.0*(pos[b]-pos[a]).cross(pos[c]-pos[a]).length()
		for j in floori(area*1.85+rng.randf()):
			var u := rng.randf()
			var v := rng.randf()
			if u+v > 1.0:
				u = 1.0-u
				v = 1.0-v
			var sample := uv[a]*(1.0-u-v)+uv[b]*u+uv[c]*v
			var strength := img.get_pixelv(Vector2i(sample*Vector2(img.get_size()))).a
			if strength < .04: continue
			corners.append(Vector3i(a,b,c))
			weights.append(Vector3(1.0-u-v,u,v))
			traits.append(Color(0.0,strength,rng.randf(),rng.randf()))

static func _sample(data: PackedVector3Array,i: int) -> Vector3:
	var f := corners[i]
	var w := weights[i]
	return data[f.x]*w.x+data[f.y]*w.y+data[f.z]*w.z

static func _roots(face: Mesh) -> ImageTexture:
	if face.has_meta("eye_hair"): return face.get_meta("eye_hair")
	var data := Image.create(corners.size(),7,false,Image.FORMAT_RGBAF)
	var skin := face.surface_get_arrays(0)
	var shapes := face.surface_get_blend_shape_arrays(0)
	for i in corners.size():
		var p := _sample(skin[Mesh.ARRAY_VERTEX],i)
		var normal := _sample(skin[Mesh.ARRAY_NORMAL],i).normalized()
		var anchor := p-Groom.JOINT
		data.set_pixel(i,0,Color(anchor.x,anchor.y,anchor.z))
		for j in shapes.size():
			var delta := _sample(shapes[j][Mesh.ARRAY_VERTEX],i)-p
			data.set_pixel(i,j+1,Color(delta.x,delta.y,delta.z))
		data.set_pixel(i,5,Color(normal.x,normal.y,normal.z))
		data.set_pixel(i,6,traits[i])
	var texture := ImageTexture.create_from_image(data)
	face.set_meta("eye_hair",texture)
	return texture

static func fit(host: Node3D,face: Mesh,reference: Mesh,mask: Texture2D,tone: Color,brows: float) -> ShaderMaterial:
	if corners.is_empty(): _anchors(reference,mask)
	var node := MeshInstance3D.new()
	node.name = "BrowsAndLashes"
	node.mesh = Groom.sheet(corners.size(),4,2)
	var material := ShaderMaterial.new()
	material.shader = preload("res://world/shaders/eye_hair.gdshader")
	material.set_shader_parameter("roots",_roots(face))
	material.set_shader_parameter("tone",tone)
	material.set_shader_parameter("brows",brows)
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(node)
	return material
