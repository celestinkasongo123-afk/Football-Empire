extends "res://tests/keeper.gd"
# The five drills for goalkeepers from start to end, and the words that are used about them.
const Drills = preload("res://career/drills.gd")

func go():
	preload("res://game/controls.gd").install()
	Gloves.help = 1
	drills()
	texts()
	print("Goalkeeper: five drills and all texts")
	quit()

func drills():
	if g: g.free()
	g = null
	for kind in Drills.HANDS:
		var d = Drills.GAMES[kind].new()
		assert(d.STAR == 0 and d.controlled == 0 and d.camera_name == Gloves.VIEW,kind)
		d.configure("player",75,0)
		for i in 22:
			var p := {"name":"P%d"%i,"position":"GK" if i%11 == 0 else "CM","rating":75,"id":i+1}
			preload("res://career/development.gd").attributes(p)
			d.lineup.append(p)
		root.add_child(d)
		d.set_physics_process(false)
		d.open_play()
		var done := [false]
		d.session_complete.connect(func(_m,_h): done[0] = true)
		for t in 60*240:
			d._physics_process(DT)
			if done[0]: break
		assert(done[0] and d.tries.size() == d.attempts and d.facts.size() == 3,"%s %d of %d"%[kind,d.tries.size(),d.attempts])
		assert(Drills.medal(kind,d.mark) < 3)
		d.free()

func texts():
	# Everything that is told about a goalkeeper has words for it.
	var c = preload("res://career/career.gd").new()
	c.begin("player",c.Universe.ids.find("en.1"),6,false)
	c.set_origin(2,"Right","England","GK",25,80)
	for n in 14: c.simulate()
	var life: Dictionary = c.Life.of(c)
	assert(life.last.keeper and life.last.has("saves"))
	for post in life.posts: assert("{" not in post.text,post.text)
	assert(life.posts.any(func(p): return "clean sheet" in p.text.to_lower() or "saves" in p.text or "got past" in p.text.to_lower().replace(".","")),str(life.posts.map(func(p): return p.kind if p.has("kind") else "")))
	var there: Array = preload("res://career/press.gd").occasions(c,{"gf":1,"ga":0,"goals":0,"assists":0,"minutes":90,"rating":7.6,"opponent":"X","keeper":true,"clean":true,"saves":6,"pen_saves":1,"conceded":0})
	assert("clean" in there and "wall" in there and "pen_saved" in there and "goal" not in there)
	var asked := preload("res://career/press.gd").due(c,{"gf":1,"ga":0,"goals":0,"assists":0,"minutes":90,"rating":7.6,"opponent":"X","keeper":true,"clean":true,"saves":6,"pen_saves":1,"conceded":0,"played":true})
	assert(asked.size() > 0 and asked[0].when == "pen_saved" and asked.all(func(q): return q.get("for","") != "field"))
	assert(c.Story.signs(c).gk and c.Story.suits(c,"clean100") and not c.Story.suits(c,"goals100"))
	assert(c.Week.title(c,"finishing") == "Extra dives" and c.Week.game_of(c,"control") == "claims" and Drills.order(c) == Drills.ORDER_HANDS)
	assert(Drills.table(c,"stops").size() >= 15)
	assert(c.Skills.suited(c.squad()[9]).has("cat") and not c.Skills.suited(c.squad()[5]).has("cat"))
	assert(c.Awards.chase(c).any(func(row): return "Clean sheets" in row.title) and not c.Awards.chase(c).any(func(row): return "Goals" in row.title))
	print("Texts: %d posts, records %s"%[life.posts.size(),c.Awards.chase(c).map(func(row): return row.title)])
