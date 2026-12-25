extends SceneTree
# Packs the Python export into engine meshes with automatic detail levels.
# godot --headless --path . --script tools/build_athlete.gd -- <work folder>

var blob: PackedByteArray

func _init() -> void:
	var folder: String=OS.get_cmdline_user_args()[0]
	blob=FileAccess.get_file_as_bytes(folder.path_join("athlete.bin"))
	var meta: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("athlete.json")))
	var rig: Dictionary=meta["_"]
	meta.erase("_")
	for key: String in meta:
		if meta[key].has("table"): tabulate(key,meta[key])
		else: pack(key,meta[key])
	write_rig(rig)
	quit()

func floats(span: Array) -> PackedFloat32Array:
	return blob.slice(int(span[0]),int(span[0]+span[1])).to_float32_array()

func vectors(span: Array) -> PackedVector3Array:
	var f:=floats(span)
	var out:=PackedVector3Array()
	out.resize(f.size()/3)
	for i in out.size():
		out[i]=Vector3(f[i*3],f[i*3+1],f[i*3+2])
	return out

func pairs(span: Array) -> PackedVector2Array:
	var f:=floats(span)
	var out:=PackedVector2Array()
	out.resize(f.size()/2)
	for i in out.size():
		out[i]=Vector2(f[i*2],f[i*2+1])
	return out

# Slider displacements travel as a half precision image, one row per vector set.
func tabulate(key: String, entry: Dictionary) -> void:
	var image:=Image.create_from_data(int(entry.columns),int(entry.rows),false,Image.FORMAT_RGBF,blob.slice(int(entry.table[0]),int(entry.table[0]+entry.table[1])))
	image.convert(Image.FORMAT_RGBH)
	print(key," ",image.get_size()," ",error_string(ResourceSaver.save(image,"res://art/athlete/%s.res"%key,ResourceSaver.FLAG_COMPRESS)))

func pack(key: String, entry: Dictionary) -> void:
	var arrays: Array=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vectors(entry.vertex)
	arrays[Mesh.ARRAY_NORMAL]=vectors(entry.normal)
	if entry.has("tangent"):
		arrays[Mesh.ARRAY_TANGENT]=floats(entry.tangent)
	arrays[Mesh.ARRAY_TEX_UV]=pairs(entry.uv)
	if entry.has("uv2"):
		arrays[Mesh.ARRAY_TEX_UV2]=pairs(entry.uv2)
	if entry.has("color"):
		var f:=floats(entry.color)
		var colours:=PackedColorArray()
		colours.resize(f.size()/4)
		for i in colours.size():
			colours[i]=Color(f[i*4],f[i*4+1],f[i*4+2],f[i*4+3])
		arrays[Mesh.ARRAY_COLOR]=colours
	arrays[Mesh.ARRAY_INDEX]=blob.slice(int(entry.index[0]),int(entry.index[0]+entry.index[1])).to_int32_array()
	if entry.has("bones"):
		arrays[Mesh.ARRAY_BONES]=blob.slice(int(entry.bones[0]),int(entry.bones[0]+entry.bones[1])).to_int32_array()
		arrays[Mesh.ARRAY_WEIGHTS]=floats(entry.weights)
	var mesh:=ImporterMesh.new()
	var shapes: Array[Array]=[]
	# Portrait meshes are only seen close up, match meshes need every level.
	if entry.has("shapes"):
		mesh.set_blend_shape_mode(Mesh.BLEND_SHAPE_MODE_NORMALIZED)
		for shape: String in entry.shapes:
			mesh.add_blend_shape(shape)
			var moved: Array=[]
			moved.resize(Mesh.ARRAY_MAX)
			moved[Mesh.ARRAY_VERTEX]=vectors(entry.shapes[shape][0])
			moved[Mesh.ARRAY_NORMAL]=vectors(entry.shapes[shape][1])
			moved[Mesh.ARRAY_TANGENT]=arrays[Mesh.ARRAY_TANGENT]
			shapes.append(moved)
	mesh.add_surface(Mesh.PRIMITIVE_TRIANGLES,arrays,shapes)
	if not key.begins_with("face") and not key.begins_with("scalp"):
		mesh.generate_lods(60.0,25.0,[])
	var result:=mesh.get_mesh()
	var levels: Array=[]
	for i in mesh.get_surface_lod_count(0):
		levels.append(mesh.get_surface_lod_indices(0,i).size()/3)
	var error:=ResourceSaver.save(result,"res://art/athlete/%s.res"%key,ResourceSaver.FLAG_COMPRESS)
	print(key," ",arrays[Mesh.ARRAY_VERTEX].size()," verts, triangles ",arrays[Mesh.ARRAY_INDEX].size()/3," ",levels," ",error_string(error))

func write_rig(rig: Dictionary) -> void:
	var skin:=Skin.new()
	var rests:={}
	for bone: String in rig.bones:
		var at: Array=rig.at[bone]
		var r: Array=rig.rot[bone]
		var frame:=Transform3D(Basis(Vector3(r[0][0],r[0][1],r[0][2]),Vector3(r[1][0],r[1][1],r[1][2]),Vector3(r[2][0],r[2][1],r[2][2])),Vector3(at[0],at[1],at[2]))
		skin.add_named_bind(bone,frame.affine_inverse())
		rests[bone]=frame
	print("skin ",error_string(ResourceSaver.save(skin,"res://art/athlete/skin.res",ResourceSaver.FLAG_COMPRESS)))
	for bone: String in rests:
		print(bone," ",rests[bone].origin.snapped(Vector3.ONE*.0001)," x ",rests[bone].basis.x.snapped(Vector3.ONE*.001)," y ",rests[bone].basis.y.snapped(Vector3.ONE*.001))
