extends SceneTree

const Athlete = preload("res://world/athlete.gd")
const Look = preload("res://world/athlete_look.gd")
const Body = preload("res://world/body_contours.gd")

func _initialize():
	call_deferred("run")

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var seen := {}
	for i in 100:
		var p := {"id":i,"shirt":1}
		var shape := Look.proportions(p)
		p.shirt = 55
		assert(shape == Look.proportions(p) and shape.size()==25)
		assert(shape.all(func(v): return absf(v)<=.4))
		seen[str(shape)] = true
	assert(seen.size()==100)
	assert(Look.proportions({"uid":"same","id":15})==Look.proportions({"uid":"same","id":1}))
	assert(Look.proportions({"id":4,"pulls":[.1,.3]})==[.1,.3])
	var chest := []
	var camera := Camera3D.new()
	var p := Athlete.new()
	root.add_child(camera)
	root.add_child(p)
	for build in Look.BUILDS.size():
		p.setup(0,8,-1,-1,-1,{"id":build+1,"physique":build},build==1)
		var low := [p.outfit.mesh,p.limb_surface.mesh,p.face.mesh]
		var body_points = low[0].surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		chest.append(body_points)
		check_hem(p.outfit.mesh)
		var close := p.head.global_position + Vector3.BACK*1.25
		camera.position = close
		p.frame_detail(camera)
		assert(p.close_up)
		check_hem(p.outfit.mesh)
		var high := [p.outfit.mesh,p.limb_surface.mesh,p.face.mesh]
		for i in 3:
			assert(high[i].surface_get_array_len(0)>low[i].surface_get_array_len(0))
			check_surface(high[i],p.limb_surface.skin.get_bind_count() if i==1 else Look.BONES.size())
		for kind in ["instep","slide","header","catch"]:
			p.action(kind)
			for tick in 10: p.animate(3.,p.length(kind)/10.,false)
			p.animate(0.,.1,false)
			for bone in p.body.get_bone_count():
				assert(p.body.get_bone_global_pose(bone).is_finite())
		camera.position = close + Vector3.BACK*30.
		p.frame_detail(camera)
		assert(not p.close_up and [p.outfit.mesh,p.limb_surface.mesh,p.face.mesh]==low)
		camera.position = close
		p.frame_detail(camera)
		assert([p.outfit.mesh,p.limb_surface.mesh,p.face.mesh]==high)
		print(Look.BUILD_NAMES[build]," close vertices ",high.map(func(m): return m.surface_get_array_len(0)))
	for i in chest.size():
		for j in i: assert(chest[i]!=chest[j])
	assert(Body.cache.size()==20)
	print("100 generated profiles, five physique meshes, skin weights, expressions, poses and detail reuse passed")
	quit()

func check_surface(mesh: Mesh, bind_count: int):
	var arrays := mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var n := vertices.size()
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	assert(arrays[Mesh.ARRAY_TEX_UV].size()==n and weights.size()==4*n)
	for index in arrays[Mesh.ARRAY_INDEX]: assert(index>=0 and index<n)
	for i in n:
		var total := 0.
		for j in range(4*i,4*i+4):
			assert(bones[j]>=0 and bones[j]<bind_count)
			total += weights[j]
		assert(absf(total-1.)<.0002)
	for surface in [arrays]+mesh.surface_get_blend_shape_arrays(0):
		assert(surface[Mesh.ARRAY_VERTEX].size()==n and surface[Mesh.ARRAY_TANGENT].size()==4*n)
		for point in surface[Mesh.ARRAY_VERTEX]: assert(point.is_finite())
		for normal in surface[Mesh.ARRAY_NORMAL]: assert(normal.is_finite() and is_equal_approx(normal.length(),1.))

func check_hem(mesh: Mesh):
	var a := mesh.surface_get_arrays(0)
	var count := 0
	for i in a[Mesh.ARRAY_VERTEX].size():
		var v: Vector3 = a[Mesh.ARRAY_VERTEX][i]
		if roundi(a[Mesh.ARRAY_COLOR][i].r*50.)/5 != 1 or v.y>.65 or absf(v.x)<.09: continue
		var follow := 0.
		for j in range(i*4,i*4+4):
			if a[Mesh.ARRAY_BONES][j]==(19 if v.x<0 else 23): follow += a[Mesh.ARRAY_WEIGHTS][j]
		assert(follow>.99,str(v," ",follow))
		count += 1
	assert(count>10)
