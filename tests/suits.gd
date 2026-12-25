extends SceneTree
# Suits: every piece of cloth, all cuts on a body, the way back into the kit, sitting,
# holding trophies, taste, the tailor and the two managers on the touchline.
const Suit = preload("res://world/suit.gd")
const Look = preload("res://world/athlete_look.gd")
const Athlete = preload("res://world/athlete.gd")
const Poses = preload("res://ui/poses.gd")
const Trophy = preload("res://world/trophy.gd")

func _initialize():
	call_deferred("run")

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	for key in ["suit","suit_shirt","suit_open","suit_tee","suit_throat","suit_notch","suit_peak","suit_shawl","suit_double","suit_tie","suit_square","suit_shoes"]:
		var mesh = Look.mesh(key)
		assert(mesh!=null and mesh.get_surface_count()==1,key)
		var arrays = mesh.surface_get_arrays(0)
		var box = mesh.get_aabb()
		assert(arrays[Mesh.ARRAY_BONES]!=null and arrays[Mesh.ARRAY_COLOR]!=null and box.position.y>-.01 and box.end.y<1.70,key)
	assert(Look.mesh("suit").get_aabb().position.y<.12,"Trousers reach the shoes")
	var p = Athlete.new()
	root.add_child(p)
	p.cinematic = true
	for item in Suit.SETS:
		assert(Suit.valid(item[1]) and Suit.valid(Suit.whole(item[1])))
		p.setup(0,10,0,1,-1,{"id":77,"kit":{"suit":item[1]}},false)
		var worn = p.body.get_children().filter(func(n): return n is MeshInstance3D).map(func(n): return str(n.name))
		assert("Suit" in worn and "Kit" not in worn and "SuitShoes" in worn and p.outfit.mesh==Look.mesh("suit"),str(worn))
		assert(p.body.get_node("Limbs").material_override.get_shader_parameter("hands_only"))
		assert(p.torso.get_children().any(func(n): return not n is MeshInstance3D and n.get_child_count()==2)==(Suit.whole(item[1]).neck==0),"Bow tie")
		p.animate(0.0,.04,false)
	# Sitting down and getting up.
	p.sit(0.0,0.0)
	assert(p.pelvis.position.y<.56 and p.knees[0].rotation.x<-1.2)
	p.animate(0.0,.04,false)
	p.sit(1.0,0.0)
	assert(p.pelvis.position.y>.9)
	# Every way of holding a trophy brings it to the hands.
	for kind in ["ball","amphora","orb","figure","shirt","loving","cannon"]:
		var cup = Trophy.make(kind)
		root.add_child(cup)
		for hold in Poses.HOLDS:
			p.animate(0.0,.04,false)
			Poses.prize(p,cup,hold)
			var one = Poses.hand(p,1)
			var two = Poses.hand(p,0)
			var near = minf(cup.global_position.distance_to(one),cup.global_position.distance_to(two))
			assert(near<cup.height+.12,"%s %s %.2f"%[kind,hold,near])
			assert(cup.global_position.is_finite() and cup.global_transform.basis.get_scale().is_equal_approx(Vector3.ONE))
		cup.queue_free()
	# And back into the strip of a club.
	p.setup(0,10,0,1,-1,{"id":77},false)
	assert(p.body.has_node("Kit") and not p.body.has_node("Suit") and not p.body.get_node("Limbs").material_override.get_shader_parameter("hands_only"))
	assert(str(Suit.taste(5))==str(Suit.taste(5)) and range(40).map(func(i): return str(Suit.taste(i))).reduce(func(out,s): return out if s in out else out+[s],[]).size()>20)
	assert(not Suit.valid({"cut":9}) and not Suit.valid("black"))
	# The tailor.
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	await process_frame
	var c = a.career
	c.begin("player",c.Universe.ids.find("en.1"),2,false)
	c.set_origin(2,"Right","England","ST",22,84)
	c.simulate()
	a.life_ui.open(a,"Suits")
	assert(a.page=="life" and a.tailor_ui.rows.size()==Suit.FIELDS.size()+1)
	for field in Suit.FIELDS:
		var before = a.tailor_ui.suit[field[0]]
		a.tailor_ui._step(field,1)
		assert(c.squad()[9].suit[field[0]]==(before+1)%field[2].size())
		a.tailor_ui._step(field,-1)
		assert(c.squad()[9].suit[field[0]]==before)
	a.tailor_ui._step(["ready","",Suit.SETS],3)
	await process_frame
	var chosen = c.squad()[9].suit.duplicate()
	assert(c.resume("player") and c.squad()[9].suit==chosen and str(Suit.own(c.squad()[9]))==str(Suit.whole(chosen)))
	assert(str(preload("res://world/gala.gd").suit(c.squad()[9]).suit)==str(Suit.whole(chosen)),"The suit of the gala is the chosen one")
	await _touchline(a)
	print("Cloth, cuts, sitting, trophies in hand, taste, the tailor and the managers passed")
	quit()

func _touchline(a):
	a.start_game("player")
	a.begin_play()
	var game = a.game
	var bosses = game.get_node("Managers")
	assert(bosses.people.size()==2 and bosses.people.all(func(p): return p.strip.has("suit")))
	for i in 5: await process_frame
	# Everything they do stays in front of their own dugout.
	game.moment.emit("goal",4)
	assert(bosses.minds[0].next in ["up","fists"] and bosses.minds[1].next in ["head","hip"])
	for i in 900:
		for side in 2: bosses._live(side,.05,true)
		for side in 2:
			var at = bosses.people[side].position
			assert(signf(at.x)==(-1.0 if side==0 else 1.0) and absf(absf(at.x)-7.7)<=3.01 and is_equal_approx(at.z,-35.95))
	game.moment.emit("own_goal",3)
	assert(bosses.minds[1].next in ["up","fists"] and bosses.minds[0].next in ["head","hip"])
	for kind in ["miss","post","save","red","penalty","yellow","offside","corner","sub","kickoff","half","full","net","shot"]:
		game.moment.emit(kind,14 if kind not in ["half","full","net"] else -1)
		for side in 2: bosses._live(side,.05,true)
	assert(bosses.people.all(func(p): return p not in game.players))
