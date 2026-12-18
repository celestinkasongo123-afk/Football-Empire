extends Node3D

# Panel centres are the vertices of a regular icosahedron.
func _ready():
	var centres: Array[Vector3] = []
	var phi := (1.0 + sqrt(5.0)) * .5
	for i in [-1,1]:
		for j in [-1,1]:
			centres.append(Vector3(i,j*phi,0).normalized())
			centres.append(Vector3(0,i,j*phi).normalized())
			centres.append(Vector3(j*phi,0,i).normalized())
	var sphere := SphereMesh.new()
	sphere.radius = .11
	sphere.height = .22
	sphere.radial_segments = 64
	sphere.rings = 32
	var arrays := sphere.get_mesh_arrays()
	var colors := PackedColorArray()
	for normal in arrays[Mesh.ARRAY_NORMAL]:
		var dot := -1.0
		for axis in centres:
			dot = maxf(dot,axis.dot(normal))
		colors.append(Color("101637") if dot > .958 else Color.WHITE)
	arrays[Mesh.ARRAY_COLOR] = colors
	var panels := ArrayMesh.new()
	panels.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	var visual := MeshInstance3D.new()
	visual.mesh = panels
	visual.material_override = material
	add_child(visual)
