extends SceneTree
# Derbies: the list, what they do to a career, head to head records, player of
# the match, what is at stake, the walk-out and the match screens around it.
const DT := 1.0/60
const Rivals := preload("res://career/rivals.gd")

func _initialize():
	call_deferred("run")

func meet(c,club: String):
	for n in range(1,c.rounds()+1):
		if c.CLUBS[c.opponent_id(n)]==club: return n
	return -1

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	await process_frame
	var c = a.career
	var U = c.Universe
	var lines: Dictionary = preload("res://game/commentary.gd").index.get("lines",{})
	preload("res://game/commentary.gd")._load()
	lines = preload("res://game/commentary.gd").index.lines
	Rivals._load()
	assert(Rivals.pairs.size()>100)
	var seen := {}
	for row in Rivals.pairs:
		assert(row[0] in U.keys and row[1] in U.keys and row[0]!=row[1],str(row))
		assert(int(row[4]) in [1,2,3] and lines.has("derby."+row[2]),str(row))
		var pair := [row[0],row[1]]
		pair.sort()
		assert(not seen.has(pair),str(row))
		seen[pair] = true
	assert(Rivals.between("en.arsenal-fc","en.tottenham-hotspur-fc").name=="North London derby")
	assert(Rivals.between("en.tottenham-hotspur-fc","en.arsenal-fc").heat==3)
	assert(Rivals.between("en.arsenal-fc","es.fc-barcelona").is_empty())
	assert(Rivals.of("en.arsenal-fc")[0].key=="en.tottenham-hotspur-fc")
	var league: int = U.titles.find("Premier League")
	c.begin("player",league,0,false)
	c.begin("player",league,c.CLUBS.find("Arsenal FC"),false)
	c.set_origin(2,"Right","England","ST",24,82)
	var round_no: int = meet(c,"Tottenham Hotspur FC")
	while c.week<round_no: c.simulate()
	c.trust = 60
	var mail: Array = c.squad()[9].get("mail",[])
	assert(mail.any(func(m): return "North London derby" in m.title),"The manager writes before a derby")
	# The match screens know about it.
	a.start_game("player",true)
	assert(a.page=="preview" and a.story.derby=="north-london" and a.game.audio.derby)
	assert("league record" in a.matchday.meetings(a) or "meetings" in a.matchday.meetings(a))
	a.walkout.open(a)
	assert(a.page=="walkout" and a.game.process_mode==Node.PROCESS_MODE_DISABLED and a.game.get_child(0).cards==1.0)
	var steps := 0
	var heads := []
	while a.page=="walkout" and steps<2000:
		a.walkout.tick(a,DT)
		steps += 1
		if steps in [120,400,760]: heads.append([a.game.spot(9),a.game.spot(20)])
	assert(a.page=="preview" and steps*DT>14 and steps*DT<17)
	assert(heads[0][0].z<-34 and heads[1][0].z<-20 and absf(heads[2][0].z+8)<.2)
	assert(heads[2][0].x<0 and heads[2][1].x>0)
	a.walkout.open(a)
	for f in 40: a.walkout.tick(a,DT)
	var key := InputEventKey.new()
	key.keycode = KEY_ENTER
	key.physical_keycode = KEY_ENTER
	key.pressed = true
	a._input(key)
	assert(a.page=="preview" and a.game.ball.visible,"Any confirm button skips it")
	a.hud()
	var g = a.game
	assert(a.page=="match" and g.opened and absf(g.spot(0).x)>45 and g.possession>=0,"Everyone is in place for the kick-off")
	for f in 30: g._physics_process(DT)
	# A derby win with a goal: record, trust, news and a milestone.
	for i in 22:
		g.stats[i].minutes = 90
	g.home = 2
	g.away = 1
	g.goals = 1
	g.stats[9].goals = 1
	g.stats[9].shots = 3
	g.stats[9].on_target = 2
	for i in 22: g.performance(i)
	g.stats[9].motm = true
	var before: int = c.trust
	var prizes: int = c.squad()[9].get("motm",0)
	var derby_goals: int = c.squad()[9].get("derby_goals",0)
	g.over = true
	a.result(2,1,1,0)
	assert(a.page=="result" and c.week==round_no+1)
	assert(Rivals.record(c,"en.tottenham-hotspur-fc")[0]>=1 and c.trust>before+3)
	assert(c.legacy.news.slice(0,8).any(func(n): return "North London derby" in n.text))
	assert(c.squad()[9].motm==prizes+1 and c.squad()[9].derby_goals==derby_goals+1)
	assert(derby_goals>0 or c.squad()[9].journal.any(func(j): return "First goal in the North London derby" in j))
	a.leave()
	# It all survives saving, and builds without it can still read the file.
	c.manual_save()
	assert(not c.save_error and c.resume("player"))
	assert(c.squad()[9].motm==prizes+1 and Rivals.record(c,"en.tottenham-hotspur-fc")[0]>=1)
	# A long season keeps the records in step with the table.
	while c.season==1: c.simulate()
	var played := 0
	for k in c.legacy.versus:
		if k.begins_with("en.arsenal-fc|"): played += c.legacy.versus[k][0]+c.legacy.versus[k][1]+c.legacy.versus[k][2]
	assert(played==c.rounds() or c.club!="Arsenal FC",str(played))
	for r in [1,20,c.rounds()]: 
		c.week = r
		assert(Rivals.stakes(c) in ["","opener","title","drop","lastday"])
	c.week = 1
	a.queue_free()
	await process_frame
	print("Rivals OK: %d fixtures, %d league matches on record"%[Rivals.pairs.size(),played])
	quit()
