extends RefCounted

const Contact := preload("res://world/boot_contact.gd")
const PER_PLAYER := 4

static func batch(count: int) -> MultiMeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.orientation = PlaneMesh.FACE_Y
	var contacts := MultiMesh.new()
	contacts.transform_format = MultiMesh.TRANSFORM_3D
	contacts.use_custom_data = true
	contacts.mesh = quad
	contacts.instance_count = count
	contacts.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.name = "Contacts"
	node.multimesh = contacts
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://world/shaders/contact.gdshader")
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

static func feet(pool: MultiMesh,start: int,actor,to_floor: Transform3D,fade: float,y: float) -> void:
	for i in 2:
		var boot: Transform3D = to_floor*actor.feet[i].global_transform
		var fore := boot*Vector3(0,-Contact.STUD,-.124)
		var heel := boot*Vector3(0,-Contact.STUD,.012)
		var axis := heel-fore
		axis.y = 0.0
		if axis.length_squared() < .0001: axis = Vector3.BACK
		else: axis = axis.normalized()
		var across := Vector3.UP.cross(axis)
		for j in 2:
			var at := fore if j == 0 else heel
			var airborne := smoothstep(.012,.21,at.y)
			var w := (.26 if j == 0 else .21)*boot.basis.x.length()+.11*airborne
			var l := (.38 if j == 0 else .32)*boot.basis.z.length()+.09*airborne
			var basis := Basis(across*w,Vector3.UP,axis*l)
			var index := start+i*2+j
			pool.set_instance_transform(index,Transform3D(basis,Vector3(at.x,y,at.z)))
			pool.set_instance_custom_data(index,Color(fade*(1.0-airborne),0,0,0))
