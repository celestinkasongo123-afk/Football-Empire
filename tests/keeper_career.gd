extends SceneTree
# The career of a goalkeeper: squads, growth, transfers, loans, academy, countries, saves.
const Career = preload("res://career/career.gd")
const Keeper = preload("res://career/keeper.gd")
var c

class Board:
	var mode := "player"
	var STAR := 9
	var controlled := 9
	var role_slot := 6
	var camera_name := ""
	var lineup := []
	var stats := []

func _initialize():
	placed()
	seasons()
	moves()
	youth()
	taken_over()
	figures()
	print("Goalkeeper career: squads, seasons, moves, youth, real players and figures")
	quit()

func start(stage := 1, club := 4, age := -1, rating := -1):
	c = Career.new()
	c.slot = 0
	c.begin("player",Career.Universe.ids.find("en.1"),club,false)
	c.set_origin(stage,"Right","England","GK",age,rating)

## One goalkeeper in goal and one behind, everywhere and always.
func sound(where: String):
	for state in [c]+c.world.values():
		for n in state.rosters.size():
			var team: Array = state.rosters[n]
			var own: bool = state is Object and n == c.club_id
			assert(team.size() == 18,where)
			var keepers := range(11).filter(func(i): return team[i].position == "GK")
			assert(keepers == ([9] if own else [0]),"%s: goalkeepers at %s of club %d"%[where,keepers,n])
			assert(range(11,18).any(func(i): return team[i].position == "GK"),"%s: nobody behind at club %d"%[where,n])
			for i in 18: assert(team[i].number == i+1,"%s: number %d at %d"%[where,team[i].number,i])
	assert(c.squad()[9].id == 10 and c.squad()[9].position == "GK",where)
	var ids := {}
	for state in [c]+c.world.values(): for team in state.rosters: for p in team:
		assert(not ids.has(p.id),"%s: %s twice"%[where,p.name])
		ids[p.id] = true

func placed():
	start()
	sound("start")
	var p: Dictionary = c.squad()[9]
	assert(p.shirt == 1 and p.height_cm > 180)
	# Six abilities around the overall, under their own names.
	for key in Career.Development.TRAITS: assert(absi(int(p[key])-int(p.rating)) <= 19,"%s %d"%[key,p[key]])
	assert(Keeper.label(p,"finishing") == "Diving" and Keeper.label(c.squad()[5],"finishing") == "Finishing")
	assert(c.objective() >= 5 and "clean sheets" in c.objective_text())
	assert(c.match_plan().reserve == 11)
	# In the match the goalkeeper is first.
	var game := Board.new()
	game.lineup = c.match_squads().duplicate(true)
	Keeper.board(game)
	assert(game.STAR == 0 and game.lineup[0].id == 10 and game.lineup[9].position != "GK" and game.lineup[11].position == "GK")
	for i in 22: game.stats.append({"n":i})
	assert(Keeper.ledger(game)[9].n == 0 and Keeper.ledger(game)[0].n == 9 and Keeper.ledger(game)[15].n == 15)

func seasons():
	start(2,8)
	var began: float = c.skill
	for round_no in 38*2:
		if c.week%3 == 0: c.train([4,1,6,5,7][round_no%5],false)
		c.simulate()
		if round_no%9 == 0: sound("season %d round %d"%[c.season,c.week])
	assert(c.season == 3)
	var row: Dictionary = c.legacy.lifetime[10]
	assert(row.apps > 45 and row.goals == 0 and row.clean > 8 and row.saves > 70,str(row))
	assert(row.total_rating/row.apps > 6.1 and row.total_rating/row.apps < 7.7,str(row.total_rating/row.apps))
	assert(c.season_log.size() == 2 and c.season_log[0].clean > 3 and c.season_log[0].saves > 30,str(c.season_log[0]))
	assert(c.skill > began,"%f %f"%[began,c.skill])
	var k := Keeper.book(c)
	assert(k.all.apps >= row.apps and k.all.clean >= row.clean and k.all.saves >= row.saves)
	assert(c.squad()[9].journal.any(func(line): return "clean sheet" in line))
	# Other goalkeepers have figures as well.
	assert(c.legacy.lifetime.values().filter(func(r): return r.position == "GK" and r.get("saves",0) > 50).size() >= 10)
	print("Two seasons: %d matches, %d clean, %d saves, %d conceded, average %.2f, overall %.1f to %.1f"%[row.apps,row.clean,row.saves,row.conceded,row.total_rating/row.apps,began,c.skill])

func moves():
	start(2,3)
	# A move within the league and back into another squad.
	c.offers = [{"club":7,"wage":5000,"years":2,"bonus":1000,"fee":10000,"fit":9}]
	c.signed = false
	var first: int = c.squad()[11].id
	var theirs: int = c.rosters[7][0].id
	assert(c.accept_offer(0))
	sound("transfer")
	assert(c.club_id == 7 and c.rosters[3][0].id == theirs and c.rosters[3][11].id == first)
	# A loan there and back.
	c.signed = false
	c.trust = 60
	var hosts: Array = c.Pathway.hosts(c)
	if hosts.is_empty():
		c.skill = 88.0
		hosts = c.Pathway.hosts(c)
	assert(hosts.size() > 0)
	c.Pathway.loan(c,hosts[0])
	sound("loan")
	c.Pathway.recall(c)
	sound("recall")
	assert(c.club_id == 7)
	# To another country.
	c.signed = false
	c.skill = 90.0
	c.squad()[9].rating = 90
	c.squad()[9].age = 24
	var gone := false
	for key in ["es.1","de.1","it.1","fr.1"]:
		for n in c.world[key].rosters.size():
			c.world[key].budgets[n] = 900000000
			if c.Universe.terms(c,key,n).is_empty(): continue
			gone = c.Universe.move(c,key,n)
			break
		if gone: break
	assert(gone,str(c.Universe.assessment(c,"es.1",3)))
	sound("abroad")
	for n in 6: c.simulate()
	sound("rounds abroad")
	# Saved and opened again.
	c._save()
	var again = Career.new()
	assert(again.resume("player"))
	c = again
	sound("opened again")
	assert(Keeper.book(c).all.apps >= 1)
	# At the end they look after a team, which is a normal one again.
	c.squad()[9].age = 36
	var coach = c.retire_to_management()
	assert(coach != null and coach.squad()[0].position == "GK" and coach.squad()[9].position != "GK" and coach.squad()[0].number == 1)

func youth():
	start(0,5,16,60)
	var Academy = preload("res://career/academy.gd")
	assert(Academy.active(c))
	var side: Array = Academy.side(c,c.club_id)
	assert(side[9].id == 10 and side[0].position != "GK" and side.filter(func(p): return p.position == "GK").size() == 1)
	for n in 14: c.simulate()
	sound("academy")
	var r: Dictionary = Academy.record(c)
	assert(r.apps >= 10 and r.get("saves",0) > 10 and r.merit > 12,str([r.apps,r.get("saves",0),r.merit]))
	assert(r.goals == 0)
	# A programme with the number one of the club.
	var Pool = preload("res://career/prospects.gd")
	assert(Pool.mentor(c,0).position == "GK" and Pool.tracks(c)[0][0] == "Shot stopper")
	Pool.start(c,r,0)
	for n in 3: c.simulate()
	assert(r.has("last_session") and r.last_session.games <= 3 and r.last_session.progress >= 3,str(r.get("last_session")))
	# Youth teams of the country and the club.
	var Youth = preload("res://career/youth.gd")
	for t in Youth.edition(c).values():
		var me: String = Youth.mine(c,t)
		if me == "" or me not in t.clubs: continue
		var eleven: Array = Youth.side(c,t,me,true)
		assert(eleven[9].id == 10 and eleven.filter(func(p): return p.position == "GK").size() == 1,t.name)
	# On trial somewhere else, and for the country.
	assert(c.Contract.trial_side(c,2).filter(func(p): return p.position == "GK").size() == 1)
	assert(preload("res://career/cups.gd").national_side(c,"England",true).filter(func(p): return p.position == "GK").size() == 1)

func taken_over():
	c = Career.new()
	c.begin("player",Career.Universe.ids.find("en.1"),1,false)
	var who: String = c.squad()[0].name
	assert(c.Registrations.take_over(c,0) if "Registrations" in c else preload("res://career/registrations.gd").take_over(c,0))
	assert(c.squad()[9].name == who and c.squad()[9].position == "GK")
	sound("a real goalkeeper")
	for n in 5: c.simulate()
	sound("rounds with a real goalkeeper")

func figures():
	# A clean sheet and saves are worth more than a bad day, and the same match is always the same.
	var good := Keeper.guess(5,2,0,80)
	assert(good.hash() == Keeper.guess(5,2,0,80).hash())
	var sums := [0.0,0.0]
	for n in 400:
		sums[0] += Keeper.guess(n,1,0,75).rating/400
		sums[1] += Keeper.guess(n,0,3,75).rating/400
	assert(sums[0] > 7.1 and sums[0] < 8.0 and sums[1] > 5.0 and sums[1] < 6.1,str(sums))
	assert(Keeper.lesson({"minutes":90,"conceded":0,"saves":4,"rating":7.8}) > 2*Keeper.lesson({"minutes":90,"conceded":3,"saves":2,"rating":5.8}))
	assert(Keeper.lesson({"minutes":0}) == 0.0)
