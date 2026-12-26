extends RefCounted

# Recorded movement for the footballers. tools/bake_motion.py converts the clips
# and docs/DATA_SOURCES.md lists where they come from. A frame holds the place of
# the hips and thirteen joint rotations in the order athlete.gd makes its pivots:
# hips, chest, head, then thigh, shin, foot, upper arm and forearm per side.
const PATH := "res://art/athlete/motion.res"
const JOINTS := 13
const SWAP := [0,1,2,8,9,10,11,12,3,4,5,6,7]
# Speed in metres per second at which each gait looks right.
const GAITS := [["walk",1.2],["jog",2.6],["sprint",7.6]]

static var clips := {}

static func clip(key: String) -> Dictionary:
	if clips.is_empty():
		var stored: Dictionary = load(PATH).get_meta("clips")
		for name in stored:
			var source: Dictionary = stored[name]
			var turns: Array[Quaternion] = []
			turns.resize(source.turns.size())
			for i in turns.size():
				var v: Vector4 = source.turns[i]
				turns[i] = Quaternion(v.x,v.y,v.z,v.w)
			clips[name] = {"count":source.count,"hips":source.hips,"turns":turns,"leg":source.leg,"span":source.span,"stands":source.get("stands",PackedByteArray()),"mean":_mean(turns)}
	return clips[key]

# The middle of a movement, joint by joint. Personal styles swing around it.
static func _mean(turns: Array[Quaternion]) -> Array[Quaternion]:
	var out: Array[Quaternion] = []
	for j in JOINTS:
		var sum := Quaternion(0,0,0,0)
		for i in range(j,turns.size(),JOINTS):
			sum = sum+(turns[i] if turns[i].dot(turns[j]) >= 0 else -turns[i])
		out.append(sum.normalized())
	return out

# Writes the pose at frame `at` into `out` and returns the place of the hips.
# A flipped pose swaps left and right.
static func sample(source: Dictionary, at: float, loop: bool, flip: bool, out: Array[Quaternion]) -> Vector3:
	var count: int = source.count
	var a := int(at)
	var f := at-a
	if loop: a %= count
	else: a = mini(a,count-1)
	var b := (a+1)%count if loop else mini(a+1,count-1)
	var turns: Array[Quaternion] = source.turns
	var first := a*JOINTS
	var second := b*JOINTS
	var hips: Vector3 = source.hips[a].lerp(source.hips[b],f)
	if flip:
		hips.x = -hips.x
		for i in JOINTS:
			var from: int = SWAP[i]
			var q := turns[first+from].slerp(turns[second+from],f)
			out[i] = Quaternion(q.x,-q.y,-q.z,q.w)
	else:
		for i in JOINTS:
			out[i] = turns[first+i].slerp(turns[second+i],f)
	return hips

# Sideways and backward steps by the angle between facing and moving, in steps of
# 45 degrees. All of them go to the right. The left is their mirror image.
const ROUND := ["","slant","side","backslant","back"]

# The two gaits around a speed: [slower, faster, share of the faster, metres per cycle].
static func gaits(speed: float) -> Array:
	for i in range(1,GAITS.size()):
		if speed < GAITS[i][1] or i == GAITS.size()-1:
			var share := clampf((speed-GAITS[i-1][1])/(GAITS[i][1]-GAITS[i-1][1]),0,1)
			var slow := clip(GAITS[i-1][0])
			var fast := clip(GAITS[i][0])
			return [slow,fast,share,lerpf(slow.span,fast.span,share)]
	return []
