extends SceneTree
# What came from ChatGPT's 0.42 to 0.46: boots, tape, fits, sleeves, socks, running styles, reactions, rain, the armband, replays and what of it a career keeps.
const Athlete = preload("res://world/athlete.gd")
const Actor = preload("res://world/actor.gd")
const Look = preload("res://world/athlete_look.gd")
const Tailoring = preload("res://world/tailoring.gd")
const RunningForm = preload("res://world/running_form.gd")
const Contact = preload("res://world/boot_contact.gd")
const Career = preload("res://career/career.gd")
const U = preload("res://career/universe.gd")
const KIT := {"shirt":Color("c8102e"),"trim":Color.WHITE,"shorts":Color.WHITE,"socks":Color("c8102e"),"style":0,"design":0}

func _initialize(): call_deferred("run")

func player(more := {}, cinematic := true, keeper := false):
	var p = Athlete.new()
	root.add_child(p)
	p.cinematic = cinematic
	p.setup(0,10,0,4,0,{"id":77,"name":"Test Player","number":10,"age":25,"position":"ST","height_cm":182,"weight_kg":77,"kit":KIT}.merged(more,true),keeper)
	return p

func run():
	_choices()
	_running()
	_reactions()
	_captain()
	_clothes()
	_career()
	await _creator()
	print("Fittings: every choice, running styles, feet, reactions, rain, armband, everyday clothes, saves and the creator passed")
	quit()

## Every choice changes something and none of them breaks the model.
func _choices():
	var shapes := {}
	for fit in 3: for tuck in 2: for sleeves in 3: for socks in 3:
		var profile := {"shirt_fit":fit,"tuck":tuck,"sleeves":sleeves,"sock_height":socks}
		assert(Tailoring.settings(profile,false)==Vector4i(fit,socks,tuck,sleeves))
		for close in [false,true]:
			var mesh := Tailoring.outfit(2,close,Vector4i(fit,socks,tuck,sleeves))
			var a := mesh.surface_get_arrays(0)
			var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			assert(points.size()>500 and a[Mesh.ARRAY_NORMAL].size()==points.size() and a[Mesh.ARRAY_BONES].size()==points.size()*4)
			var box := mesh.get_aabb()
			assert(box.position.is_finite() and box.size.y>1.0 and box.size.y<2.1 and box.size.x<1.6,str(box))
			if not close: shapes[hash(points)] = true
	assert(shapes.size()==6,"Socks and hem change the shape: "+str(shapes.size()))
	for long in [false,true]: for close in [false,true]: assert(Tailoring.sleeves(long,close).get_surface_count()>0)
	# Without a choice everybody gets one, always the same.
	var seen := {}
	for id in 60:
		var who := {"id":1000+id*13}
		assert(Tailoring.settings(who,false)==Tailoring.settings(who.duplicate(),false) and Look.boot_style(who,0)==Look.boot_style(who,0) and RunningForm.resolve(who,0)==RunningForm.resolve(who,0))
		seen["%d %d %d"%[Look.boot_style(who,0),RunningForm.resolve(who,0),Tailoring.settings(who,false).w]] = true
	assert(seen.size()>=12)
	for style in Look.BOOT_STYLES.size(): for tape in Look.ANKLE_TAPE.size():
		var p = player({"boot_style":style,"ankle_tape":tape,"boot_tone":7,"boot_accent":2})
		assert(int(p.outfit.material_override.get_shader_parameter("boot_style"))==style and int(p.outfit.material_override.get_shader_parameter("ankle_tape"))==tape)
		p.free()
	# Damaged values fall back.
	assert(Tailoring.settings({"shirt_fit":99,"sock_height":-4,"tuck":7,"sleeves":12},false)==Vector4i(2,0,1,2) and Look.boot_style({"boot_style":44},0)==3)

## Five ways to run, with both feet above the ground.
func _running():
	var arms := []
	for style in RunningForm.NAMES.size():
		var p = player({"run_style":style},false)
		p.direction = Vector2(0,-1)
		var sum := Vector3.ZERO
		var low := 9.0
		for i in 90:
			p.position.z -= 7.0/60.0
			p.animate(7.0,1/60.0,false)
			if i<30: continue
			sum += p.torso.basis.get_euler().abs()+p.shoulders[0].basis.get_euler().abs()
			for foot in p.feet: low = minf(low,foot.global_position.y)
		assert(sum.is_finite() and low>Contact.STUD*.55 and low<.35,"%s: %.3f"%[RunningForm.NAMES[style],low])
		arms.append(sum)
		p.free()
	for a in arms.size(): for b in a: assert(arms[a].distance_to(arms[b])>.2,"%s runs like %s"%[RunningForm.NAMES[a],RunningForm.NAMES[b]])

func _reactions():
	var p = player({},false)
	for i in 240:
		p.response.rain = true
		p.animate(7.5,1/30.0,false)
	var wet: Vector4 = p.response.wear
	assert(wet.x>.1 and wet.y>.9,"Warm and wet: "+str(wet))
	p.response.rain = false
	for i in 900: p.animate(0.0,1/30.0,false)
	assert(p.response.wear.y<.1 and p.response.wear.x<wet.x)
	p.free()
	var faces := {}
	for event in ["","celebrate","disappointed","argue","call","relief"]:
		var q = player()
		q.response.sample = event
		for i in 30: q.animate(0,1/30.0,false)
		faces[event] = q.response.reaction
		assert(q.response.reaction.is_finite())
		q.free()
	assert(faces.disappointed.distance_to(faces.celebrate)>.3 and faces.argue.distance_to(faces[""])>.3)

## The captain's letter is part of the sleeve and is taken off again.
func _captain():
	var p = player({},false)
	p.armband()
	assert(p.outfit.material_override.get_shader_parameter("captain")==true)
	p.release_band()
	assert(p.outfit.material_override.get_shader_parameter("captain")==false and p.band==null)
	p.free()

## People in scenes wear their own clothes, whatever a footballer has chosen for the kit.
func _clothes():
	var p = Actor.new()
	root.add_child(p)
	p.cinematic = true
	p.setup(0,0,0,4,0,{"id":81,"name":"","number":0,"age":30,"position":"","tuck":1,"sleeves":1,"sock_height":2,"kit":KIT,"civil":{"legs":Color("2b3346"),"shoes":1}},false)
	assert(p.tailoring==Vector4i.ZERO and p.extensions==null and p.find_child("Civil_suit",true,false)!=null)
	p.play("listen","talk")
	p.eyes = Vector3(1,1.6,-2)
	for i in 40: p.act(.05)
	assert(p.head.global_position.y>1.2 and absf(p.nod)<.8)
	p.free()

## A career keeps the choices, and older saves without them open as before.
func _career():
	var c = Career.new()
	c.use_new_slot("player")
	c.begin("player",U.ids.find("en.1"),9,false)
	c.set_origin(2,"Right","England","ST",22,80)
	var choice := {"run_style":3,"boot_style":2,"ankle_tape":4,"shirt_fit":1,"sock_height":2,"tuck":1,"sleeves":2,"wrist":1}
	c.squad()[9].merge(choice,true)
	c._save()
	assert(c.resume("player"))
	for key in choice: assert(int(c.squad()[9].get(key,-1))==choice[key],key)
	c.squad()[9].merge({"run_style":77,"tuck":-3},true)
	c._save()
	assert(c.resume("player") and not c.squad()[9].has("run_style") and not c.squad()[9].has("tuck"))

func _creator():
	var a = load("res://main.tscn").instantiate()
	root.add_child(a)
	await process_frame
	a.career.begin("player",U.ids.find("en.1"),9,false)
	a.career.set_origin(2,"Right","England","ST",22,80)
	a.profile()
	var make = a.creator
	assert(make.TABS.size()==7 and make.TABS[5][0]=="BOOTS")
	for tab in make.TABS.size():
		make.draw(tab)
		await process_frame
		for id in make.TABS[tab][1]:
			if not make.rows.has(id) or make.rows[id].disabled: continue
			make.step(id,1)
			make.step(id,-1)
	make.draw(5)
	make.value.merge({"boot_style":3,"ankle_tape":2},true)
	make.draw(4)
	make.value.merge({"tuck":1,"sleeves":2,"sock_height":1},true)
	make.leave() if make.has_method("leave") and false else null
	a.queue_free()
	await process_frame
