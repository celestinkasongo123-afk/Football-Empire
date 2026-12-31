extends RefCounted

const Look := preload("res://world/athlete_look.gd")
const Contours := preload("res://world/body_contours.gd")
const FITS := ["Regular","Fitted","Relaxed"]
const HEIGHTS := ["Standard","Low","High"]
const SLEEVES := ["Short","Long","Base layer"]
static var cuts := {}
static var extensions := {}

static func settings(profile: Dictionary,keeper: bool) -> Vector4i:
	var who := Look.identity(profile,0)
	var varied := profile.has("uid") or profile.has("id")
	var fit: int = Look.pick([0,1,0,2,1,0,1,0],hash(who*197+139)) if varied else 0
	var height: int = Look.pick([0,1,0,0,2,0,2,0,0,0],hash(who*23+87)) if varied else 0
	var tucked := int(varied and posmod(hash(who*5381+51),7) == 0)
	var sleeve := int(profile.get("accessory",0) == 3)
	if varied and not profile.has("accessory"):
		var slot := posmod(hash(who*121+107),12)
		sleeve = 1 if slot < (6 if keeper else 1) else 2 if slot in [6,7] else 0
	# In the cold most of them put on long sleeves, whoever is hardened does not. Whoever has
	# chosen their sleeves keeps to it.
	if profile.has("chill") and sleeve == 0 and posmod(hash(who*733+19),100) < warmth(profile.chill,72): sleeve = 1 if posmod(who,3) == 0 else 2
	return Vector4i(clampi(int(profile.get("shirt_fit",fit)),0,2),
		clampi(int(profile.get("sock_height",height)),0,2),
		clampi(int(profile.get("tuck",tucked)),0,1),
		clampi(int(profile.get("sleeves",sleeve)),0,2))

## How many of a hundred dress for it: nobody above ten degrees, `most` when it freezes.
static func warmth(degrees: float, most: int) -> int: return int(most*smoothstep(10.0,-1.0,degrees))

## Thin gloves for the cold, or not.
static func mittens(profile: Dictionary) -> bool:
	return profile.has("chill") and posmod(hash(Look.identity(profile,0)*911+5),100) < warmth(profile.chill-2.0,58)

static func outfit(build: int,close: bool,style: Vector4i) -> ArrayMesh:
	var original := Contours.mesh(Look.mesh("kit"),true,build,close)
	if style.y == 0 and style.z == 0: return original

	var key := Vector4i(build,int(close),style.y,style.z)
	if cuts.has(key): return cuts[key]
	var a := original.surface_get_arrays(0)
	var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var tags: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	for i in points.size():
		var part := roundi(tags[i].r*50.0)/5
		var p := points[i]
		if style.y != 0 and part in [3,4] and p.y > .196:

			var offset := (-.073 if style.y == 1 else .059)*smoothstep(.196,.4,p.y)
			var axis := Vector3((.211-.12*(p.y-.075))*signf(p.x),p.y,-.017)
			var shift := Vector3(-.12*offset*signf(p.x),offset,-.026*offset)
			var radial := p-axis
			var pad := smoothstep(.23,.41,p.y)

			if style.y == 2:
				shift.z -= .02*pad
				shift.x -= .011*signf(p.x)*pad

			if style.y == 1 and p.y > .395:
				bones[4*i] = 20 if p.x < 0.0 else 24
				for j in 4: weights[4*i+j] = float(j == 0)
			var gain := -.048 if style.y == 1 else -.01
			points[i] += shift+radial*gain*pad
		elif style.z > 0 and (part == 0 or part == 1) and p.y > .79 and p.y < 1.146:

			var shirt := part == 0
			var h := p.y
			var blend := (1.0-smoothstep(1.021,1.126,h)) if shirt else smoothstep(.921,1.012,h)
			if blend <= 0.0: continue
			var centre := Vector3(0,h,-.027)
			var radial := (p-centre)/Vector3(.156,1,.103)
			var radius := .57 if shirt else 1.0
			if shirt:
				radius += .46*smoothstep(.994,1.066,h)
				h = maxf(h,.938+(h-.825)*.34)
				tags[i].g *= 1.0-blend
			else:
				h = minf(h,1.022+(h-1.022)*.36)
				radius += .034*smoothstep(.982,1.008,h)
				tags[i].g *= 1.0-blend
			var target := radial.normalized()*Vector3(.156,1,.103)*radius
			points[i] = p.lerp(Vector3(target.x,h,target.z-.027),blend)

			if blend > .64:
				var seam := smoothstep(.64,.98,blend)

				var start := i*4
				var sum := weights[start]+weights[start+1]
				var first := weights[start]/sum if sum > 0.0 else 1.0
				weights[start] = first*(1.0-seam)
				weights[start+1] = (1.0-first)*(1.0-seam)
				bones[start+2] = 0
				bones[start+3] = 1
				weights[start+2] = .45*seam
				weights[start+3] = .55*seam
	a[Mesh.ARRAY_VERTEX] = points
	a[Mesh.ARRAY_COLOR] = tags
	a[Mesh.ARRAY_BONES] = bones
	a[Mesh.ARRAY_WEIGHTS] = weights
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	cuts[key] = mesh
	return mesh

const RINGS := [
	Vector3(.115,.038,.034),Vector3(.171,.058,.045),Vector3(.195,.063,.05),
	Vector3(.208,.062,.051),Vector3(.222,.059,.05),Vector3(.242,.056,.046),
	Vector3(.257,.054,.043),Vector3(.266,.054,.042),Vector3(.283,.056,.044),
	Vector3(.298,.056,.048),Vector3(.322,.058,.05),Vector3(.343,.057,.049),
	Vector3(.365,.055,.047),Vector3(.391,.052,.044),Vector3(.427,.048,.04),
	Vector3(.458,.043,.036),Vector3(.475,.045,.034),Vector3(.488,.041,.033),
	Vector3(.492,.043,.033),Vector3(.499,.035,.032),Vector3(.501,.037,.034),
	Vector3(.527,.034,.031),Vector3(.53,.034,.031),Vector3(.531,.025,.023)]

static func sleeves(layer: bool,close: bool) -> ArrayMesh:
	var key := int(layer)+2*int(close)
	if extensions.has(key): return extensions[key]
	var count := 24 if close else 12
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var tags := PackedColorArray()
	var uv := PackedVector2Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var triangles := PackedInt32Array()
	for hand in 2:
		var arm := 6+7*hand
		var elbow := Look.frame(arm+1).origin
		var upper := (elbow-Look.frame(arm).origin).normalized()
		var lower := (Look.frame(arm+2).origin-elbow).normalized()
		var width := upper.cross(lower).normalized()
		var first := points.size()
		for row in RINGS.size():
			var ring: Vector3 = RINGS[row]
			var t := ring.x
			var bend := smoothstep(.211,.32,t)
			var axis := upper.slerp(lower,bend)
			var origin := elbow+(upper if t < .266 else lower)*(t-.266)
			for col in count+1:
				var u := float(col)/count
				var normal := width.rotated(axis,u*TAU)
				var arc := axis.cross(normal)
				var r := ring.z if layer else ring.y
				var crease := sin(t*101.0+4.0*sin(u*TAU)+hand*1.4)
				var wave := sin(u*TAU*5.0+t*17.0)+.56*sin(u*TAU*8.0+t*26.0)
				var fold := 0.0 if layer else (1.0-smoothstep(.479,.5,t))
				var dir := normal*(r+(.0021*wave+.0017*crease)*fold)
				points.append(origin+dir)
				normals.append((normal+axis*(.12*crease*fold+(.8 if row >= 22 else 0.0))).normalized())
				tangents.append_array(PackedFloat32Array([arc.x,arc.y,arc.z,1.0]))
				tags.append(Color((40.0+hand)/50.0,0.0,.5+.35*crease*fold,.65+.35*smoothstep(.165,.226,t)))
				uv.append(Vector2(u,t))
				bones.append_array(PackedInt32Array([arm,arm+1,0,0]))
				weights.append_array(PackedFloat32Array([1.0-bend,bend,0.0,0.0]))
				if row == 0 or col == 0: continue
				var i := first+row*(count+1)+col
				var last := i-count-1
				triangles.append_array(PackedInt32Array([last-1,i-1,i,last-1,i,last]))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = points
	a[Mesh.ARRAY_NORMAL] = normals
	a[Mesh.ARRAY_TANGENT] = tangents
	a[Mesh.ARRAY_COLOR] = tags
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv
	a[Mesh.ARRAY_BONES] = bones
	a[Mesh.ARRAY_WEIGHTS] = weights
	a[Mesh.ARRAY_INDEX] = triangles
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	extensions[key] = mesh
	return mesh
