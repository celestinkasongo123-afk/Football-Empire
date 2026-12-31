extends Node3D

# A truncated icosahedron. The twelve original vertices become pentagons,
# and the twenty triangular faces become hexagons. Round each panel onto a
# 22 cm sphere, bevel its boundary and tint the stitching for close cameras.
const RADIUS := .11
const DARK := Color("101637")
const SEAM := Color("78809a")
static var panels: ArrayMesh
static var bright: ArrayMesh	# for a white pitch
var visual: MeshInstance3D

func _ready():
	if not panels:
		panels = _build_panels()
	visual = MeshInstance3D.new()
	visual.mesh = panels
	add_child(visual)
	var game = get_parent()
	if "elements" in game and game.elements: dress(game.elements.sky.get("cover",0.0) > .25)

## An orange one is easier to see on snow.
func dress(on_snow: bool) -> void:
	if visual == null: return
	if on_snow and bright == null: bright = _build_panels(Color("ff6a13"),Color("1d2350"))
	visual.mesh = bright if on_snow else panels

func _build_panels(light := Color.WHITE, dark := DARK) -> ArrayMesh:
	var vertices: Array[Vector3] = []
	var phi := (1.0 + sqrt(5.0)) * .5
	for i in [-1,1]:
		for j in [-1,1]:
			vertices.append(Vector3(i,j*phi,0).normalized())
			vertices.append(Vector3(0,i,j*phi).normalized())
			vertices.append(Vector3(j*phi,0,i).normalized())
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in vertices.size():
		var a := vertices[i]
		var tangent := a.cross(Vector3.UP).normalized()
		var up := a.cross(tangent)
		var pentagon: Array[Vector3] = []
		for j in vertices.size():
			var b := vertices[j]
			if j == i or a.dot(b) <= 0:
				continue
			pentagon.append((2*a+b).normalized())
			if j < i:
				continue
			# Ascending indices ensure each triangle is visited once.
			for k in range(j+1,vertices.size()):
				var c := vertices[k]
				if a.dot(c) > 0 and b.dot(c) > 0:
					var hexagon: Array[Vector3] = [2*a+b,a+2*b,2*b+c,b+2*c,2*c+a,c+2*a]
					_panel(builder,hexagon,light)
		pentagon.sort_custom(func(u,v):
			return atan2(u.dot(up),u.dot(tangent)) < atan2(v.dot(up),v.dot(tangent)))
		_panel(builder,pentagon,dark)
	builder.index()
	var mesh := builder.commit()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = .67
	mesh.surface_set_material(0,material)
	return mesh

func _panel(builder: SurfaceTool, points: Array[Vector3], tint: Color):
	var center := Vector3.ZERO
	for point in points:
		center += point
	center = center.normalized()
	if (points[1]-points[0]).cross(points[2]-points[0]).dot(center) > 0:
		points.reverse()
	for i in points.size():
		var a := points[i-1].normalized()
		var b := points[i].normalized()
		for part in 3:
			var lo := a.lerp(b,part/3.0).normalized()
			var hi := a.lerp(b,(part+1)/3.0).normalized()
			var start := center
			var end := center
			for f in [.5,.965,1.0]:
				var edge: bool = f == 1.0
				var u := center.lerp(lo,f).normalized()
				var v := center.lerp(hi,f).normalized()
				_vertex(builder,start,tint)
				_vertex(builder,u,SEAM if edge else tint,edge)
				_vertex(builder,v,SEAM if edge else tint,edge)
				if f > .5:
					_vertex(builder,start,tint)
					_vertex(builder,v,SEAM if edge else tint,edge)
					_vertex(builder,end,tint)
				start = u
				end = v

func _vertex(builder: SurfaceTool, normal: Vector3, tint: Color, seam := false):
	builder.set_color(tint)
	builder.set_normal(normal)
	builder.add_vertex(normal*(RADIUS-.0006 if seam else RADIUS))
