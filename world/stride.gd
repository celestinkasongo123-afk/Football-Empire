extends RefCounted
## How footballers move their legs. tools/bake_matching.py stores real movement here:
## runs, starts, stops, turns and steps to the side and back. Every row of the table
## says where a moment leads over the next 0.6 seconds and what the feet are doing.
## Several times a second a player looks up the row that suits their own path and pose
## best and goes on from there (see _matched() in athlete.gd).

const PATH := "res://art/athlete/stride.bin"
const FPS := 30.0
const SWAP := [0,1,2,8,9,10,11,12,3,4,5,6,7]
const JOINTS := 13

static var rows := 0
static var turns := PackedVector4Array()	# frames x joints
static var hips := PackedVector4Array()	# place of the hips, and the speed over the ground
static var stands := PackedByteArray()	# 1 left foot down, 2 right foot down
static var ends := PackedInt32Array()	# last frame of the recording a frame belongs to
static var wraps := PackedInt32Array()	# what comes after it: its first frame when it repeats
static var frames := PackedInt32Array()	# row -> frame
static var follow := PackedInt32Array()	# row -> row one frame later, or -1
static var flags := PackedByteArray()	# 1 mirrored, 2 and 4 whose movement, 8.. speed in fifths
static var full := PackedVector4Array()	# three for each row
static var pose := PackedVector4Array()	# the share of feet and hips in them
static var centres := PackedVector4Array()
static var firsts := PackedInt32Array()
static var lead: Array[Projection] = []	# from the path ahead to the table
static var base := PackedVector4Array()
static var standing := -1	# a row of somebody who stands still

static func load_library() -> void:
	if rows > 0: return
	var file := FileAccess.open(PATH,FileAccess.READ)
	var size := file.get_32()
	var data := file.get_buffer(file.get_length()-4).decompress(size,FileAccess.COMPRESSION_DEFLATE)
	var count := data.decode_u32(0)
	var table := data.decode_u32(4)
	var groups := data.decode_u32(8)
	var clips := data.decode_u32(12)
	var reach := data.decode_float(16)
	var at := 20
	# The table is stored from 0 to 1. Everything else is brought to that measure.
	var numbers := data.slice(at,at+12*12*4).to_float32_array()
	at += 12*12*4
	for a in 3:
		for b in 3:
			var p := Projection()
			for column in 4:
				p[column] = Vector4(numbers[(a*4)*12+b*4+column],numbers[(a*4+1)*12+b*4+column],numbers[(a*4+2)*12+b*4+column],numbers[(a*4+3)*12+b*4+column])*(.5/reach)
			lead.append(p)
	base = data.slice(at,at+48).to_vector4_array()
	for i in 3: base[i] = base[i]*(.5/reach)
	at += 48
	centres = data.slice(at,at+groups*48).to_vector4_array()
	for i in centres.size(): centres[i] = centres[i]*(.5/reach)+Vector4(.5,.5,.5,.5)
	at += groups*48
	firsts.resize(groups+1)
	for i in groups: firsts[i+1] = firsts[i]+data.decode_u16(at+i*2)
	at += groups*2
	ends.resize(count)
	wraps.resize(count)
	for i in clips:
		var start := data.decode_u16(at)
		var length := data.decode_u16(at+2)
		var again := data.decode_u16(at+4)
		for k in length:
			ends[start+k] = start+length-1
			wraps[start+k] = start if again else start+length-1
		at += 8
	turns = _floats(data,at,JOINTS,count,Image.FORMAT_RGBAH)
	at += count*JOINTS*8
	hips = _floats(data,at,1,count,Image.FORMAT_RGBAH)
	at += count*8
	stands = data.slice(at,at+count)
	at += count
	frames = data.slice(at,at+table*4).to_int32_array()
	at += table*4
	follow = data.slice(at,at+table*4).to_int32_array()
	at += table*4
	flags = data.slice(at,at+table)
	at += table
	full = _floats(data,at,3,table,Image.FORMAT_RGBA8)
	at += table*12
	pose = _floats(data,at,3,table,Image.FORMAT_RGBA8)
	for i in pose.size(): pose[i] -= Vector4(.5,.5,.5,.5)
	rows = table
	var ahead := Vector4(0,0,0,-1)
	standing = find(PackedVector4Array([ahead,ahead,ahead]),-1,Vector4.ZERO,1.0)

## Pictures turn into numbers faster than loops do.
static func _floats(data: PackedByteArray, at: int, wide: int, tall: int, format: int) -> PackedVector4Array:
	var out := PackedVector4Array()
	var bytes := wide*(8 if format == Image.FORMAT_RGBAH else 4)
	var done := 0
	while done < tall:
		var part := mini(tall-done,16000)
		var image := Image.create_from_data(wide,part,false,format,data.slice(at+done*bytes,at+(done+part)*bytes))
		image.convert(Image.FORMAT_RGBAF)
		out.append_array(image.get_data().to_vector4_array())
		done += part
	return out

## The row that suits best. `ahead` is the path in 0.2, 0.4 and 0.6 seconds: place to the
## side and back, direction to the side and back. `now` is the row that is playing, or -1.
static func find(ahead: PackedVector4Array, now: int, taste: Vector4, keep: float) -> int:
	var a := base[0]+lead[0]*ahead[0]+lead[1]*ahead[1]+lead[2]*ahead[2]+Vector4(.5,.5,.5,.5)
	var b := base[1]+lead[3]*ahead[0]+lead[4]*ahead[1]+lead[5]*ahead[2]+Vector4(.5,.5,.5,.5)+taste
	var c := base[2]+lead[6]*ahead[0]+lead[7]*ahead[1]+lead[8]*ahead[2]+Vector4(.5,.5,.5,.5)
	var pick := -1
	var best := INF
	if now >= 0:
		a += pose[now*3]
		b += pose[now*3+1]
		c += pose[now*3+2]
		if follow[now] >= 0:
			# Going on is worth something: every change costs a little smoothness.
			pick = now
			best = (a.distance_squared_to(full[now*3])+b.distance_squared_to(full[now*3+1])+c.distance_squared_to(full[now*3+2]))*keep
	var one := 0
	var two := 0
	var three := 0
	var first := INF
	var second := INF
	var third := INF
	var k := 0
	for g in firsts.size()-1:
		var d := a.distance_squared_to(centres[k])+b.distance_squared_to(centres[k+1])+c.distance_squared_to(centres[k+2])
		k += 3
		if d < third:
			if d < second:
				third = second
				three = two
				if d < first:
					second = first
					two = one
					first = d
					one = g
				else:
					second = d
					two = g
			else:
				third = d
				three = g
	for g in [one,two,three]:
		k = firsts[g]*3
		for i in range(firsts[g],firsts[g+1]):
			var d := a.distance_squared_to(full[k])+b.distance_squared_to(full[k+1])+c.distance_squared_to(full[k+2])
			k += 3
			if d < best and follow[i] >= 0:
				best = d
				pick = i
	return pick
