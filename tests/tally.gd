extends SceneTree
# Goals and assists in every competition: the sums, the target, old careers and where they stand.
const Career = preload("res://career/career.gd")
const Tally = preload("res://career/tally.gd")
const U = preload("res://career/universe.gd")
func _initialize(): call_deferred("run")

func begin(position := "ST", rating := 84, age := 23, league := "en.1", team := 0):
	var c = Career.new()
	c.use_new_slot("player")
	c.begin("player",U.ids.find(league),team,false)
	c.set_origin(2,"Right","England",position,age,rating)
	c.squad()[9].name = "Marlon Reed"
	c.trust = 85
	return c

func sums(rows: Array) -> Array: return ["goals","assists"].map(func(f): return rows.reduce(func(n,r): return n+r[f],0))

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	var a = preload("res://main.tscn").instantiate()
	root.add_child(a)
	await process_frame
	var c = begin()
	assert(Tally.rows(c).is_empty() and Tally.total(c).goals==0 and c.progress()==0)
	for n in 20: c.simulate()
	_season(c)
	await _pages(a,c)
	_keeper()
	_academy()
	print("Tally: league, cups, country and academy in one sum, season and career, the target, milestones, goalkeepers and the pages passed")
	quit()

func _season(c):
	# The book of the season counts on its own. Both have to come to the same.
	var rows: Array = Tally.rows(c)
	var t: Dictionary = Tally.total(c)
	var book: Array = c.Chronicle.of(c).rows
	assert(sums(book)==[t.goals,t.assists],str([sums(book),t]))
	assert(book.size()==t.apps,str([book.size(),t.apps]))
	assert(rows[0].kind=="league" and rows[0].goals==c.season_goals and rows.size() >= 2)
	assert(t.goals+t.assists > c.season_goals+c.season_assists or rows.slice(1).all(func(r): return r.goals+r.assists==0))
	# One of each by hand: a cup goal counts at once, for the sum, the target and the career.
	var Tour = preload("res://career/tournaments.gd")
	var cup: Dictionary = Tour.edition(c).values()[0]
	var before: int = c.progress()
	var ever: Dictionary = Tally.total(c,Tally.EVER)
	var roads: int = c.Milestones.now(c,"goals") if "Milestones" in c else preload("res://career/milestones.gd").now(c,"goals")
	cup.lines.append({"player_id":10,"appeared":true,"goals":2,"assists":1,"title":false,"season":1,"week":c.week,"opponent":"X","gf":2,"ga":0,"club":c.club,"stage":"","won":true,"rating":8.0})
	assert(c.progress()==before+3 and Tally.total(c).goals==t.goals+2 and Tally.total(c,Tally.EVER).goals==ever.goals+2)
	assert(preload("res://career/milestones.gd").now(c,"goals")==roads+2)
	# Somebody who was not on the pitch has nothing from it.
	cup.lines.append({"player_id":10,"appeared":false,"goals":0,"assists":0,"title":false,"season":1,"week":c.week,"opponent":"X","gf":0,"ga":0,"club":c.club,"stage":"","won":false})
	assert(Tally.total(c).apps==t.apps+1)
	# Goals for the country are in the sum, but not in the target of the club.
	var all: Dictionary = Tally.total(c)
	var own: Dictionary = Tally.total(c,-1,true)
	var abroad: Array = Tally.rows(c).filter(func(r): return r.kind=="nation")
	assert(all.goals-own.goals==sums(abroad)[0])
	assert(Tally.total(c,7).apps==0)
	# A past season keeps its cups.
	c.season_log.append({"season":1,"club":c.club,"goals":9,"assists":4,"rank":3})
	c.season += 1
	c.season_goals = 0
	c.season_assists = 0
	assert(Tally.total(c,1).goals==9+all.goals-rows[0].goals and Tally.total(c).goals==0)
	c.season -= 1
	c.season_log.clear()
	c.season_goals = rows[0].goals
	c.season_assists = rows[0].assists
	# Saved and opened again.
	c._save()
	var again = Career.new()
	again.slot = c.slot
	assert(again.resume("player") and Tally.total(again)==Tally.total(c))

func _pages(a, c):
	a.career = c
	a.hub()
	var t: Dictionary = Tally.total(c)
	var tiles: Array = a.canvas.get_children().filter(func(b): return b is Button and "all competitions this season" in b.accessibility_name)
	assert(tiles.size()==1 and tiles[0].accessibility_name.begins_with("%d goals, %d assists"%[t.goals,t.assists]))
	tiles[0].pressed.emit()
	await process_frame
	assert(a.page=="season")
	a.season_ui.totals(a,true)
	await process_frame
	a.season_ui.open(a)
	a.hub("Results")
	assert(a.canvas.get_children().any(func(b): return b is Button and "title" in b and b.title=="YOUR SEASON" and b.note==Tally.short(c)))
	a.hub("Season")
	await process_frame

func _keeper():
	var c = begin("GK",80)
	for n in 12: c.simulate()
	var t: Dictionary = Tally.total(c)
	assert(t.saves==c.Keeper.book(c).year.saves and t.clean==c.Keeper.book(c).year.clean,str([t,c.Keeper.book(c).year]))

func _academy():
	var c = begin("CM",58,16,"es.1",3)
	c.squad()[9].stage = 0
	for n in 8: c.simulate()
	var t: Dictionary = Tally.total(c)
	assert(t.apps >= preload("res://career/academy.gd").record(c).apps and Tally.rows(c).all(func(r): return r.kind!="league"))
