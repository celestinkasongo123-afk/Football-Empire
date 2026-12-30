extends RefCounted

const TRAITS := ["pace", "finishing", "passing", "control", "defending", "stamina"]
const NATIONS := ["England", "Brazil", "France", "Japan", "Spain", "Nigeria", "Belgium", "Portugal", "Ghana", "Argentina", "Canada", "Italy"]

# Deterministic expansion from a base player, including on pre-v3 save migration.
# Never consume the match RNG just to add fields.
static func initialize(p: Dictionary, id: int, controlled: bool) -> void:
	p.id = id
	p.fitness = 100
	p.foot = "Left" if id % 4 == 0 else "Right"
	p.nation = NATIONS[(id * 7) % NATIONS.size()]
	p.potential = mini(95, p.rating + maxi(0, 28 - p.age) + (id % 7))
	if controlled:
		p.potential = maxi(91, p.rating)
		p.stage = 1
		p.merge({"height_cm":178, "weight_kg":73, "shirt":10, "birthplace":"Northport"})
	attributes(p)

static func attributes(p: Dictionary) -> void:
	var offsets: Array
	match p.position:
		"GK": offsets = [-14, 1, -4, 0, 2, 0] if p.get("id",0) == 10 else [-22, -42, -5, -12, 4, -14]	# see keeper.gd
		"CB", "DM": offsets = [-4, -20, 0, -6, 6, 4]
		"LB", "RB": offsets = [7, -18, 2, 0, 2, 7]
		"ST": offsets = [2, 7, -8, 2, -24, -3]
		"LW", "RW": offsets = [8, 1, 0, 5, -22, 1]
		_: offsets = [0, -3, 5, 3, -9, 4]
	for i in TRAITS.size():
		var variation: int = ((i + 3) * p.id) % 9 - 4
		p[TRAITS[i]] = clampi(p.rating + offsets[i] + variation, 20, 99)

static func adjust_rating(p: Dictionary, rating: int) -> void:
	var delta: int = rating - p.rating
	p.rating = rating
	for key in TRAITS:
		p[key] = clampi(p[key] + delta, 20, 99)

## Middle half of the overalls outfield players of each age have in FC 27, from
## 17,849 men (see DATA_SOURCES.md). First entry is age 16.
const AGES = [[54,61],[55,61],[55,63],[57,64],[58,65],[60,67],[62,68],[63,70],[64,71],[64,71],[65,72],
	[65,72],[65,72],[65,72],[65,72],[65,72],[65,72],[66,72],[66,73],[66,73],[65,72]]
const YOUNGEST = 16

## A likely overall for a new player of this age. The middle comes up most.
static func roll(age: int) -> int:
	var span: Array = AGES[clampi(age-YOUNGEST,0,AGES.size()-1)]
	return roundi((randi_range(span[0],span[1])+randi_range(span[0],span[1]))*.5)

## What he can become. The young have a career ahead of them.
static func promise(age: int, rating: int) -> int:
	var ceiling := 94.0-(age-16)*1.0 if age<=26 else 84.0-(age-26)*2.0
	return clampi(maxi(roundi(ceiling),rating+(1 if age<31 else 0)),rating,94)

## How fast the created player grows, set by the options.
static var pace := 1.3

## Nobody becomes a world star in one season. The first steps of a season count
## in full, later ones less and less: about nine points for a very good one,
## twelve for a sensational one.
static func room(p: Dictionary, season: int) -> float:
	if not p.has("grown") or p.grown[0] != season: p.grown = [season,0.0]
	return clampf(1.18-p.grown[1]/11.0,.12,1.0)

## What one match teaches. Goals and assists count most, a good rating helps
## and every goal counts, the third and later ones a little less. `craft` is what the
## other work of a position teaches, see career/marks.gd.
static func lesson(minutes: int, goals: int, assists: int, rating: float, craft := 0.0) -> float:
	if minutes<=0: return 0.0
	var haul := .25*minf(goals,2)+.12*clampf(goals-2,0,1)+.06*maxf(0,goals-3)
	var made := .19*minf(assists,2)+.10*clampf(assists-2,0,1)+.05*maxf(0,assists-3)
	return .07*minutes/90.0+haul+made+craft+.07*maxf(0,rating-6.5)

## A year passes for everybody. Young players grow towards their potential, the
## others hold their level until about thirty. Nobody plays for ever: from 33 on
## some stop every summer, goalkeepers two years later. The bench moves up and
## newcomers arrive, about as good as the club has always been, so that leagues
## stay as strong and as young as they were.
static func age_squads(c) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([c.competition_key,c.season,c.club_id,"summer"])
	# Young players who only stood in for a round go back to the bench first.
	for roster in c.rosters:
		for i in 11:
			if not roster[i].has("cover_slot"): continue
			var bench: int = roster[i].cover_slot
			roster[i].erase("cover_slot")
			preload("res://career/graduates.gd").swap_slots(roster,i,bench)
	var levels: Array = _levels(c)
	for team in c.rosters.size():
		var roster: Array = c.rosters[team]
		var gone := []
		# A club that has fallen behind what it usually is works harder on its players.
		var lag: float = levels[team]-roster.slice(0,11).reduce(func(sum,p): return sum+p.rating,0)/11.0
		for p in roster:
			p.age += 1
			if c.mode == "player" and team == c.club_id and p.number == 10:
				if p.age > 30:
					var decline := clampi(p.age - 30, 1, 4)
					c.skill = maxf(40, c.skill - decline)
					adjust_rating(p, roundi(c.skill))
					p.pace = maxi(20, p.pace - 2)
					p.potential = p.rating
				continue
			if dice.randf() < farewell(p): gone.append(p)
			else:
				var step := year_of(p,dice)
				if lag > 0 and p.age <= 29: step += int(dice.randf() < minf(.8,lag*.4))
				elif lag < -.8: step -= int(dice.randf() < minf(.8,(-lag-.8)*.4))
				adjust_rating(p, clampi(p.rating+step, 44, limit(p,levels[team])))
				if p.age > 29: p.pace = maxi(20, p.pace - 1)
		for p in gone: _follow(c,team,roster.find(p),levels[team],dice)
		# The user picks the eleven of the club that the user manages.
		if c.mode == "player" or team != c.club_id or c.background: _promote(c,team)

## Chance to stop after this season, by the age just reached.
static func farewell(p: Dictionary) -> float:
	var age: int = p.age-(2 if p.position == "GK" else 0)
	if age < 34: return .08 if age == 33 else 0.0
	var chance: float = {34:.2,35:.38,36:.55,37:.72,38:.85}.get(age,1.0)
	return chance*(.6 if p.rating >= 82 and age < 39 else 1.0)

## Where the way up ends. Not everybody gets everything out of a talent, and
## invented players without a special gift stay near the level of their club.
static func limit(p: Dictionary, level: float) -> int:
	var top: int = p.potential
	if p.has("uid"): top -= [0,1,2,3,4,5,0][absi(hash(p.id))%7]
	elif not p.has("gift"): top = mini(top,roundi(level)+9)
	return maxi(p.rating,maxi(44,top))

## What a year does to a player who is not controlled by the user.
static func year_of(p: Dictionary, dice: RandomNumberGenerator) -> int:
	var age: int = p.age-(2 if p.position == "GK" else 0)
	var talent := int(p.potential-p.rating >= 9 and (p.has("uid") or p.has("gift")))	# great talents need fewer years
	if age <= 19: return dice.randi_range(1,4)+talent
	if age <= 22: return dice.randi_range(0,3)+int(p.number <= 11)+talent
	if age <= 25: return dice.randi_range(0,2)+talent
	if age <= 29: return int(dice.randf() < .25)-int(dice.randf() < .15)
	if age <= 31: return -int(dice.randf() < .45)
	if age <= 33: return -dice.randi_range(0,2)
	return -dice.randi_range(1,3)

## How good each club usually is: the average of its eleven in the first season,
## followed slowly, so that clubs can rise and fall over many years.
static func _levels(c) -> Array:
	var now: Array = c.rosters.map(func(squad): return squad.slice(0,11).reduce(func(sum,p): return sum+p.rating,0)/11.0)
	if c.legacy.is_empty(): return now
	var old: Array = c.legacy.get("levels",[])
	if old.size() != now.size(): old = now if c.season < 2 else _first(c)
	c.legacy.levels = range(now.size()).map(func(i): return snappedf(lerpf(old[i],now[i],.05),.01))
	return c.legacy.levels

## Careers that are older than this rule look up how good their clubs were when
## the career began, and find back to it over the years.
static func _first(c) -> Array:
	var fresh = c.get_script().new()
	fresh.background = true
	fresh.begin("manager",c.league_id,0,false)
	return fresh.rosters.map(func(squad): return squad.slice(0,11).reduce(func(sum,p): return sum+p.rating,0)/11.0)

## Somebody new for a place in the squad. A place in the eleven goes to the bench
## first, if there is somebody for it.
static func _follow(c, team: int, slot: int, level: float, dice: RandomNumberGenerator) -> void:
	var roster: Array = c.rosters[team]
	var old: Dictionary = roster[slot]
	var own: bool = not c.background and team == c.club_id
	if own or old.rating >= 84 and not c.background:
		c.Legacy.ready(c)
		c.Legacy._story(c,"%s retires at the age of %d."%[old.name,old.age])
	if slot < 11 and (c.mode == "player" or not own):
		var cover: Array = preload("res://career/registrations.gd").COVER.get(old.position,[old.position])
		var best := -1
		for i in range(11,roster.size()):
			var p: Dictionary = roster[i]
			if p == old or p.position not in cover or (p.position == "GK") != (old.position == "GK"): continue
			if p.rating >= level-7 and (best < 0 or p.rating > roster[best].rating): best = i
		if best > 0:
			_swap(roster,slot,best)
			slot = best
	var place := slot+1
	var position: String = preload("res://career/keeper.gd").role(c,slot) if own else c.ROLES[slot]
	var p := {}
	var shirt = old.get("shirt",null)
	if slot < 11: p = {"age":dice.randi_range(20,25),"rating":clampi(roundi(level+dice.randf_range(-3,3)),46,90)}
	else: p = {"age":dice.randi_range(18,20),"rating":clampi(roundi(level-dice.randf_range(6,14)),45,80)}
	p.merge({"position":position,"number":place,"name":"?"})
	var id: int = c.next_id
	c.next_id += 1
	old.clear()
	old.merge(p)
	initialize(old,id,false)
	# Most become as good as the club, some better, a few much better.
	var hope: float = level+dice.randf_range(-3,8)
	var gift: bool = dice.randf() < (.11 if level >= 76 else .04 if level >= 72 else .02)
	if gift: hope = maxf(hope,dice.randf_range(87,95))
	old.potential = clampi(roundi(maxf(hope,old.rating+1)),old.rating,95)
	if gift: old.gift = true
	attributes(old)
	if shirt != null and slot < 11: old.shirt = shirt
	preload("res://career/names.gd").settle(old,c.competition_key)
	if old.name == "?": old.name = c.FIRST[dice.randi()%c.FIRST.size()]+" "+c.LAST[dice.randi()%c.LAST.size()]

## Two players change places. A place decides about number and position.
static func _swap(roster: Array, a: int, b: int) -> void:
	var one: Dictionary = roster[a]
	roster[a] = roster[b]
	roster[b] = one
	for i in [a,b]: roster[i].number = i+1
	var role: String = roster[a].position
	roster[a].position = roster[b].position
	roster[b].position = role

## Reserves who have become better than the first choice in their position start.
static func _promote(c, team: int) -> void:
	var roster: Array = c.rosters[team]
	for i in range(11,roster.size()):
		for slot in 11:
			if c.mode == "player" and team == c.club_id and slot == 9: continue
			if roster[slot].position == roster[i].position and roster[i].rating >= roster[slot].rating+2:
				_swap(roster,slot,i)
				break

# Choose an outfield job at creation. The saved profile remains at index nine
# so transfers, shirt changes and legacy saves retain a consistent identity.
const POSITIONS = ["AM","ST","LW","RW","CM","DM","CB","LB","RB","GK"]
const SLOTS = [6,9,8,10,7,5,3,1,4,0]
# Where each of the first eleven squad places lines up. Squad order is GK RB LB
# CB CB DM RW CM ST AM LW. Pitch spots run from left to right in every line.
const PLACES = [0,4,1,2,3,5,10,7,9,6,8]

## Pitch spot of a squad place. The created player's position takes its spot and
## whoever stood there moves to the spot that is left over.
static func place(index: int, own := 9, spot := 6) -> int:
	if index>=11: return index
	if index==own: return spot
	return PLACES[own] if PLACES[index]==spot else PLACES[index]

static func role_slot(position: String) -> int:
	var index = POSITIONS.find(position)
	return SLOTS[index] if index>=0 else PLACES[9]

static func goal_share(position: String) -> float:
	match position:
		"ST": return 1.4
		"GK": return 0.0
		"CB","LB","RB": return 0.36
		"DM": return 0.60
		"CM": return 0.85
		_: return 1.0
