extends SceneTree

# Real squads: placement, estimates, looks, national teams, the browser and saving.
const Career = preload("res://career/career.gd")
const U = preload("res://career/universe.gd")
const R = preload("res://career/registrations.gd")
const Cup = preload("res://career/cups.gd")
const Look = preload("res://world/athlete_look.gd")

func _initialize():
	call_deferred("run")

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var c = Career.new()
	c.begin("manager",3,0,false)
	var seen = {}
	var ids = {}
	for league in [c]+c.world.values():
		for team in league.rosters:
			assert(team.size()==18)
			for slot in 18:
				var p = team[slot]
				assert(not ids.has(p.id))
				ids[p.id] = true
				if not p.has("uid"): continue
				assert(not seen.has(p.uid),p.name)
				seen[p.uid] = p
				assert(p.position==R.ROLES[slot] and p.rating in range(45,94) and p.potential>=p.rating and p.potential<=95 and p.age in range(15,46))
				var card = R.card(p.uid)
				if card.is_empty(): continue
				assert(p.name==card.name and p.nation==card.nation and p.dob==card.dob)
				assert((card.role=="GK")==(p.position=="GK"))
				if card.height>150: assert(p.height_cm==card.height)
	print("%d real players at their clubs, each once"%seen.size())
	assert(seen.size()>5000)

	# Described looks use styles that exist and reach the model.
	Look.likeness({"uid":"none"})
	assert(Look.described.size()>400)
	for uid in Look.described:
		var row = Look.described[uid]
		assert(R.cards.has(uid))
		for key in Career.LOOKS: assert(int(row.get(key,0)) in range(Career.LOOKS[key]),uid)
		assert(row.look in range(Look.FACES))
		if row.has("pulls"): assert(row.pulls.size()==Career.LOOK_SLIDERS and row.pulls.all(func(v): return absf(v)<=1))
	var names = {}
	for card in R.cards.values(): names[card.name] = card
	for pair in [["Erling Haaland",0],["Virgil van Dijk",2],["Kylian Mbappé",2],["Son Heung-min",0]]:
		var who = Look.resolve(3,-1,-1,{"uid":names[pair[0]].uid})
		assert(who.face==Look.described[names[pair[0]].uid].look and Look.tone_for(Look.likeness({"uid":names[pair[0]].uid}),0)==pair[1])
	# A look that was edited in the creator wins over the described one.
	assert(Look.likeness({"uid":names["Erling Haaland"].uid,"skin":1}).size()==2)

	# Countries with a published squad field real players only.
	for nation in ["France","Argentina","DR Congo","Japan","Morocco","USA","Turkey","Côte d'Ivoire","Italy","Nigeria","Denmark"]:
		var side = Cup.national_side(c,nation,false)
		assert(side.size()==11)
		var used = {}
		for p in side:
			assert(p.has("uid") and p.nation==nation and not used.has(p.uid),nation)
			used[p.uid] = true
		assert(side[0].position=="GK")
	var stars = Cup.national_side(c,"Argentina",false).map(func(p): return p.name)
	assert("Lionel Messi" in stars)
	assert(Cup.national_side(c,"Peru",false).size()==11 and Cup.national_side(c,"France",false,true).size()==11)
	# Invented players can break in years later.
	c.season = 12
	assert(Cup.national_side(c,"France",false).size()==11)
	c.season = 1

	# Every outfield player can be taken over. A sample is played from a fresh load.
	var count = 0
	var ways = 0
	for n in U.keys.size():
		var plan = R.plan(U.keys[n],true)
		assert(not plan.has(9))
		for slot in plan:
			if slot in [0,11]: continue
			ways += 1
			if ways%240!=1: continue
			var league = U.locate(n)
			c.begin("player",league,n-U.offsets[league],false)
			assert(R.take_over(c,slot))
			var d = Career.new()
			assert(d.resume("player") and d.squad()[9].uid==plan[slot].uid and d.squad()[9].id==10)
			var p = d.squad()[9]
			assert(p.skin in range(4) and p.hair in range(4) and p.boots in range(4) and p.face in range(4) and p.style in range(3))
			var lineup = d.match_squads().duplicate(true)
			R.shirts(lineup,true)
			var shirts = []
			for q in lineup.slice(0,11):
				assert(q.shirt not in shirts)
				shirts.append(q.shirt)
			d.simulate()
			count += 1
	print("%d careers on offer, %d opened, saved, loaded and played"%[ways,count])
	assert(ways>4000)

	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	a.selection.panel(a)
	a.selection.players(a)
	assert(a.first.has_focus())
	a.selection.search = "kylian mbappe"
	assert(a.selection.available().size()==1)
	a.selection.search = "arsenal"
	assert(a.selection.available().size()>=12)
	a.selection.search = "zzz"
	a.selection.players(a)
	assert(a.first.has_focus())
	a.selection.search = ""
	a.first.nudge.call(1)
	assert(a.selection.division>=0 and a.selection.available().size()>0)
	a.selection.division = -1
	a.selection.search = "salah"
	var item = a.selection.available()[0]
	a.selection.start_registered(a,item[0],item[1])
	assert(a.career.squad()[9].name=="Mohamed Salah" and a.page=="hub")
	a.selection.biography(a)
	a.profile()
	assert(a.creator.shown("cut")=="Ringlets" and a.creator.name_field.text=="Mohamed Salah")
	a.creator.step("shirt",3)
	a.creator.save()
	assert(a.career.squad()[9].uid==item[2].uid)
	print("Squads, looks, national teams, search, takeover, player file and creator passed")
	quit()
