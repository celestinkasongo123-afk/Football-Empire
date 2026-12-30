extends SceneTree
## Packs the twelve close and twelve distant heads into art/athlete/faces.bin.
##
##   godot --headless --path . --script tools/pack_faces.gd -- DIR_WITH_FACE_AND_HEAD_RES
##
## All heads of a kind share their triangles, UVs and weights. The first head is stored
## whole, the others as differences of positions, normals and tangents in steps of
## 4 micrometres and 1/8192. world/athlete_look.gd::head() puts them together again.

const PLACE := 250000.0
const TURN := 8192.0

func _initialize() -> void:
	var from: String = OS.get_cmdline_user_args()[0]
	var out := {}
	for kind in ["face","head"]:
		var all := []
		for i in 12:
			var m: ArrayMesh = load("%s/%s%d.res"%[from,kind,i])
			all.append([m.surface_get_arrays(0),m.surface_get_blend_shape_arrays(0),m.surface_get_format(0)])
		var first: Array = all[0]
		var sheets := []
		for i in range(1,12):
			var planes := PackedByteArray()
			for shape in 5:
				# Expressions are compared as movements away from the resting face.
				var mine: Array = all[i][0] if shape == 0 else all[i][1][shape-1]
				var base: Array = first[0] if shape == 0 else first[1][shape-1]
				for field in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL]:
					var a: PackedVector3Array = mine[field]
					var b: PackedVector3Array = base[field]
					var scale := PLACE if field == Mesh.ARRAY_VERTEX else TURN
					var rest_a: PackedVector3Array = all[i][0][field]
					var rest_b: PackedVector3Array = first[0][field]
					for axis in 3:
						var row := PackedInt32Array()
						for v in a.size():
							var step := roundi(a[v][axis]*scale)-roundi(b[v][axis]*scale)
							if shape > 0: step -= roundi(rest_a[v][axis]*scale)-roundi(rest_b[v][axis]*scale)
							row.append(step)
						_plane(planes,row)
			var t: PackedFloat32Array = all[i][0][Mesh.ARRAY_TANGENT]
			var u: PackedFloat32Array = first[0][Mesh.ARRAY_TANGENT]
			for axis in 3:
				var row := PackedInt32Array()
				for v in t.size()/4: row.append(roundi(t[v*4+axis]*1024)-roundi(u[v*4+axis]*1024))
				_plane(planes,row)
			sheets.append(planes.compress(FileAccess.COMPRESSION_ZSTD))
			sheets.append(planes.size())
		out[kind] = {"arrays":first[0],"blends":first[1],"names":range(4).map(func(k): return str(load("%s/%s0.res"%[from,kind]).get_blend_shape_name(k))),"others":sheets}
	var raw := var_to_bytes(out)
	var file := FileAccess.open("res://art/athlete/faces.bin",FileAccess.WRITE)
	file.store_32(raw.size())
	file.store_buffer(raw.compress(FileAccess.COMPRESSION_ZSTD))
	file.close()
	print("Heads packed: ",FileAccess.get_file_as_bytes("res://art/athlete/faces.bin").size())
	quit()

## Low bytes first, then high bytes: rows of small numbers compress much better that way.
func _plane(planes: PackedByteArray, row: PackedInt32Array) -> void:
	var low := PackedByteArray()
	var high := PackedByteArray()
	for x in row:
		assert(absi(x) < 32768)
		var z := x*2 if x >= 0 else -x*2-1	# signs go to the lowest bit
		low.append(z&255)
		high.append((z>>8)&255)
	planes.append_array(low)
	planes.append_array(high)
