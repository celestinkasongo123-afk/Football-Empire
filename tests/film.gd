extends SceneTree
# Film sets, actors, the camera and every scene of the storylines about people, football, secrets and goodbyes, from the first shot to the last.
const Career = preload("res://career/career.gd")
const Saga = preload("res://career/saga.gd")
const Scenes = preload("res://career/scenes.gd")
const Cast = preload("res://world/cast.gd")
const Stage = preload("res://world/stage.gd")
const Actor = preload("res://world/actor.gd")
const FilmSet = preload("res://world/film_set.gd")
const U = preload("res://career/universe.gd")
const ROOMS := ["dressing","office","kitchen","living","flat","tunnel","bus","gym","physio","barber","podcast","studio","press","hotel","board","hospital","restaurant","shoot","kitroom","museum","classroom","video","lounge","airport"]
const KIT := {"shirt":Color("c8102e"),"trim":Color.WHITE,"shorts":Color.WHITE,"socks":Color("c8102e"),"style":0,"design":0}

func _initialize(): call_deferred("run")

func begin(mode := "player"):
	var c = Career.new()
	c.use_new_slot(mode)
	c.begin(mode,U.ids.find("en.1"),9,false)
	if mode=="player":
		c.set_origin(2,"Right","England","ST",24,80)
		c.squad()[9].name = "Marlon Reed"
	else: c.manager_name = "Alex Morgan"
	c.trust = 60
	c.earnings = 90000
	c.Legacy.ready(c)
	return c

func run():
	var c = begin()
	await _places(c)
	_people(c)
	_camera(c)
	await _play(c,Saga.plans.keys().filter(func(k): return k.get_slice(" ",0) not in ["day","match","manager","feat"] and (Saga._arc(k.get_slice(" ",0)).has("weight") or Saga._arc(k.get_slice(" ",0)).get("slow",false))),100)
	print("Film: sets, places outside, actors, camera and every scene of the new storylines passed")
	quit()

## Every place has its furniture, its seats, a light and room for the camera.
func _places(c) -> void:
	Saga._load()
	var slow := 0
	var seats := {}
	for place in ROOMS+FilmSet.OUTDOORS.keys():
		var t := Time.get_ticks_msec()
		var home := FilmSet.new()
		root.add_child(home)
		home.build(place,Color("c8102e"),Color.WHITE)
		slow = maxi(slow,Time.get_ticks_msec()-t)
		assert(home.get_child_count()>0 and (home.marks.has("you") or home.marks.has("a")) and home.size.size.length()>3,place)
		seats[place] = home.marks
		for key in home.marks:
			var m: Array = home.marks[key]
			assert(m.size()==5 and absf(m[0])<13 and absf(m[2])<13,place+" "+key)
		var faces := 0
		for node in home.find_children("*","MeshInstance3D",true,false): faces += node.mesh.get_faces().size()/3 if node.mesh else 0
		assert(faces in range(100,90000),place+" "+str(faces))
		home.free()
	await process_frame
	assert(slow<4000,str(slow))
	# Whoever a script puts somewhere finds a place there.
	for key in Saga.plans: for shot in Saga.plans[key].get("show",[]):
		if not shot.has("cast"): continue
		var where: String = shot.at.get_slice("/",0)
		var marks: Dictionary = seats[where]
		for word in shot.cast.split(" ",false): if "@" in word: assert(marks.has(word.get_slice("@",1)),key+": no "+word+" in "+where)

## Everybody can be dressed for every place, moves, and keeps their feet on the ground.
func _people(c) -> void:
	for id in Cast.PEOPLE.keys()+["you","family"]:
		var look := Cast.dress(c,id,"kitchen",KIT)
		assert(look.frame>.6 and look.size>.5 and look.size<=1.1 and look.profile.has("skin"),id)
		assert(Cast.name_of(c,id)!="",id)
	for relative in Cast.FAMILY: assert(Cast.VOICES.has(Cast.FAMILY[relative][0]),relative)
	var stage := Stage.new()
	root.add_child(stage)
	stage.open(c,{"at":"kitchen","cast":"you family milo"},KIT,[Color("c8102e"),Color.WHITE])
	assert(stage.people.size()==3)
	for mood in Stage.MOODS:
		stage.line({"who":"family","do":mood,"line":"x"},3.0)
		for k in 12: stage.tick(.09,k*.09,3.0)
		for id in stage.people:
			var p = stage.people[id]
			assert(p.head.global_position.is_finite() and p.head.global_position.y>.55 and p.head.global_position.y<2.1,mood+" "+id+" "+str(p.head.global_position))
			assert(absf(p.head_yaw)<1.3 and absf(p.nod)<.8,mood)
	# The lips follow the voice, and only of whoever speaks.
	stage.line({"who":"milo","do":"calm","line":"x"},3.0)
	stage.level = .9
	for k in 10: stage.tick(.05,k*.05,3.0)
	assert(stage.people.milo.shout>.2 and stage.people.family.shout<.05,str([stage.people.milo.shout,stage.people.family.shout]))
	stage.free()
	_calm(c)
	# Two people do something together.
	for act in Stage.PAIRS:
		var two := Stage.new()
		root.add_child(two)
		two.open(c,{"at":"office/up","cast":"you coach"},KIT,[Color("c8102e"),Color.WHITE])
		two.line({"act":act+" you coach"},2.6)
		for k in 20: two.tick(.09,k*.09,2.6)
		assert(two.people.you.position.is_equal_approx(two.people.coach.position),act)
		assert(two.eye("you").distance_to(two.eye("coach")) in [two.eye("you").distance_to(two.eye("coach"))] and two.eye("you").distance_to(two.eye("coach"))<1.6,act)
		two.free()

## Nobody trembles, slides across the floor or crosses their legs all the time.
func _calm(c) -> void:
	for place in ["office/up","kitchen","dressing"]:
		var stage := Stage.new()
		root.add_child(stage)
		stage.open(c,{"at":place,"cast":"you coach mate","extras":false},KIT,[Color("c8102e"),Color.WHITE])
		for mood in ["angry","lively","sad","","laugh"]:
			stage.line({"who":"coach","do":mood,"line":"x"},4.0)
			var feet := {}
			var hands := {}
			var facing := {}
			for k in 120:
				stage.level = absf(sin(k*.9))
				stage.tick(1/30.0,k/30.0,4.0)
				for id in stage.people:
					var p = stage.people[id]
					for i in 2:
						var foot: Vector3 = p.feet[i].global_position
						var hand: Vector3 = p.elbows[i].global_transform*Vector3(0,-.30,0)
						if feet.has([id,i]):
							assert(foot.distance_to(feet[[id,i]])*30 < (.02 if p.seat < 0 else .55),"%s %s: feet of %s move"%[place,mood,id])
							assert(hand.distance_to(hands[[id,i]])*30 < 3.2,"%s %s: hands of %s race"%[place,mood,id])
						feet[[id,i]] = foot
						hands[[id,i]] = hand
					if p.seat < 0:
						# Whoever talks to somebody stays turned towards them.
						assert(absf(p.pelvis.basis.get_euler().y) < .16 and absf(p.pelvis.position.x) < .08 and absf(p.pelvis.position.z) < .08,mood)
		if place == "kitchen": assert(stage.people.you.table and stage.people.you.lower.clip not in Actor.HIGH_KNEES)
		if place == "dressing": assert(not stage.people.you.table)
		stage.free()

## The camera stays inside, sees the face it wants to see and does not jump over the line.
func _camera(c) -> void:
	var hidden := []
	var shots := 0
	for place in ROOMS:
		var look := FilmSet.new()
		look.build(place,Color.RED,Color.WHITE)
		var marks: Dictionary = look.marks
		look.free()
		var cast := "you coach@a" if marks.has("you") and marks.has("a") else "coach@a" if marks.has("a") else "you"
		if marks.has("b"): cast += " mate@b"
		var stage := Stage.new()
		root.add_child(stage)
		stage.open(c,{"at":place,"cast":cast,"extras":false},KIT,[Color("c8102e"),Color.WHITE])
		var room: AABB = stage.place.size.grow(.3)
		var ids: Array = stage.people.keys()
		for i in 12:
			var who: String = ids[i%ids.size()]
			stage.line({"who":who,"do":["","close","over","face","wide","two"][i%6],"line":"x"},3.0)
			for k in 8: stage.tick(.1,k*.1,3.0)
			var from: Vector3 = stage.view.global_position
			assert(room.has_point(from),place+" "+str(from))
			assert(stage.view.fov in range(15,60) or stage.view.fov>15 and stage.view.fov<60)
			var at: Vector3 = stage.eye(who)
			var seen := (at-from).normalized().dot(-stage.view.global_basis.z)>cos(deg_to_rad(stage.view.fov*.62))
			shots += 1
			if not seen or stage.director._free(from,at)<.97: hidden.append(place+" "+stage.director.shot.kind+" "+who)
		stage.free()
	print("camera: %d of %d faces hidden "%[hidden.size(),shots],hidden)
	assert(hidden.size()<=shots*.10)

## Plays scenes as a person would, with an answer to every question.
func _play(c, keys: Array, least: int) -> void:
	var app = preload("res://main.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.career = c
	var x := Scenes.facts(c).merged({"goal":"five goals","Goal":"Five goals","o":"Chelsea FC","t":"FA Cup"},true)
	var ends := [0]
	var played := 0
	var long := 0.0
	for key in keys:
		if not Saga.plans[key].has("show"): continue
		played += 1
		var film = app.cinema
		film.run(app,{"key":key,"x":x.duplicate(),"at":[1,1],"size":2,"season":1,"week":1,"club":c.club},func(): ends[0] += 1)
		var time := 0.0
		for i in 60:
			if ends[0]==played: break
			var now: Dictionary = film.shots[film.shot]
			for k in 2: film.tick(app,.3)
			if now.has("cast"):
				assert(film.place is Stage and film.place.people.size()>0,key)
				for id in now.cast.split(" ",false): assert(film.place.people.has(id.get_slice("@",0).get_slice(":",0)),key+": "+id+" is missing in "+now.at)
				if not now.has("act") and not now.has("walk"):
					var spots: Array = film.place.homes.values()
					for a in spots.size(): for b in a: assert(Vector2(spots[a][0]-spots[b][0],spots[a][2]-spots[b][2]).length()>.3,key+": two people in one place in "+now.at)
			if now.has("ask") and not film.asked:
				assert(app.first and app.first.has_meta("choice"),key)
				film._say(i%now.options.size())
				assert(film.words!="" and film.reply.words!="",key)
				film.tick(app,.3)
			assert(film.long<17.0,key+" "+str(film.long))
			time += film.long
			film.advance()
		long = maxf(long,time)
		assert(ends[0]==played,key+" does not end")
	assert(played>=least,str(played))
	print("%d scenes played, the longest takes %d s"%[played,long])
	app.queue_free()
	await process_frame
