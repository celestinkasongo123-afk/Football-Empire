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
		"GK": offsets = [-22, -42, -5, -12, 4, -14]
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

## What one match teaches. Goals and assists count most, a good rating helps
## and every goal counts, the third and later ones a little less.
static func lesson(minutes: int, goals: int, assists: int, rating: float) -> float:
	if minutes<=0: return 0.0
	var haul := .25*minf(goals,2)+.12*clampf(goals-2,0,1)+.06*maxf(0,goals-3)
	var made := .19*minf(assists,2)+.10*clampf(assists-2,0,1)+.05*maxf(0,assists-3)
	return .07*minutes/90.0+haul+made+.07*maxf(0,rating-6.5)

static func age_squads(c) -> void:
	for team in c.rosters.size():
		for p in c.rosters[team]:
			p.age += 1
			if c.mode == "player" and team == c.club_id and p.number == 10:
				if p.age > 30:
					var decline := clampi(p.age - 30, 1, 4)
					c.skill = maxf(40, c.skill - decline)
					adjust_rating(p, roundi(c.skill))
					p.pace = maxi(20, p.pace - 2)
					p.potential = p.rating
				continue
			if p.age > 36:
				var position: String = p.position
				var number: int = p.number
				p.clear()
				p.merge({"position":position, "number":number, "age":18,
					"name": c.FIRST[c.rng.randi() % c.FIRST.size()] + " " + c.LAST[c.rng.randi() % c.LAST.size()],
					"rating":c.rng.randi_range(58, 72)})
				initialize(p, c.next_id, false)
				preload("res://career/names.gd").settle(p,c.competition_key)
				c.next_id += 1
			else:
				var growth: int = c.rng.randi_range(-1, 2)
				if p.age <= 23 and p.number <= 11:
					growth += 1
				elif p.age > 29:
					growth -= 2
					p.pace = maxi(20, p.pace - 1)
				adjust_rating(p, clampi(p.rating + growth, 44, p.potential))

# Choose an outfield job at creation. The saved profile remains at index nine
# so transfers, shirt changes and legacy saves retain a consistent identity.
const POSITIONS = ["AM","ST","LW","RW","CM","DM","CB","LB","RB"]
const SLOTS = [6,9,8,10,7,5,3,1,4]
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
		"CB","LB","RB": return 0.36
		"DM": return 0.60
		"CM": return 0.85
		_: return 1.0
