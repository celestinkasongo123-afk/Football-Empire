extends SceneTree
# The commentary box: the recorded bank, names, the order of lines and a whole
# match with a scripted attacker, without sound.
const DT := 1.0/60
const Box := preload("res://game/commentary.gd")

func _initialize():
	call_deferred("run")

func flat(box) -> Array:
	var out := []
	for part in ["names","loud","clubs","nations","grounds","fixtures"]: out.append_array(box.index[part].values())
	for row in box.index.numbers: out.append_array(row)
	for rows in box.index.lines.values():
		for row in rows: out.append_array(row.parts.filter(func(p): return p is Array))
	return out

func run():
	preload("res://game/controls.gd").install()
	seed(5)
	# Names: the same rule as the recording tool.
	for row in [["Virgil van Dijk","van dijk"],["Vinícius Júnior","vinícius"],["Son Heung-min","son"],["Trent Alexander-Arnold","alexander-arnold"],
		["Bukayo Saka","saka"],["Ángel Di María","di maría"],["Pedri","pedri"],["Marc-André ter Stegen","ter stegen"],["Kim Min-jae","kim"]]:
		assert(Box.key(row[0])==row[1],row[0])
		assert(Box.knows(row[1]),row[1]+" is not recorded")
	# Every clip lies inside a readable stream, clear of its neighbours.
	var clips := flat(Box)
	assert(clips.size()>4000)
	var ends := {}
	for at in clips:
		assert(int(at[0]) in range(Box.index.groups.size()) and at[1]>=0 and at[2]>120 and at[2]<9000)
		ends[int(at[0])] = maxi(ends.get(int(at[0]),0),int(at[1]+at[2]))
	for id in range(0,Box.index.groups.size(),9):
		var stream = Box._group(id)
		assert(stream and stream.get_length()*1000>=ends[id]-5 and stream.get_length()*1000<ends[id]+400)
	# First elevens of the big leagues are known by name.
	var U = preload("res://career/career.gd").new().Universe
	var squads: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/squads.json")).clubs
	var grades: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/ratings.json")).players
	var known := 0
	var asked := 0
	for id in ["en.1","es.1","de.1","it.1","fr.1"]:
		for comp in U.db.competitions:
			if comp.id!=id: continue
			for club in comp.clubs:
				assert(Box.index.clubs.has(club),club)
				var rows: Array = squads.get(club,[]).filter(func(p): return grades.has(p[0]))
				rows.sort_custom(func(x,y): return grades[x[0]][0]>grades[y[0]][0])
				for p in rows.slice(0,11):
					asked += 1
					known += int(Box.knows(Box.key(p[1])))
	print("Known by name: %d of %d first-team players in five leagues"%[known,asked])
	assert(known>asked*.9)
	for club in preload("res://career/career.gd").LAST: assert(Box.knows(club.to_lower()),club)
	# A match: names, one line at a time, and a goal goes first.
	var c = preload("res://career/career.gd").new()
	c.background = true
	c.begin("manager",U.titles.find("Premier League"),2,false)
	var g = preload("res://game/match.gd").new()
	g.duration_seconds = 180
	g.configure("quick",80,0)
	g.lineup = c.rosters[2].slice(0,11).duplicate(true)+c.rosters[5].slice(0,11).duplicate(true)
	root.add_child(g)
	var box = g.box
	box.rng.seed = 3
	Box.recent.clear()
	box.story = {"clubs":[U.keys[c.kit_id(2)],U.keys[c.kit_id(5)]],"titles":[c.CLUBS[2],c.CLUBS[5]],"host":0,"ground":"Anfield","sky":"night","derby":"merseyside","derby_name":"Merseyside derby"}
	for event in Box.index.lines:
		for side in 2:
			var line = box.compose(event,{"i":side*11+9,"j":side*11+8,"side":side})
			if line.is_empty(): continue
			assert(not "{" in line.text and line.text.strip_edges()!="" and line.parts.size()>0,line.text)
	assert(box.compose("goal",{"i":9}).size() and box.compose("score",{"side":0}).text.count(",")==2)
	box.intro()
	box.speak("spell.co",{},0)
	for f in 1500: box._process(DT)
	assert(box.log.size()>=4 and not box.busy())
	print("Before kick-off: "," / ".join(box.log))
	box.log.clear()
	g.open_play()
	var talking := 0
	var frames := 0
	var scored := 0
	while not g.over and frames<14000:
		frames += 1
		if g.possession==g.controlled and g.ground().x>24 and frames%20==0: g.shoot(g.possession)
		elif g.possession==g.controlled and frames%50==0: g.pass_to(g.possession,g.receiver(g.possession),false)
		var before: int = g.home+g.away
		g._physics_process(DT)
		box._process(DT)
		talking += int(box.busy())
		if g.home+g.away>before:
			scored += 1
			for k in 40: box._process(DT)
			assert(box.rank==5,"A goal must cut in")
	for f in 1600: box._process(DT)
	var share := talking*100/frames
	print("%d–%d, %d lines, talking %d%% of the time"%[g.home,g.away,box.log.size(),share])
	print(" / ".join(box.log.slice(0,45)))
	print(" … ".join(box.log.slice(-8)))
	assert(share>20 and share<80 and box.log.size()>25)
	for i in box.log.size():
		# Bare names and score lines may come back, sentences not that soon.
		if box.log[i].split(" ").size()>4: assert(box.log.slice(maxi(0,i-8),i).count(box.log[i])==0,box.log[i])
	assert(box.log.any(func(t): return "whistle" in t or "over" in t or "Full time" in t))
	assert(box.log.any(func(t): return "player of the match" in t))
	assert(g.stats.filter(func(r): return r.get("motm",false)).size()==1)
	# Off in the settings means off, and pausing holds the line.
	var sound = preload("res://game/audio.gd")
	sound.level("Voice",0)
	assert(AudioServer.is_bus_mute(AudioServer.get_bus_index("Voice")))
	sound.level("Voice",1)
	assert(not AudioServer.is_bus_mute(AudioServer.get_bus_index("Voice")))
	box.speak("halftime",{},4)
	box._process(DT)
	assert(box.busy())
	var left: float = box.left
	box.hushed = true
	for f in 60: box._process(DT)
	assert(box.left==left)
	g.free()
	print("Commentary OK")
	quit()
