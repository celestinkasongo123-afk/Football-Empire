extends RefCounted
const Neck := preload("res://world/neck.gd")

# Anatomical landmarks in millimetres from the head joint. Each paired
# landmark pulls both sides of the face. Keep the eyes, lids, teeth and
# lips in the same field so expressions can use the original topology.
# Centre and falloff radius along each axis.
const CENTRES := [
	Vector3(53,-40,-49), Vector3(0,-65,-86), Vector3(44,-7,-80),
	Vector3(47,16,-82), Vector3(33,55,-97), Vector3(43,42,-91),
	Vector3(14,-6,-109),Vector3(20,-32,-102),
	Vector3(3,21,-111),Vector3(6,0,-122),Vector3(7,-22,-109),
	Vector3(8,-36,-109),Vector3(9,-48,-109),Vector3(38,25,-92),
	Vector3(62,42,-64),Vector3(59,-29,-46),Vector3(29,-16,-95)]
const RADII := [
	Vector3(38,42,34), Vector3(50,35,40), Vector3(31,34,32),
	Vector3(30,25,31), Vector3(23,16,22), Vector3(14,10,23),
	Vector3(10,19,25),Vector3(15,16,29),
	Vector3(10,24,18),Vector3(10,11,15),Vector3(6,8,13),
	Vector3(15,7,17),Vector3(20,7,16),Vector3(19,9,14),
	Vector3(18,27,28),Vector3(20,23,31),Vector3(13,17,18)]

# Width of jaw, chin length, cheek volume, cheekbone, brow depth,
# outer eye lift, nose wing width, corner of mouth lift (mm).
const BASE := [
	[3,1,-1,1,1,0,0,0], [-3,3,1,0,-1,0,-1,0],
	[2,-1,1,2,1,0,1,0], [-3,-2,2,1,0,1,1,0],
	[3,-2,1,2,0,1,0,1], [-2,2,-3,3,2,0,0,0],
	[-4,2,-1,1,2,-1,1,-1], [1,-3,3,1,0,1,0,1],
	[-2,1,-1,2,0,1,-1,1], [-4,3,-3,3,2,0,0,-1],
	[2,3,-1,1,1,-1,-1,0], [4,0,0,1,2,0,0,-1]]
# Art direction tied to registration and original base. Picking a different
# head in the creator switches back to its own proportions.
const CUSTOM := {
	"tm-955357":[3,[-4,-3,3,2,1,1,1,-1]], # Kroupi
	"Q21621995":[2,[3,-5,5,3,2,1,-1,2]], # Mbappé
	"Q66241169":[7,[3,3,-3,3,3,2,-2,0]], # Bellingham
	"Q28973866":[2,[-4,2,-3,4,1,2,2,2]], # Vinícius
	"fwc26-919":[0,[5,3,-2,3,2,2,-1,-1]], # Haaland
	"fwc26-1151":[3,[-1,-4,5,2,0,0,2,2]] # Saka
}

static func recipe(index: int, uid: String) -> Array:
	var special: Array = CUSTOM.get(uid,[])
	return special[1] if not special.is_empty() and special[0] == index else BASE[index]

# Cache only the fixed fields, independently of editor sliders.
static var fields := {}
static func field(key: String, mesh: Mesh, origin: Vector3, amounts: Array) -> Array:
	if fields.has(key): return fields[key]
	var pulls := [
		Vector3(amounts[0],0,0), Vector3(0,-amounts[1],0),
		Vector3(.40,0,-.65)*amounts[2], Vector3(.38,.18,-.83)*amounts[3],
		Vector3(0,-.5,-1)*amounts[4], Vector3(0,amounts[5],0),
		Vector3(amounts[6],0,0),Vector3(0,amounts[7],0),

		Vector3(0,0,-.65-.46*amounts[4]),Vector3(0,.32,-.82-.31*amounts[6]),
		Vector3(0,.32,-.67),Vector3(0,-.27,-1.05-.16*amounts[2]),
		Vector3(0,0,.86),

		Vector3(.2,.14,-1.08),Vector3(-1.45,0,.83),
		Vector3(1.18+.32*amounts[0],-.28,0),Vector3(.36,.26,-.84)]
	var source := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = source[Mesh.ARRAY_NORMAL]
	var offsets := PackedVector3Array()
	var bends := PackedVector3Array()
	offsets.resize(points.size())
	bends.resize(points.size())
	for i in points.size():
		var p := (points[i]-origin)*1000.
		# The stock neck flares above the collar when the head turns.
		# Taper that outer ridge into the trapezius and leave the shirt
		# opening, jaw and front of the throat at their fitted dimensions.
		if p.y < -24.0 and p.y > -143.0 and p.z > -65.0:
			var change := Neck.adjust(p,normals[i])
			offsets[i] = change[0]
			bends[i] = change[1]
		if p.z > 0 or p.y > 90 or p.y < -116: continue
		var side := Vector3(signf(p.x),1,1)
		p.x = absf(p.x)
		var delta := Vector3.ZERO
		var jac := Basis.IDENTITY
		for j in pulls.size():
			var d: Vector3 = (p-CENTRES[j])/RADII[j]
			var w := 1.0-d.length_squared()*.5
			if w <= 0: continue
			# Compact cubic kernel with a smooth derivative on the edge.
			var pull: Vector3 = pulls[j]*side
			var gradient: Vector3 = -3.*w*w*d*side/RADII[j]
			delta += pull*w*w*w
			jac.x += pull*gradient.x
			jac.y += pull*gradient.y
			jac.z += pull*gradient.z
		offsets[i] += delta*.001
		bends[i] += (jac.inverse().transposed()*normals[i]).normalized()-normals[i]
	fields[key] = [offsets,bends]
	return fields[key]
