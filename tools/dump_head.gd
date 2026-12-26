extends SceneTree
## Writes the head as the game loads it for tools/athlete/groom.py, close and light:
## godot --headless --script tools/dump_head.gd -- <folder>
## v place, normal, colour, picture place, share of the skull; then smile, focus and shout as moves.
func _initialize() -> void:
	var folder: String = OS.get_cmdline_user_args()[0]
	for name in ["face0","head0"]:
		var mesh: ArrayMesh = load("res://art/athlete/%s.res"%name)
		var a: Array = mesh.surface_get_arrays(0)
		var moves: Array = mesh.surface_get_blend_shape_arrays(0)
		var file := FileAccess.open("%s/%s.txt"%[folder,name],FileAccess.WRITE)
		for i in a[Mesh.ARRAY_VERTEX].size():
			var v: Vector3 = a[Mesh.ARRAY_VERTEX][i]
			var n: Vector3 = a[Mesh.ARRAY_NORMAL][i]
			var c: Color = a[Mesh.ARRAY_COLOR][i]
			var u: Vector2 = a[Mesh.ARRAY_TEX_UV][i]
			var row := "v %f %f %f %f %f %f %f %f %f %f %f %f"%[v.x,v.y,v.z,n.x,n.y,n.z,c.r,c.g,c.b,c.a,u.x,u.y]
			var skull := 0.0
			for k in 4: if a[Mesh.ARRAY_BONES][i*4+k] == 4: skull += a[Mesh.ARRAY_WEIGHTS][i*4+k]
			row += " %f"%skull
			for shape in [1,2,3]:
				var to: Vector3 = moves[shape][Mesh.ARRAY_VERTEX][i]-v
				row += " %f %f %f"%[to.x,to.y,to.z]
			file.store_line(row)
		for i in range(0,a[Mesh.ARRAY_INDEX].size(),3): file.store_line("f %d %d %d"%[a[Mesh.ARRAY_INDEX][i],a[Mesh.ARRAY_INDEX][i+1],a[Mesh.ARRAY_INDEX][i+2]])
	quit()
