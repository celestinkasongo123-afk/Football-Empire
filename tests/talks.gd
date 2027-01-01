extends SceneTree
# Talks with the coach, promises, and milestones with their rewards.
const Career = preload("res://career/career.gd")
const Talks = preload("res://career/talks.gd")
const Marks = preload("res://career/milestones.gd")
const U = preload("res://career/universe.gd")
func _initialize(): call_deferred("run")

func begin(position := "ST", rating := 80):
	var c = Career.new()
	c.use_new_slot("player")
	c.begin("player",U.ids.find("en.1"),6,false)
	c.set_origin(2,"Right","England",position,23,rating)
	c.squad()[9].name = "Marlon Reed"
	c.trust = 70
	return c

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	await process_frame
	_start()
	_rest()
	_advice()
	_promise()
	_marks()
	await _pages(a)
	print("Talks: a start that is asked for, rest, advice, promises, milestones with points, old careers and the pages passed")
	quit()

func _start():
	# Somebody just short of the eleven gets in with good form, and not with bad.
	var c = begin()
	var found := false
	for rating in range(80,55,-1):
		c.skill = float(rating)
		c.squad()[9].rating = rating
		c.form = 7.6
		var plan: Dictionary = c.match_plan()
		if plan.role!="Substitute" or plan.score < -5: continue
		found = true
		assert(Talks.why(c,"start")=="")
		var d: int = c.trust
		c.form = 5.2
		if c.match_plan().score < -3:
			Talks.say(c,"start")
			assert(c.match_plan().role=="Substitute" and c.trust==d-1 and Talks.spoken(c) and Talks.say(c,"rest")=="")
			c.trust = d
		Talks.of(c).clear()
		c.form = 7.6
		assert(Talks.say(c,"start")!="" and c.match_plan().role=="Starter",str(c.match_plan()))
		break
	assert(found)
	# It counts for this match only.
	c.simulate()
	assert(not Talks.of(c).has("start") and Talks.pull(c)==0.0 and not Talks.spoken(c))

func _rest():
	var c = begin()
	c.fitness = 62
	c.squad()[9].fitness = 62
	var apps: int = c.legacy.get("lifetime",{}).get(10,{}).get("apps",0)
	Talks.say(c,"rest")
	assert(c.match_plan().role=="Omitted" and c.trust==70)
	c.simulate()
	assert(c.fitness>=82 and c.legacy.lifetime.get(10,{}).get("apps",0)==apps and c.match_plan().role!="Omitted","%d"%c.fitness)
	c.fitness = 99
	assert(Talks.why(c,"rest")!="")

func _advice():
	var c = begin()
	Talks.say(c,"advice")
	var key: String = Talks.of(c).hint
	assert(key in Talks.KEY.ST)
	var p: Dictionary = c.squad()[9]
	p.potential = 95
	var before: int = p[key]
	var index: int = ["", "finishing", "passing", "pace", "", "control", "defending", "stamina"].find(key)
	c.train(index)
	assert(p[key]>=before+2 and not Talks.of(c).has("hint"))

func _promise():
	for row in [["ST",[2,2],true],["ST",[1,0,1,0],false],["GK",[0,0],true]]:
		var c = begin(row[0])
		assert(Talks.say(c,"promise")!="" and Talks.why(c,"promise")!="")
		Talks.after(c,0,3,7.0,0)
		assert(Talks.of(c).promise.left==4,"Nothing counts from the bench")
		for made in row[1]:
			assert(Talks.of(c).has("promise"))
			Talks.after(c,90,made,7.0,0 if row[2] else 1)
		assert(not Talks.of(c).has("promise") and c.trust==(82 if row[2] else 62),"%s %d"%[row,c.trust])
	# A word given to one club does not follow to the next.
	var c = begin()
	Talks.say(c,"promise")
	c.club_id += 1
	c.squad()[9].talks = {"promise":{"need":4,"have":0,"left":4,"club":c.club_id-1,"key":c.competition_key}}
	var trust: int = c.trust
	Talks.after(c,90,4,8.0,0)
	assert(not Talks.of(c).has("promise") and c.trust==trust)

func _marks():
	for road in Marks.ROADS:
		var list: Array = Marks.ROADS[road][2]
		for i in list.size()-1: assert(list[i]<list[i+1])
	var c = begin()
	assert(Marks.waiting(c)==0 and Marks.roads(c).size()==8)
	c.simulate()
	assert(Marks.reached(c,"apps")==1 and Marks.waiting(c,"apps")==1)
	assert(c.Inbox.rows(c).any(func(m): return m.link=="Milestones"))
	c.Skills.of(c)
	var had: int = c.Skills.points(c)
	assert(Marks.collect(c,"apps")==1 and c.Skills.points(c)==had+1 and Marks.collect(c,"apps")==0)
	# Twenty-five goals at once are three marks.
	c.legacy.lifetime[10].goals = 25
	assert(Marks.waiting(c,"goals")==3-Marks.taken(c,"goals") and Marks.collect(c,"goals")>=2)
	c.legacy.lifetime[10].goals = 300
	assert(Marks.collect(c,"goals")==1+1+2+2)
	assert(Marks.reached(c,"goals")==7 and Marks.waiting(c,"goals")==0)
	# Overall: only what has been added in this career.
	var at: int = Marks.taken(c,"overall")
	c.skill = 91.0
	assert(Marks.waiting(c,"overall")==7-at)
	var k = begin("GK")
	assert("saves" in Marks.roads(k) and not "goals" in Marks.roads(k) and Marks.now(k,"saves")==0)

func _pages(a):
	var c = a.career
	c.use_new_slot("player")
	c.begin("player",U.ids.find("en.1"),6)
	c.set_origin(2,"Right","England","ST",23,80)
	c.Legacy.ready(c).launch = 99
	c.trust = 70
	a.club_ui.development(a)
	a.talks_ui.open(a)
	assert(a.first.has_focus() and not a.first.disabled)
	a.talks_ui._say(a,"promise")
	assert(Talks.of(c).has("promise") and Talks.spoken(c) and a.first.has_focus())
	c.form = 6.5
	c.simulate()
	c.legacy.lifetime[10].merge({"apps":30,"goals":12,"assists":3},true)
	c.squad()[9].marks_taken = {"overall":9,"followers":9}
	a.story_ui.open(a,"Milestones")
	assert(a.first.has_focus() and Marks.waiting(c)==3+2+1,"%d"%Marks.waiting(c))
	a.first.pressed.emit()
	assert(Marks.waiting(c)==3 and a.page=="story")
	a.hub()
	assert(c.resume("player") and Talks.of(c).has("promise") and Marks.taken(c,"apps")==3)
	a.free()
