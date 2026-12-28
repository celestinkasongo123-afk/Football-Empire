extends SceneTree

const Athlete := preload("res://world/athlete.gd")
const Look := preload("res://world/athlete_look.gd")

func _initialize():
	call_deferred("run")

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var camera := Camera3D.new()
	var p := Athlete.new()
	root.add_child(camera)
	root.add_child(p)
	var source := Look.binds()
	for build in Look.BUILDS.size():
		var profile := {"id":70+build,"physique":build}
		p.setup(0,8,-1,-1,-1,profile,false)
		assert(p.body.get_bone_count()==Look.BONES.size())
		assert(p.limb_surface.skin==source)
		var far := p.limb_surface.mesh
		camera.position = p.head.global_position+Vector3.BACK
		p.frame_detail(camera)
		var detailed := p.limb_surface.mesh
		var skin := p.limb_surface.skin
		assert(skin.get_bind_count()==Look.BONES.size()+24)
		assert(p.body.get_bone_count()==skin.get_bind_count())
		var used := {}
		var data := detailed.surface_get_arrays(0)
		var weights: PackedFloat32Array = data[Mesh.ARRAY_WEIGHTS]
		var bones: PackedInt32Array = data[Mesh.ARRAY_BONES]
		for slot in bones.size():
			if weights[slot]>.005:
				assert(bones[slot] not in [9,10,16,17])
				used[bones[slot]] = true
		for bone in range(Look.BONES.size(),skin.get_bind_count()):
			assert(used.has(bone))
			assert(p.body.get_bone_name(bone)==skin.get_bind_name(bone))
			var identity := p.body.get_bone_global_rest(bone)*skin.get_bind_pose(bone)
			assert(identity.is_equal_approx(Transform3D.IDENTITY))
		# A call extends one index. Other fingers on that hand are
		# flexed, while the free hand opens and keeps its own pose.
		p.action("call")
		p.animate(3.,.43,false)
		assert(p.pointing>.95)
		var index := p.body.find_bone("RightIndex1")
		var middle := p.body.find_bone("RightMiddle1")
		var left := p.body.find_bone("LeftMiddle1")
		assert(p.body.get_bone_pose_rotation(index).get_angle()<.1)
		assert(p.body.get_bone_pose_rotation(middle).get_angle()>1.)
		assert(p.body.get_bone_pose_rotation(left).get_angle()<.2)
		var cloth: ShaderMaterial = p.outfit.material_override
		var pull: Vector4 = cloth.get_shader_parameter("pull")
		assert(pull.w>pull.z)
		var before: Vector4 = cloth.get_shader_parameter("motion")
		p.animate(0.,.9,false)
		assert(p.pointing==0. and cloth.get_shader_parameter("motion")!=before)
		p.fist = 1.
		p.follow()
		assert(p.body.get_bone_pose_rotation(index).get_angle()>1.)
		assert(p.body.get_bone_pose_rotation(left).get_angle()>1.)
		camera.position += Vector3.BACK*20.
		p.frame_detail(camera)
		assert(p.limb_surface.mesh==far and p.limb_surface.skin==source)
		camera.position = p.head.global_position+Vector3.BACK
		p.frame_detail(camera)
		assert(p.limb_surface.mesh==detailed and p.body.get_bone_count()==skin.get_bind_count())
		p.cinematic = true
		p.setup(1,5,-1,-1,-1,profile,false)
		assert(p.limb_surface.mesh==detailed and p.limb_surface.skin==skin)
		assert(p.face.material_override.get_shader_parameter("skin_grain")==p.limb_surface.material_override.get_shader_parameter("skin_grain"))
		p.setup(0,1,-1,-1,-1,profile,true)
		assert(p.body.get_bone_count()==Look.BONES.size() and p.limb_surface.skin==source)
		p.cinematic = false
	assert(source.get_bind_count()==Look.BONES.size())
	print("Finger weights, rest poses, pass signal, cloth motion, detail reuse and keeper gloves passed on five builds")
	quit()
