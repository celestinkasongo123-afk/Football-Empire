extends SceneTree
# Ratings of real players: complete, sensible and really used in the game.
const R = preload("res://career/registrations.gd")

func _initialize():
	call_deferred("run")

func find(name: String) -> Dictionary:
	for card in R.cards.values():
		if card.name==name: return card
	return {}

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	R._load()
	var origins := [0,0,0,0]
	for uid in R.cards:
		var row = R.ratings.get(uid,[])
		assert(row.size() in [3,9],uid)
		assert(row[0]>=45 and row[0]<=93 and row[1]>=row[0] and row[1]<=95,uid)
		for i in range(2,row.size()-1): assert(row[i]>=20 and row[i]<=97,uid)
		origins[R.origin(uid)] += 1
	print("FC 27, FC 26 moved on, estimated, eFootball: ",origins)
	assert(origins[0]>5400 and origins[3]>700 and origins[2]<1200)
	# Nobody is listed twice at one club.
	for key in R.squads.clubs:
		var seen := {}
		for card in R.squads.clubs[key]:
			var tag = card[1]+card[2].left(4)
			assert(not seen.has(tag),key+" "+tag)
			seen[tag] = true
	# Published numbers arrive unchanged.
	for item in [["Erling Haaland",91],["Harry Kane",90],["Lamine Yamal",90],["Declan Rice",88],["Nicolò Barella",87],["Cole Palmer",85]]:
		assert(R.estimate(find(item[0]))==item[1],item[0])
	# A new career uses them, with attributes that fit the player.
	var c = a.career
	var U = c.Universe
	var city = U.keys.find("en.manchester-city-fc")
	var league = U.locate(city)
	c.begin("manager",league,0,false)
	var squad = c.rosters[city-U.offsets[league]]
	var striker = squad.filter(func(p): return p.name=="Erling Haaland")[0]
	assert(striker.rating==91 and striker.finishing>=90 and striker.pace>striker.defending and striker.defending>=57)
	var keeper = squad[0]
	assert(keeper.position=="GK" and keeper.defending>keeper.finishing+30)
	# Strong clubs are strong, and leagues differ.
	assert(c._strength(city-U.offsets[league])>82)
	var levels := []
	for key in c.world:
		var total := 0.0
		for team in c.world[key].rosters:
			for i in 11: total += team[i].rating
		levels.append([total/(11*c.world[key].rosters.size()),key])
	levels.sort()
	levels.reverse()
	print("Leagues: ",levels.slice(0,4)," ... ",levels.slice(-3))
	assert(levels[0][0]>levels[-1][0]+8)
	# National sides pick by the same numbers.
	var side = preload("res://career/cups.gd").national_side(c,"France",false)
	assert(side.any(func(p): return p.name=="Kylian Mbappé" and p.rating==91))
	print("Ratings of real players passed")
	quit()
