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
	for talks in box.index.chat.values():
		for talk in talks:
			for row in talk: out.append_array(row.parts.filter(func(p): return p is Array))
	return out

# Who may speak when, and how somebody comes to an end.
func manners(box):
	var g = box.game
	# At a pause for breath, not in the middle of a word.
	var long: Array = []
	for rows in box.index.chat.values(): for talk in rows: for row in talk:
		if row.parts.size()==1 and row.parts[0] is Array and row.parts[0].size()>3 and row.parts[0][2]>3500: long.append(row)
	assert(long.size()>40)
	var graceful := 0
	for row in long.slice(0,40):
		box.forget()
		var at: Array = row.parts[0]
		box._begin({"parts":[[at,1.0,0.0,0.0]],"text":row.text,"who":row.who},1)
		for f in 50: box._process(DT)
		var said: float = at[2]*.001-box.left
		box.speak("shot",{"i":9,"side":0},3)
		box._process(DT)
		if box.rank==3: continue	# no pause near, a quick fade
		graceful += 1
		assert(box.closing and at[3].any(func(p): return absf(p*.001-said-box.left)<.06) or box.left<.80)
		for f in 60: if box.rank!=3: box._process(DT)
		assert(box.rank==3,"And then the shot")
	assert(graceful>4,str(graceful))
	box.forget()
	# A remark does not stop another one, a call does not either.
	box.log.clear()
	box.quiet = 9.0
	box.speak("spell",{"side":0},1)
	for f in 90: if not box.busy(): box._process(DT)
	var words: String = box.caption
	box.speak("corner",{"side":0},2)
	box.speak("save.co",{},1)
	box._process(DT)
	assert(box.caption==words)
	box.forget()
	box.waiting.clear()
	# What is not true any more is not said.
	g.possession = 9
	box.quiet = 9.0
	box.speak("tail.room",{"i":8},1,0.0,.3,"ball")
	for f in 40: box._process(DT)
	assert(not box.busy() and box.waiting.is_empty())
	box.speak("tail.room",{"i":9},1,0.0,.3,"ball")
	for f in 40: if not box.busy(): box._process(DT)
	assert(box.busy())
	box.forget()
	box.desk.heat = 3
	box.quiet = 9.0
	box.speak("miss.co",{},1,0.0,1.0,"rest")
	box._process(DT)
	assert(not box.busy(),"Not into an attack")
	box.desk.heat = 1
	box._process(DT)
	assert(box.busy() and box.speaker=="Cormac")
	# When it gets dangerous he comes to an end.
	var frames := 0
	while box.busy() and frames<400:
		box.settle()
		box._process(DT)
		frames += 1
	assert(frames<220 and box.pieces.is_empty(),str(frames))
	box.forget()
	# A conversation waits for the ball to be away, and then the answer comes.
	box.told.clear()
	box.log.clear()
	assert(box.talk("late"))
	var turns: int = box.chat.size()
	while box.spoken_turns<1 or box.busy(): box._process(DT)
	for f in 150:
		box.settle(DT)
		box._process(DT)
	assert(not box.busy() and box.chat.size()==turns-1,"Quiet while they attack")
	for f in 60: if not box.busy(): box._process(DT)
	assert(box.busy() and box.telling and box.chat.size()==turns-2)
	for f in 600:
		box.settle(DT)
		box._process(DT)
	assert(box.chat.is_empty(),"But not for ever")
	box.forget()
	# Play resumes during a score: it is read to the end.
	box.speak("score",{"side":0},3)
	box.quiet = 9.0
	box._process(DT)
	assert(box.pieces.size()>0)
	box.hurry()
	for f in 10: box._process(DT)
	assert(box.pieces.size()>0 and not box.leaving)
	box.forget()
	# A chance is shown again: they look at it, and stop with the picture.
	box.quiet = 9.0
	for n in 6:
		box.replay(false)
		for f in 60: box._process(DT)
		assert(box.log.size()>0)
		box.replay_over()
		frames = 0
		while box.busy() and frames<400:
			box._process(DT)
			frames += 1
		assert(box.chat.is_empty() and box.waiting.is_empty() and frames<200,str(frames))
		box.forget()
		box.told.clear()
		box.quiet = 9.0
	# The shout for a shot is shorter than the flight of the ball.
	for n in 30:
		var line: Dictionary = box.compose("shot",{"i":9,"side":0,"limit":.75})
		assert(line.is_empty() or box._span(line.parts)<=.75)
	g.possession = -1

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
	assert(clips.size()>3400,str(clips.size()))
	var ends := {}
	for at in clips:
		assert(int(at[0]) in range(Box.index.groups.size()) and at[1]>=0 and at[2]>120 and at[2]<9000)
		if at.size()>3: for stop in at[3]: assert(stop>200 and stop<at[2]-200,"A pause lies inside the clip")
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
	# Every conversation has two people in it and no stage directions in the captions.
	var talks := 0
	for topic in Box.index.chat:
		assert(Box.index.chat[topic].size()>0,topic)
		for talk in Box.index.chat[topic]:
			talks += 1
			assert(talk.size()>=2 and talk.any(func(t): return t.who=="R") and talk.any(func(t): return t.who=="C"),str(topic))
			for turn in talk: assert(not "[" in turn.text and turn.parts.size()>0)
	print("%d conversations about %d topics"%[talks,Box.index.chat.size()])
	assert(talks>100)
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
	Box.heard_before.clear()
	box.story = {"clubs":[U.keys[c.kit_id(2)],U.keys[c.kit_id(5)]],"titles":[c.CLUBS[2],c.CLUBS[5]],"host":0,"ground":"Anfield","sky":"night","derby":"merseyside","derby_name":"Merseyside derby"}
	for event in Box.index.lines:
		for side in 2:
			var line = box.compose(event,{"i":side*11+9,"j":side*11+8,"side":side})
			if line.is_empty(): continue
			assert(not "{" in line.text and line.text.strip_edges()!="" and line.parts.size()>0,line.text)
	g.process_mode = Node.PROCESS_MODE_DISABLED	# only what is asked for, no remarks about the play
	# The two of them talk in turns, and do not tell the same story twice.
	var told := {}
	assert(clips.filter(func(at): return at.size()>3).size()>500,"Long lines know where one can breathe")
	for k in Box.index.chat.quiet.size():
		assert(box.talk("quiet"))
		assert(not told.has(box.chat[0].text+box.chat[-1].text))
		told[box.chat[0].text+box.chat[-1].text] = true
		box.chat = []
	assert(not box.talk("quiet"),"Not twice in one match")
	box.told.clear()
	assert(box.talk("quiet") and box.chat.size()>=2)
	var turns: int = box.chat.size()
	box.log.clear()
	var people := {}
	for f in 2400:
		box._process(DT)
		if box.busy(): people[box.speaker] = true
	assert(box.log.filter(func(t): return not t.begins_with("(")).size()==turns and people.size()==2 and not box.busy(),str(box.log))
	# A goal ends a story, at once or at the next word.
	box.talk("quiet")
	while box.spoken_turns<1 or not box.busy(): box._process(DT)
	box.speak("goal",{"i":9,"side":0},5)
	for f in 16: box._process(DT)
	assert(box.chat.is_empty() and box.rank==5)
	for f in 400: box._process(DT)
	manners(box)
	box.told.clear()
	# A shout from the second seat does not wait for the first voice.
	box.speak("spell",{"side":0},1)
	for f in 90: if not box.busy(): box._process(DT)
	box.log.clear()
	box.chip_in("yell.goal",0.0)
	box._process(DT)
	assert(box.busy() and box.log.size()==1 and box.log[0].begins_with("("))
	for f in 400: box._process(DT)
	# A punchline makes the other one laugh, unless a shot comes in between.
	var laughs := 0
	for n in 12:
		box.log.clear()
		box.chat = [{"parts":box.compose("halftime").parts,"text":"A joke","who":"C","tone":0,"funny":true}]
		for f in 240: box._process(DT)
		laughs += box.log.filter(func(t): return t.begins_with("(")).size()
	assert(laughs>=3 and laughs<=12,str(laughs))
	for f in 400: box._process(DT)
	# Predictions are held against him.
	for row in [["home",2,0,1],["home",0,1,-1],["away",0,1,1],["draw",1,1,1],["draw",1,0,-1],["goals",3,2,1],["goals",1,0,-1],["tight",0,0,1],["tight",2,1,-1],["tight",1,1,0]]:
		box.guess = row[0]
		g.home = row[1]
		g.away = row[2]
		assert(box.verdict()==row[3],str(row))
	g.home = 0
	g.away = 0
	Box.chattiness = 0.0
	assert(not box.talk("quiet"))
	Box.chattiness = 1.0
	box.told.clear()
	box.log.clear()
	assert(box.compose("goal",{"i":9}).size() and box.compose("score",{"side":0}).text.count(",")==2)
	box.intro()
	for f in 3000: box._process(DT)
	assert(box.log.size()>=8 and not box.busy() and box.guess!="")
	print("Before kick-off: "," / ".join(box.log))
	box.log.clear()
	g.process_mode = Node.PROCESS_MODE_INHERIT
	g.open_play()
	var talking := 0
	var cut := 0
	var jokes := 0
	var before_it := [0.0,-1,""]
	var frames := 0
	var scored := 0
	while not g.over and frames<21000:
		frames += 1
		if g.possession==g.controlled and g.ground().x>24 and frames%20==0: g.shoot(g.possession)
		elif g.possession==g.controlled and frames%50==0: g.pass_to(g.possession,g.receiver(g.possession),false)
		var before: int = g.home+g.away
		if g.sets.human() and g.sets.age>2.0 and g.sets.run<0: g.sets._go({"what":"shot" if g.sets.kind in ["free","penalty"] else "cross"})
		g._physics_process(DT)
		box._process(DT)
		talking += int(box.busy())
		if box.caption!=before_it[2] and box.caption!="":
			# Somebody else began. Was the last one through?
			if before_it[0]>.12:
				cut += 1
				assert(box.rank>=3,"Only a chance may stop somebody: "+box.caption)
			if box.speaker=="Cormac": jokes += int(box.desk.heat>=2)
		before_it = [box.left,box.rank,box.caption]
		if g.home+g.away>before:
			scored += 1
			for k in 30: box._process(DT)
			assert(box.rank==5,"A goal must cut in")
			before_it = [box.left,box.rank,box.caption]
	for f in 4200: box._process(DT)
	var share := talking*100/frames
	print("%d–%d, %d lines, talking %d%% of the time"%[g.home,g.away,box.log.size(),share])
	print(" / ".join(box.log.slice(0,70)))
	print(" … ".join(box.log.slice(-14)))
	print("%d of %d lines were stopped, %d remarks into an attack"%[cut,box.log.size(),jokes])
	assert(share>20 and share<72 and box.log.size()>30)
	assert(cut<=box.log.size()*.07 and jokes==0)
	for i in box.log.size():
		# Bare names and score lines may come back, sentences not that soon.
		if box.log[i].split(" ").size()>5 and not box.log[i].contains("GOAL"): assert(box.log.slice(maxi(0,i-20),i).count(box.log[i])==0,box.log[i])
	assert(box.log.any(func(t): return "that is that" in t or "all over" in t or "Full time" in t or "no time to restart" in t))	# the last one after a goal with the last kick
	assert(FileAccess.file_exists(Box.MEMORY),"Stories told are remembered for the next match")
	assert(box.log.any(func(t): return "player of the match" in t.to_lower()))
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
	# After a longer break the old sentence is not picked up in the middle.
	for f in 60: box._process(DT)
	box.hushed = false
	assert(not box.busy() and box.caption=="")
	g.free()
	print("Commentary OK")
	quit()
