extends SceneTree

# Every option in the player creator, saving, reloading and what older builds read.
const Look = preload("res://world/athlete_look.gd")
var a

func _initialize():
	call_deferred("run")

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	var c = a.career
	c.begin("player",3,1,false)
	var career_looks = c.get_script().LOOKS
	a.profile(true)
	var make = a.creator
	# Lists in the creator, the model and the save check describe the same choices.
	assert(Look.STYLES.size()==career_looks.cut and make.OLD_HAIR.size()==Look.STYLES.size())
	assert(Look.WHISKERS.size()==career_looks.beard and make.OLD_FACE.size()==Look.WHISKERS.size())
	assert(Look.HAIR_COLOURS.size()==career_looks.hair_colour and Look.HAIR_NAMES.size()==career_looks.hair_colour)
	assert(Look.SHADES.size()==career_looks.shade and Look.BOOT_COLOURS.size()==career_looks.boot_tone)
	assert(make.SLIDERS.size()==c.get_script().LOOK_SLIDERS)
	var count := 0
	for tab in make.TABS.size():
		make.draw(tab)
		assert(a.page=="profile" and a.first.has_focus())
		for id in make.rows.keys():
			if id=="area": continue
			if id.begins_with("pull"):
				make.step(id,-3)
				assert(is_equal_approx(make.pulls[int(id.trim_prefix("pull"))],-.3))
				count += 1
				continue
			var total: int = make.options(id).size()
			for n in mini(total,30):
				make.step(id)
				var who = make.preview.model
				assert(who.head.global_transform.is_finite())
				count += 1
	for area in make.AREAS.size():
		make.value.area = area
		make.draw(1)
		for id in make.rows.keys().slice(1):
			for way in [12,-24,12]: make.step(id,way)
			count += 3
	print("Creator: ",count," changes drawn without an error")

	# Every age starts within the range of its age group, and older means better.
	var Dev = make.Development
	var middle := []
	for years in range(16,37):
		make.value.age = years-16
		var sum := 0.0
		var seen := {}
		for n in 60:
			make.step("roll")
			var span: Array = Dev.AGES[years-16]
			assert(make.overall>=span[0] and make.overall<=span[1])
			seen[make.overall] = true
			sum += make.overall
		assert(seen.size()>=4)
		middle.append(sum/60)
		assert(Dev.promise(years,make.overall)>=make.overall)
	print("Average start at 16, 20, 25, 30: ",[middle[0],middle[4],middle[9],middle[14]])
	assert(middle[0]<middle[4]-2 and middle[4]<middle[9]-2 and middle[9]<middle[14])
	make.value.age = 29-16
	make.step("roll")
	var opening: int = make.overall

	# Any number can be typed. Letters and zero are ignored.
	for entry in [["7",7],["99",99],["x4",4],["0",4],["",4],["58",58]]:
		make.number_field.text = entry[0]
		make.number_field.text_changed.emit(entry[0])
		assert(make.details().shirt==entry[1])
	assert(make.preview.model.number_text=="58")
	make.name_field.text = "Junior Kasende Mbala Ilunga"
	make.value.merge({"shade":7,"look":9,"cut":15,"hair_colour":9,"tips":5,"beard":9,"beard_colour":8,"eyes":3,"brows":4,"lines":2,
		"freckles":1,"recede":1,"headband":3,"boot_tone":14,"boot_accent":3,"print_name":1,"height_cm":46,"weight_kg":50,"physique":4,"position":1,"nation":make.nations().find("DR Congo")},true)
	for i in 25: make.pulls[i] = snappedf(sin(i*1.7),.1)
	var wanted: Dictionary = make.details()
	make.save()
	assert(a.page=="hub")
	for i in 2: c.simulate()
	assert(c.resume("player"))
	var p: Dictionary = c.squad()[9]
	assert(p.age==29 and p.stage==2 and absf(c.skill-opening)<1.5 and not a.Academy.active(c))
	assert(p.name=="Junior Kasende Mbala Ilu" and p.shirt==58 and p.nation=="DR Congo")
	for key in wanted: assert(p[key]==wanted[key],key)
	assert(p.height_cm==206 and p.weight_kg==105 and p.physique==4)
	# Builds that only know the first four choices still find valid ones.
	assert(p.skin in range(4) and p.hair in range(4) and p.boots in range(4) and p.face in range(4) and p.accessory in range(4))
	# Portraits are cached by everything that shapes the face.
	var Faces = preload("res://ui/faces.gd")
	var key: String = Faces.key_for(p,{})
	var other: Dictionary = p.duplicate(true)
	other.pulls[3] = .9
	assert(key!="" and Faces.key_for(other,{})!=key)
	# The number and the face reach the pitch.
	c.trust = 95
	a.start_game("player",false)
	var pro = a.game.players[9]
	assert(pro.number_text=="58" and pro.look.shade==7 and pro.beard!=null and pro.head.has_node("Headband") and pro.strands.size()>0 and pro.head.has_node("Hair"))
	assert(pro.face.mesh!=Look.mesh("head9"))
	a.leave()
	# Editing later keeps what was chosen and locks the career facts.
	a.profile()
	assert(make.value.cut==15 and make.value.physique==4 and make.value.shirt==57 and make.shown("beard")=="Long beard")
	make.draw(5)
	assert(make.rows.position.disabled and make.rows.nation.disabled)
	make.draw(0)
	make.randomise()
	make.leave()
	assert(c.squad()[9].shirt==58)

	# Damaged values fall back instead of blocking the save.
	p = c.squad()[9]
	p.cut = 99
	p.brows = 7.0
	p.pulls = [1,2,3]
	p.shirt = 400
	c._save()
	assert(c.resume("player"))
	p = c.squad()[9]
	assert(not p.has("cut") and not p.has("brows") and not p.has("pulls") and not p.has("shirt") and p.beard==9)

	# A slider has to answer quickly enough to drag.
	a.profile()
	make.value.beard = 8
	var start := Time.get_ticks_usec()
	for i in 10: make.step("pull9")
	print("Face slider with a full beard: %.0f ms a step"%((Time.get_ticks_usec()-start)/10000.0))
	print("Options, typed numbers, saving, older fields, damaged values and the match model passed")
	quit()
