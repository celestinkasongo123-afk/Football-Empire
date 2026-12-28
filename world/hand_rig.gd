extends RefCounted
## Close hands. Keep the original palm and thumb influences and replace
## only the shared Fingers and Tips weights with joint chains for each digit.
const Look := preload("res://world/athlete_look.gd")
const NAMES := ["Index","Middle","Ring","Little"]
# Knuckle, middle and end joints, in millimetres in the right Fingers frame.
const JOINTS := [
	[Vector3(-36,-2,5),Vector3(-45,-37,18),Vector3(-50,-62,28)],
	[Vector3(-10,-8,-3),Vector3(-9,-44,14),Vector3(-7,-73,28)],
	[Vector3(15,-3,-1),Vector3(20,-40,12),Vector3(26,-66,23)],
	[Vector3(36,11,10),Vector3(45,-16,19),Vector3(49,-33,28)]]
const SPREAD := [.19,-.015,-.14,-.23]
static var detailed: Skin
static var rest: Array[Transform3D] = []
static var meshes := {}
static var thumbs: Array[Transform3D] = []
static var palm_axes: Array[Basis] = []

static func _prepare() -> void:
	detailed = Look.binds().duplicate()
	for hand in 2:
		var palm := Look.frame(8+7*hand)
		thumbs.append(Look.local_rest(11+7*hand))
		palm_axes.append(Look.local_rest(9+7*hand).basis)
		for digit in 4:
			var parent := palm
			for joint in 3:
				var at: Vector3 = JOINTS[digit][joint]*.001
				if hand==0: at.x = -at.x
				var bind := Look.frame(9+7*hand).translated_local(at)
				var prefix := "Right" if hand else "Left"
				detailed.add_named_bind(prefix+NAMES[digit]+str(joint),bind.affine_inverse())
				rest.append(parent.affine_inverse()*bind)
				parent = bind

static func fit(body: Skeleton3D, part: MeshInstance3D) -> void:
	if detailed==null: _prepare()
	if body.get_bone_count()==Look.BONES.size():
		for i in rest.size():
			var index := body.add_bone(detailed.get_bind_name(Look.BONES.size()+i))
			body.set_bone_parent(index,index-1 if i%3 else (8 if i<12 else 15))
			body.set_bone_rest(index,rest[i])
			body.set_bone_pose(index,rest[i])
	var source := part.mesh
	if not meshes.has(source):
		var data := source.surface_get_arrays(0)
		_remap(data)
		var result := ArrayMesh.new()
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		meshes[source] = result
	part.skin = detailed
	part.mesh = meshes[source]

static func _digit(p: Vector3) -> int:
	var depth := maxf(0.,-p.y)
	if p.x < -26.-depth*.045: return 0
	if p.x < 5.: return 1
	return 2 if p.x < 32.+depth*.10 else 3

static func _remap(data: Array) -> void:
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = data[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = data[Mesh.ARRAY_WEIGHTS]
	var frames := [Look.frame(9).affine_inverse(),Look.frame(16).affine_inverse()]
	for vertex in points.size():
		if absf(points[vertex].x)<.4: continue
		var hand := int(points[vertex].x>0)
		var fingers := 9+7*hand
		var a := -1
		var b := -1
		var weight := 0.
		for slot in range(4*vertex,4*vertex+4):
			if bones[slot] in [fingers,fingers+1]:
				weight += weights[slot]
				if a<0: a = slot
				else: b = slot
			elif b<0 and weights[slot]==0.: b = slot
		if weight==0.: continue
		var p: Vector3 = (frames[hand]*points[vertex])*1000.
		if not hand: p.x = -p.x
		var digit := _digit(p)
		var mid: float = JOINTS[digit][1].y
		var end: float = JOINTS[digit][2].y
		var joint := int(p.y < (mid+end)*.5)
		var depth := end if joint else mid
		var band := minf(12.,(mid-end)*.50)
		var mix := smoothstep(-depth-band,-depth+band,-p.y) if b>=0 else 0.
		bones[a] = Look.BONES.size()+hand*12+digit*3+joint
		weights[a] = weight*(1.-mix)
		if b>=0:
			bones[b] = bones[a]+1
			weights[b] = weight*mix
	data[Mesh.ARRAY_BONES] = bones
	data[Mesh.ARRAY_WEIGHTS] = weights

static func pose(body: Skeleton3D, grip: float, pointing: float) -> void:
	for hand in 2:
		var gesture := pointing if hand else 0.
		# Oppose the thumb across the palm in the same frame as the
		# knuckles, mirrored to keep the pads facing the bent fingers.
		var thumb := 11+7*hand
		var joint := thumbs[hand]
		var axes := palm_axes[hand]
		var turn := (hand*2-1)*lerpf(grip,1.,gesture)
		joint.basis = axes*Basis.from_euler(Vector3(-.23*absf(turn),turn*.88,turn*.48))*axes.inverse()*joint.basis
		body.set_bone_pose(thumb,joint)
		for digit in 4:
			var start := hand*12+digit*3
			# The little and ring fingers curl first. A raised index
			# straightens while its neighbours close against the palm.
			var g := lerpf(clampf(grip,0.,1.),0. if digit==0 else .95,gesture)
			var curl := g+(digit-1.2)*.16*g*(1.-g)
			var spread: float = SPREAD[digit]*(hand*2-1)*(.47+.42*curl)
			var base := rest[start]
			var tuck := .29*curl if digit==3 else 0.
			base.basis *= Basis.from_euler(Vector3(.27-1.48*curl-tuck,spread*curl*.94-(hand*2-1)*.65*tuck,spread))
			body.set_bone_pose(Look.BONES.size()+start,base)
			var middle := Quaternion(Vector3.RIGHT,-1.40*curl)
			if digit==3:
				middle *= Quaternion(Vector3.BACK,-.24*(hand*2-1)*curl)
			body.set_bone_pose_rotation(Look.BONES.size()+start+1,middle)
			body.set_bone_pose_rotation(Look.BONES.size()+start+2,Quaternion(Vector3.RIGHT,-.70*curl))
