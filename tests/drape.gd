extends SceneTree
# Cloth and hair that have weight, and hairstyles that stay out of the face.
const Athlete := preload("res://world/athlete.gd")
const Look := preload("res://world/athlete_look.gd")
const Groom := preload("res://world/groom.gd")
const Drape := preload("res://world/drape.gd")
const DT := 1.0/60.0
var p: Athlete

func _initialize(): call_deferred("run")

## Runs along -z at this speed for some frames.
func go(speed: float, frames: int) -> void:
	for n in frames:
		p.position += Vector3(0,0,-speed*DT)
		p.animate(speed,DT,false)

func fresh(cut := 6) -> void:
	if p: p.free()
	p = Athlete.new()
	root.add_child(p)
	p.setup(0,7,1,cut,0,{"cut":cut,"name":"P"},false)
	Drape.wind = Vector3.ZERO

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	await process_frame
	_cloth()
	_hair()
	_memory()
	_styles()
	print("Drape: cloth that lags and overtakes, wind, rest, hair that hangs down, replays, and every style out of the eyes passed")
	quit()

func _cloth():
	fresh()
	go(0.0,40)
	assert(p.drape.shown[0].length() < .004,"At rest it hangs straight")
	# Setting off: the tail stays behind, which is +z for somebody who faces -z.
	var far := 0.0
	for n in 30:
		go(minf(8.0,n*.45),1)
		far = maxf(far,p.drape.shown[0].z)
	assert(far > .018,"%.3f"%far)
	go(8.0,70)
	var steady: float = p.drape.shown[0].z
	assert(steady > .008 and p.drape.live > .3,"%.3f %.2f"%[steady,p.drape.live])
	# Stopping: it runs on.
	var ahead := 0.0
	for n in 20:
		go(0.0,1)
		ahead = minf(ahead,p.drape.shown[0].z)
	assert(ahead < -.015,"%.3f"%ahead)
	go(0.0,150)
	assert(p.drape.shown[0].length() < .006)
	# Both trouser legs and sleeves have their own. None goes further than it may.
	var spread := 0.0
	for n in 90:
		go(7.0,1)
		spread = maxf(spread,p.drape.shown[1].distance_to(p.drape.shown[2]))
		for k in 5: assert(p.drape.shown[k].is_finite() and p.drape.shown[k].length() <= Drape.HANG[k][4]*1.25)
	assert(spread > .006,"%.3f"%spread)
	# Wind from the left pushes to the right.
	go(0.0,150)
	Drape.wind = Vector3(6,0,0)
	go(0.0,80)
	assert(p.drape.shown[0].x > .008,"%s"%p.drape.shown[0])
	Drape.wind = Vector3.ZERO
	# Put somewhere else, nothing flies.
	p.position += Vector3(30,0,10)
	go(0.0,2)	# far from the lens cloth is looked after every other frame
	assert(p.drape.shown[0].length() < .001)
	var sent: PackedVector3Array = p.outfit.material_override.get_shader_parameter("hang_by")
	assert(sent.size() == 5)

func _hair():
	for n in Look.STYLES.size():
		var style: Dictionary = Look.STYLES[n]
		var loose: float = style.get("loose",0.0)
		assert(loose >= 0.0 and loose <= 1.6)
	# Long hair swings further than short hair, and comes back to rest.
	var most := []
	for cut in [6,5]:
		fresh(cut)
		go(0.0,60)
		var far := 0.0
		for n in 40:
			go(minf(8.0,n*.5),1)
			far = maxf(far,p.hair_sway.z)
		most.append(far)
		go(0.0,240)
		assert(p.trail.length() < .006,"%s %.3f"%[Look.STYLES[cut].name,p.trail.length()])
	assert(most[0] > most[1]*1.6 and most[1] > .004,str(most))
	# With the head on the side hair still hangs down.
	fresh(6)
	go(0.0,60)
	p.head.rotation.z = .7
	p.follow()
	for n in 90: p._trail_hair(DT)
	var down: Vector3 = p.head.global_basis.orthonormalized()*p.hair_sway
	assert(absf(p.hair_sway.x) > .02 and down.y < .03,"%s"%p.hair_sway)

func _memory():
	fresh()
	go(8.0,25)
	var frame := PackedVector4Array()
	p.record_detail(frame)
	assert(frame.size() == p.FRAME)
	var was: PackedVector3Array = p.drape.shown.duplicate()
	var hair: Vector3 = p.hair_sway
	go(0.0,120)
	p.show_detail(frame[0],frame[1],frame[2],frame[3],frame[4],frame[5],[frame[6],frame[7],frame[8],frame[9]])
	for k in 5: assert(was[k].is_equal_approx(p.drape.shown[k]),"%d"%k)
	assert(hair.is_equal_approx(p.hair_sway))

## A point of a strand as the shader reads it.
func _spot(data: PackedByteArray, count: int, strip: int, row: int) -> Vector3:
	var a := (2*row*count+strip)*4
	var b := ((2*row+1)*count+strip)*4
	return (Vector3(data[a]*256+data[a+1],data[a+2]*256+data[a+3],data[b]*256+data[b+1])/65535.0-Vector3.ONE*.5)*.56

func _styles():
	for style: Dictionary in Look.STYLES:
		if not style.has("groom"): continue
		assert(Groom.has(style.groom),style.groom)
		var eyes := 0
		var all := 0
		var longest := 0.0
		for part: Dictionary in Groom.parts[style.groom]:
			var data: PackedByteArray = part.points.get_image().get_data()
			for strip in range(0,part.count,3):
				var root_ := _spot(data,part.count,strip,0)
				assert(root_.length() < .26,style.name)
				all += 1
				var covers := false
				for row in part.steps:
					var at := _spot(data,part.count,strip,row)
					longest = maxf(longest,at.distance_to(root_))
					# Eyes are about 6 cm below the hairline and 3 cm from the middle.
					if at.z < -.072 and absf(at.x) < .050 and at.y < .052 and at.y > .0: covers = true
				eyes += int(covers)
		assert(all > 3,style.name)
		assert(eyes <= all*.004,"%s: %d of %d strands over the eyes"%[style.name,eyes,all])
		if style.name in ["Long","Long waves","Dreadlocks"]: assert(longest > .12,style.name)
