extends RefCounted
const Inbox=preload("res://career/inbox.gd")
const Terms=preload("res://career/terms.gd")
const Pathway=preload("res://career/pathway.gd")
const Contract=preload("res://career/contract.gd")
const Medical=preload("res://career/medical.gd")
const Life = preload("res://career/life.gd")
const Awards = preload("res://career/awards.gd")
const Prizes = preload("res://career/prizes.gd")
const Office = preload("res://career/office.gd")
const Scouts = preload("res://career/scouts.gd")
const Story = preload("res://career/story.gd")
const Skills = preload("res://career/skills.gd")
const Week = preload("res://career/week.gd")
const Farewell = preload("res://career/farewell.gd")
const Keeper = preload("res://career/keeper.gd")
const Roles = preload("res://career/roles.gd")
const Flair = preload("res://career/flair.gd")
const Saga = preload("res://career/saga.gd")

const Development = preload("res://career/development.gd")
const Marks = preload("res://career/marks.gd")
const Market = preload("res://career/market.gd")
const Storage = preload("res://career/storage.gd")
const Legacy = preload("res://career/legacy.gd")
const Talks = preload("res://career/talks.gd")
const Chronicle = preload("res://career/chronicle.gd")
const Tally = preload("res://career/tally.gd")
const Interest = preload("res://career/interest.gd")
const Legend = preload("res://career/legend.gd")
const Eleven = preload("res://career/eleven.gd")
const Place = preload("res://career/place.gd")
const Arrival = preload("res://career/arrival.gd")
const Milestones = preload("res://career/milestones.gd")
const Sharpness = preload("res://career/sharpness.gd")
const WingPlay = preload("res://career/wing_play.gd")

const LEAGUES := ["Crown League", "Solano League", "Alpine League"]
const DIVISIONS := [
	["Northport FC", "Eastmere City", "Westbay United", "Redgate", "Kingston Vale",
		"Hillford", "Haven Athletic", "Stonemill", "Ashfield Town", "Oakbridge", "Riverside", "Crest Albion"],
	["Puerto Brisa", "Monte Azul", "CD Lucero", "Costa Dorada", "Valle Norte", "Solmar CF",
		"Roca Blanca", "Unión del Sol", "Bahía Verde", "Villa Cielo", "Real Encina", "Río Largo"],
	["FC Eisental", "Steinbruck", "Rotwald 04", "SV Falkenau", "Adlerheim", "Blauhof",
		"FC Nordfels", "Lindenberg", "Grünstadt", "Wolfsgrat", "Seeburg 09", "Bergtal SC"]
]
const FIRST := ["Andre", "Elias", "Tyler", "Lucas", "Nico", "Mateo", "Rui", "Dan", "Victor",
	"Marcel", "Idris", "Ash", "Kai", "Musa", "Marco", "Sami", "Luis", "Noah", "Joel"]
const LAST := ["Reed", "Ortiz", "Silva", "Werner", "Mensah", "Kim", "Diop", "Leal", "Frost",
	"Yamada", "Okeke", "Mills", "Barros", "Vega", "Berg", "Dube", "Costa", "Chen", "Abbas", "Rossi",
	"Scott", "Ruiz", "Petrov"]
const ROLES := ["GK","RB","LB","CB","CB","DM","RW","CM","ST","AM","LW","GK","CB","RB","CM","DM","ST","LW"]
const ROUNDS := 22 # v1–3 fixture count
const Universe = preload("res://career/universe.gd")
const Selection = preload("res://career/selection.gd")
var youth := []
var cups := {}
var manager_name := ""
var background := false
var world := {}
var competition_key := ""
var registrations := []

func _init():
	Universe.load_data(LEAGUES,DIVISIONS)

func rounds() -> int:
	return (CLUBS.size()-1)*2

func match_plan():
	return Selection.plan(self) if mode=="player" else {"role":"Starter","minutes":90,"position":""}

func kit_id(local):
	return Universe.offsets[league_id]+local

const FIELDS := ["mode","league_id","world","competition_key","registrations","season","week","skill","tactic","history","goals","assists","trained",
	"records","results","rosters","table","seed_state","archive",
	"season_goals","season_assists","targets_met","titles","season_log","target_met",
	"legacy","club_id","offers","wage","years","earnings","trust","fitness","form","transfers",
	"deals","signed","next_id","budgets","manager_name","cups","youth"]
const DEFAULT_PROFILE := {"skin":0, "hair":0, "boots":2, "style":0}
# Optional looks added after the original four fields, with their sizes.
const LOOKS := {"run_style":5,"physique":5,"cut":33,"boot":6,"beard":19,"look":12,"hair_colour":15,"shade":10,"eyes":4,"tips":15,
	"beard_colour":15,"headband":5,"ankle_tape":5,"boot_style":4,"boot_tone":16,"boot_accent":16,"sleeves":3,"shirt_fit":3,"sock_height":3,"tuck":2,"wrist":3,"print_name":3,"neck_ink":5,"arm_ink":4}
# Amounts from -1 to 1, and the face sliders as a list of them.
const LOOK_AMOUNTS := ["brows", "lines", "recede"]
const LOOK_SLIDERS := 25
const PLAYMAKER := 0
const FINISHER := 1
const SPRINTER := 2

var season_goals := 0
var season_assists := 0
var targets_met := 0
var titles := 0
var season_log: Array = []
var target_met := false

var league_id := 0
var CLUBS: Array:
	get:
		return Universe.groups[league_id]
var club: String:
	get:
		return CLUBS[club_id]
var legacy: Dictionary = {}
var club_id := 0
var offers: Array = []
var wage := 5000
var years := 2
var earnings := 0
var trust := 55
var fitness := 100
var form := 6.5
var transfers: Array = []
var deals: Array = []
var budgets: Array = []
var signed := false
var next_id := 217
var mode := ""
var season := 1
var week := 1
var skill := 67.0
var tactic := 0
var history: Array = []
var goals := 0
var assists := 0
var trained := false
var records: Array = []
var results: Array = []
var save_error := false
var rosters: Array = []
var table: Array = []
var seed_state := 0
var archive: Array = []
var weekly := []	# the mark of everybody who played in the round that is being booked. Not saved.
var sheet := {}	# who scored in the round that is being booked, by club. Not saved.
var rng := RandomNumberGenerator.new()

func begin(kind: String, league: int = 0, team: int = 0, save_now := true) -> void:
	assert(kind in ["manager","player"])
	assert(league in range(Universe.groups.size()) and team in range(Universe.groups[league].size()))
	mode = kind
	manager_name = ""
	youth = []
	cups = {}
	legacy = {}
	league_id = league
	club_id = team
	competition_key = Universe.ids[league]
	registrations = Universe.lists[league].duplicate()
	world = {} if background else Universe.create(self)
	next_id = CLUBS.size()*ROLES.size()+1 + (1000000*(league_id+1) if background else 0)
	wage = 5000
	years = 2
	earnings = 0
	trust = 55
	fitness = 100
	form = 6.5
	transfers = []
	deals = []
	signed = false
	season = 1
	week = 1
	tactic = 0
	goals = 0
	assists = 0
	trained = false
	history = []
	records = []
	archive = []
	targets_met = 0
	titles = 0
	season_log = []
	_reset_objective()
	results = []
	rosters = []
	rng.seed = 481516 + league_id
	for i in CLUBS.size():
		var roster := []
		var base := rng.randi_range(63, 78)
		for j in ROLES.size():
			var id: int = kit_id(i) * ROLES.size() + j
			roster.append({
				"name": FIRST[id % FIRST.size()] + " " + LAST[(id * 9) % LAST.size()],
				"number": j + 1, "age": rng.randi_range(18, 33), "position": ROLES[j],
				"rating": base + rng.randi_range(-6, 7)
			})
		rosters.append(roster)
	skill = 67.0 if mode == "player" else _strength(club_id)
	if mode == "player":
		squad()[9].rating = int(skill)
		squad()[9].age = 18
		squad()[9].merge(DEFAULT_PROFILE)
	_initialize_rosters()
	preload("res://career/registrations.gd").apply(self)
	budgets = Market.initial_budgets(self)
	_reset_table()
	Market.windows(self)
	if save_now:
		_save()

func _initialize_rosters() -> void:
	for i in rosters.size():
		for j in rosters[i].size():
			var id: int = i * ROLES.size() + j + 1 + (1000000*(league_id+1) if background else 0)
			# Swap IDs with the first club's number ten so the user always starts with ID 10.
			if mode == "player" and j == 9:
				if i == club_id:
					id = 10
				elif i == 0:
					id = club_id * ROLES.size() + 10
			Development.initialize(rosters[i][j], id, mode == "player" and id == 10)

func set_origin(stage: int, foot: String, nation: String, position: String = "AM", age := -1, rating := -1) -> void:
	if mode != "player" or not history.is_empty() or signed:
		return
	var profile: Dictionary = squad()[9]
	profile.position = position if position in Development.POSITIONS else "AM"
	profile.stage = clampi(stage, 0, 2)
	profile.foot = "Left" if foot == "Left" else "Right"
	profile.nation = nation.strip_edges().left(32) if not nation.strip_edges().is_empty() else "England"
	profile.age = [16,18,25][profile.stage]
	profile.potential = [94,91,86][profile.stage]
	skill = [60.0,67.0,78.0][profile.stage]
	profile.rating = roundi(skill)
	Development.attributes(profile)
	wage = [1000,5000,20000][profile.stage]
	trust = [35,55,76][profile.stage]
	if age >= Development.YOUNGEST:
		# Any age, with the overall that was rolled for it.
		profile.age = age
		skill = float(rating if rating > 0 else Development.roll(age))
		profile.rating = roundi(skill)
		profile.potential = Development.promise(age, profile.rating)
		Development.attributes(profile)
		if profile.stage > 0:
			wage = maxi(1000, Market.salary(self, club_id))
			trust = clampi(52 + age - 18, 52, 68)
	if profile.position == "GK":
		Keeper.enlist(self)
		profile.merge({"height_cm":188,"weight_kg":82,"shirt":1},true)
	Market.recruit(self)
	_save()

func accept_offer(index: int,years_requested=0,incentive=false) -> bool:
	if not Market.accept(self,index,years_requested,incentive):
		return false
	_save()
	return true

func renew() -> bool:
	if not Contract.can_talk(self) or Contract.begin(self).status!="Open":
		return false
	return Contract.extend(self,Contract.lengths(self).back())

func _reset_table() -> void:
	table = []
	for team in CLUBS:
		table.append({"name":team, "played":0, "gd":0, "pts":0, "wins":0, "draws":0,
			"losses":0, "gf":0, "ga":0})

func squad() -> Array:
	return rosters[club_id]

func standings() -> Array:
	var rows := table.duplicate(true)
	rows.sort_custom(func(a, b):
		for key in ["pts", "gd", "gf"]:
			if a[key] != b[key]:
				return a[key] > b[key]
		return a.name < b.name)
	return rows

# Rotate all clubs except the first. Reverse venue on the return leg.
func fixtures(round_no: int = week) -> Array:
	var games = []
	for item in Universe.fixtures(league_id,round_no):
		var pair = item.slice(0,2)
		if club_id in pair: games.push_front(pair)
		else: games.append(pair)
	return games

func opponent_id(round_no: int = week) -> int:
	var pair: Array = fixtures(round_no)[0]
	return pair[0] + pair[1] - club_id

func opponent() -> String:
	return CLUBS[opponent_id()]

func match_date(round_no: int = week) -> String:
	var start := Time.get_unix_time_from_datetime_dict({"year":2025 + season, "month":8, "day":8})
	var date := Time.get_date_dict_from_unix_time(start + Universe.spacing(league_id) * 86400 * (round_no - 1))
	if not Universe.schedule[league_id].is_empty():
		var iso = Universe.schedule[league_id][round_no-1].filter(func(f):return club_id in f)[0][2]
		date = Time.get_datetime_dict_from_datetime_string(iso,false)
		date.year += season-1
	const MONTHS := ["Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"]
	return "%02d %s %d" % [date.day, MONTHS[date.month-1], date.year]

func set_tactic(value: int) -> void:
	tactic = clampi(value, -1, 1)
	_save()

func customize(name: String, skin: int, hair: int, boots: int, style: int) -> void:
	if mode != "player":
		return
	var profile: Dictionary = squad()[9]
	var clean := name.strip_edges().left(24)
	if not clean.is_empty():
		profile.name = clean
	profile.skin = clampi(skin, 0, 3)
	profile.hair = clampi(hair, 0, 3)
	profile.boots = clampi(boots, 0, 3)
	profile.style = clampi(style, PLAYMAKER, SPRINTER)
	profile.created = true
	_save()

func _reset_objective() -> void:
	season_goals = 0
	season_assists = 0
	target_met = false

# The target stays fixed for the season, even when training improves skill.
func objective() -> int:
	if Keeper.mine(self): return maxi(2,roundi(mini(7+season,14)*rounds()/38.0))
	if mode == "player":
		return roundi(mini(8 + season * 2, 20)*Development.goal_share(Roles.aim(self)))
	return mini(26 + season * 2, 42)

## What counts for the club counts for the target, in every competition.
func progress() -> int:
	if mode != "player": return table[club_id].pts
	var t: Dictionary = Tally.total(self,-1,true)
	return t.clean if Keeper.mine(self) else t.goals + t.assists

## Every way to the season target: [what, so far, needed]. One of them is enough.
func aims() -> Array:
	var out := [["clean sheets" if Keeper.mine(self) else "goals and assists" if mode == "player" else "league points",progress(),objective()]]
	if mode == "player" and not Keeper.mine(self) and not rosters.is_empty(): out.append_array(Marks.aims(self))
	return out

func objective_text() -> String:
	if target_met:
		return "Season target reached   •   OVR bonus applied"
	var unit := "clean sheets" if Keeper.mine(self) else "goals + assists" if mode == "player" else "league points"
	return "Season target   %d / %d %s   •   +1 OVR (max 99)" % [progress(), objective(), unit]

func _check_objective() -> void:
	if not target_met and aims().any(func(aim): return aim[1] >= aim[2]):
		target_met = true
		targets_met += 1
		skill = minf(99.0, skill + 1.0)
		if mode == "player":
			squad()[9].potential = maxi(squad()[9].potential, ceili(skill))
			Development.adjust_rating(squad()[9], roundi(skill))

func train(focus: int = 0, keep := true) -> void:
	if trained or focus not in range(8):
		return
	# Injured players only recover.
	if mode=="player" and Medical.injured(squad()[9]) and focus!=4: return
	trained = true
	if mode == "player":
		var p: Dictionary = squad()[9]
		if focus == 4:
			fitness = mini(100, fitness + 30)
		else:
			fitness = maxi(45, fitness - (5 if focus == 0 else 9))
			trust = mini(100, trust + 2)
			if focus != 0:
				var trait_name: String = ["", "finishing", "passing", "pace", "", "control", "defending", "stamina"][focus]
				p[trait_name] = maxi(p[trait_name], mini(mini(99, p.potential + 4), p[trait_name] + (2 if Talks.taught(self,trait_name) else 1)))
			_improve(0.32 if focus == 0 else 0.18)
		p.fitness = fitness
	else:
		_improve(0.22)
	if keep: _save()

## Somebody with a routine trains the same thing every round, and rests when tired.
func _routine() -> void:
	if mode != "player" or background: return
	var focus: int = squad()[9].get("routine",-1)
	if focus >= 0: train(focus if fitness >= 66 else 4,false)

func _improve(gain: float) -> void:
	var cap := 99.0
	var p := {}
	if mode == "player":
		p = squad()[9]
		cap = maxf(skill, p.potential)
		gain *= clampf((32.0 - p.age) / 12.0, 0.15, 1.0) * (0.7 + 0.3 * fitness / 100.0) * Development.pace
		gain *= Development.room(p,season) * Sharpness.lesson(self)
	# The last steps are the hardest.
	var next := skill + gain * clampf(pow((100 - skill) / 30, 1.6), 0.05, 1.0)
	if mode == "player": p.grown[1] += maxf(0, minf(cap, next) - skill) / Development.pace * 1.3
	if mode == "player" and next > cap and squad()[9].age < 31:
		# Whoever keeps performing at his limit slowly raises it.
		var pro: Dictionary = squad()[9]
		pro.beyond = pro.get("beyond",0.0) + (next - cap) * 0.35
		if pro.beyond >= 1.0 and pro.potential < 99:
			pro.beyond -= 1.0
			pro.potential += 1
	skill = minf(cap, next)
	if mode == "player":
		Development.adjust_rating(squad()[9], roundi(skill))

## Growth from a played cup, international or trial match.
func learn(line: Dictionary) -> void:
	if mode != "player": return
	Skills.learn(self,line)
	if not Keeper.mine(self): Marks.book(self,line)
	_improve(Keeper.lesson(line) if Keeper.mine(self) else Development.lesson(line.get("minutes",90),line.goals,line.assists,line.get("rating",6.5),Marks.craft(line,Roles.today(self))))

func _strength(team: int) -> float:
	var sum := 0
	var roster: Array = rosters[team]
	if not background and roster.any(Medical.out):
		# The team that can really be fielded.
		roster = Medical.arranged(self,team)
		if mode=="player" and team==club_id and Medical.out(roster[9]): roster[9] = roster[match_plan().reserve]
	for i in 11:
		sum += int(roster[i].rating)
	return sum / 11.0

func _score(team: int, rival: int, at_home: bool) -> int:
	var chance := 0.15 if at_home else 0.13
	chance += (_strength(team) - _strength(rival)) * 0.004
	if club_id in [team, rival]:
		chance += tactic * 0.024
		if mode == "manager":
			chance += (skill - 70.0) * (0.002 if team == club_id else -0.002)
		elif team == club_id:
			chance += 0.004 * (form - 6.5) + 0.0004 * (fitness - 90)
	var count := 0
	for attempt in 10:
		if rng.randf() < clampf(chance, 0.04, 0.33):
			count += 1
	return count

func simulate(academy_score:Array=[]) -> void:
	Week.finish(self)
	var pair: Array = fixtures()[0]
	var other: int = opponent_id()
	var scored := _score(club_id, other, pair[0] == club_id)
	var conceded := _score(other, club_id, pair[1] == club_id)
	var personal := 0
	var created := 0
	if mode == "player":
		# Playmakers create more goals, finishers score more, sprinters split the two.
		var involvement := (skill + Sharpness.boost(self)) * clampf((trust + 150) / 205.0, 0.75, 1.18) / 200.0
		involvement *= 1.0+Skills.total(self)*.004
		var day: Dictionary = match_plan()
		involvement *= Development.goal_share(day.position)*day.minutes/90.0
		# Strikers finish, midfielders set up, and a style of play moves it a little.
		var scoring_share: float = {"ST":.68,"LW":.56,"RW":.56,"AM":.46}.get(day.position,.42) + [-.14,.12,0.0][squad()[9].style]
		for i in scored:
			var roll := rng.randf()
			if roll < scoring_share * involvement:
				personal += 1
			elif roll < involvement:
				created += 1
	advance(scored, conceded, personal, created, [], academy_score)

func advance(home: int, away: int, personal: int, created: int, stats: Array = [], academy_score:Array=[]) -> void:
	# The books of the clubs are opened before this match is in any of the figures.
	if Legend.active(self): Legend.of(self)
	var day: Dictionary = match_plan()
	var minutes: int = stats[9].get("minutes",90) if stats.size()==22 else day.minutes
	var places: Dictionary = stats[9].get("places",{}) if stats.size()==22 else {}
	if places.is_empty(): places = {day.position:minutes}
	var played_rating := 6.0
	var hands := {}	# the figures of a goalkeeper
	if Keeper.mine(self) and minutes>0: hands = stats[9] if stats.size()==22 else Keeper.guess(Keeper.seed_of(self),home,away,squad()[9].rating,minutes)
	if mode=="player" and minutes==0:
		personal = 0
		created = 0
	if not background:
		preload("res://career/academy.gd").advance(self,academy_score)
		Universe.advance(self)
	results = []
	sheet = {}
	history.append("S%d W%02d   %s   %d – %d   %s" % [season, week, club, home, away, opponent()])
	for pair in fixtures():
		var a: int = pair[0]
		var b: int = pair[1]
		var left := home if a == club_id else (away if b == club_id else _score(a,b,true))
		var right := home if b == club_id else (away if a == club_id else _score(b,a,false))
		_record(a, left, right)
		_record(b, right, left)
		for team in [a,b]:
			var own: bool = team == club_id
			var user: bool = own and mode == "player"
			var events := []
			if club_id in pair and stats.size() == 22:
				events = stats.slice(0,11) if own else stats.slice(11,22)
			Legacy.record(self, team, b if team == a else a, left if team == a else right,
				right if team == a else left, events, personal if user else -1, created if user else -1)
		results.append("%s   %d – %d   %s" % [CLUBS[a], left, right, CLUBS[b]])
		archive.append([season, week, a, b, left, right])
	if mode == "player":
		var free: bool = Contract.unattached(self)
		if free: Contract.wait(self)
		else: earnings += wage * 2 + (wage / 4) * personal + wage / 10
		var performance := clampf(6.3 + personal + created * 0.75 + signi(home - away) * 0.3, 1, 10)
		if not hands.is_empty(): performance = hands.rating
		var line := {}	# everything else the player did
		if stats.size() == 22:
			line = stats[9]
			performance = stats[9].get("rating", performance)
		elif hands.is_empty() and minutes > 0:
			line = Marks.of_day(self,day,personal,created,home,away)
			performance = line.rating
		played_rating = performance
		last_mark = performance if minutes>0 else 0.0
		if not free: Terms.advance(self,minutes,performance)
		if stats.size()==22: preload("res://career/challenge.gd").settle(self,stats[9])
		if not free: Inbox.advance(self,minutes)
		if minutes>0:
			Marks.book(self,line)
			Pathway.appearance(self,personal,created)
			if not hands.is_empty(): Keeper.enter(self,hands,true)
			Skills.learn(self,{"minutes":minutes,"goals":personal,"assists":created,"rating":performance,"places":places}.merged(hands))
			# Quiet at home, and people who say what they think, get over a bad day sooner.
			var soft: float = (.8 if performance < form and Story.close(self,"family") else 1.0) * (.5 if Life.has(self,"house") and performance < form else 1.0) * (.75 if performance < form and Life.active(self) and Life.nature(Life.of(self)) == "sharp" else 1.0)
			form = lerpf(form, performance, 0.3 * soft)
			var step := roundi((performance - 6.5) * 2)
			if step < -2 and Life.active(self) and Life.nature(Life.of(self)) == "calm": step = -2
			trust = clampi(trust + step, 0, 100)
			preload("res://career/coach.gd").record(self,minutes,performance,personal,created,away)
		Week.tire(self,minutes)
		if not free: fitness = clampi(fitness + 2 + (2 if Life.has(self,"chef") else 0), 45, 100)
		squad()[9].fitness = fitness
		goals += personal
		assists += created
		season_goals += personal
		season_assists += created
		var bonus := 0.0
		match squad()[9].style:
			PLAYMAKER:
				bonus = 0.06 * created
			FINISHER:
				bonus = 0.06 * personal
			SPRINTER:
				bonus = 0.03 * (personal + created)
		Talks.after(self,minutes,personal+created,performance,away)
		squad()[9].fitness = fitness
		if not hands.is_empty(): bonus = .03 if away == 0 else 0.0
		_improve(((Keeper.lesson(hands) if not hands.is_empty() else Development.lesson(minutes,personal,created,performance,Marks.craft(line,day.position))) + bonus) * (1.08 if Life.has(self,"coach") else 1.0) * (1.06 if Story.close(self,"mentor") else 1.0))
		Awards.count(self,personal,created,minutes,int(not hands.is_empty() and away==0 and minutes>=60))
	else:
		_improve(0.26 if home > away else 0.08)
		Office.after(self,home,away)
		Saga.Scenes.office_after(self,home,away)
	_check_objective()
	preload("res://career/rivals.gd").settle(self,opponent_id(),home,away,personal,created,minutes,stats,played_rating)
	if stats.size()==22: preload("res://career/duties.gd").settle(self,stats)
	if mode=="player" and not background:
		var facts: Dictionary = _facts(home,away,personal,created,minutes,played_rating,stats).merged(Keeper.words(hands))
		if not preload("res://career/academy.gd").active(self) and not Contract.unattached(self): Chronicle.note(self,"league",facts)
		Life.after(self,facts)
		Interest.after(self,facts.rating,minutes,opponent_id())
	if not background: Medical.round_over(self,stats,minutes)
	if mode=="player": Place.after(self,minutes,played_rating)
	Eleven.close(self)
	trained = false
	if not background: preload("res://career/cups.gd").advance(self)
	preload("res://career/newsroom.gd").round_over(self)
	Awards.advance(self)
	if mode=="player" and week<rounds() and squad()[9].get("loan",{}).get("end",-1)==week:
		Pathway.recall(self)
	week += 1
	if week > rounds():
		_rollover()
		Universe.preseason(self)
	Market.windows(self)
	preload("res://career/free_agents.gd").advance(self)
	preload("res://career/graduates.gd").rotate(self)
	Contract.update(self)
	Inbox.update(self)
	preload("res://career/youth.gd").letters(self)
	preload("res://career/nations.gd").letters(self)
	Prizes.dawn(self)
	Office.dawn(self)
	if Saga.level == 0: Saga.Scenes.office_dawn(self)
	Story.dawn(self)
	Place.dawn(self)
	Saga.dawn(self)
	_routine()
	Roles.round_over(self)
	Flair.round_over(self)
	preload("res://career/rivals.gd").preview(self)
	preload("res://career/newsroom.gd").ahead(self)
	Milestones.notice(self)
	_save()

## The league match just played, for the world around the player.
func _facts(home: int, away: int, personal: int, created: int, minutes: int, performance: float, stats: Array) -> Dictionary:
	var rivals = preload("res://career/rivals.gd")
	var derby: Dictionary = rivals.between(rivals.key_of(self,club_id),rivals.key_of(self,opponent_id()))
	var line: Dictionary = stats[9] if stats.size()==22 else {}
	return {"opponent":opponent(),"gf":home,"ga":away,"goals":personal,"assists":created,"minutes":minutes,"rating":performance if minutes>0 else 0.0,
		"derby":derby.get("heat",0)>=2,"derby_name":rivals.called(derby),"red":line.get("reds",0)>0,"missed":line.get("pens",0)>line.get("pen_goals",0),
		"best":line.get("motm",false),"played":stats.size()==22}

func _record(index: int, scored: int, conceded: int) -> void:
	var row: Dictionary = table[index]
	row.played += 1
	row.gf += scored
	row.ga += conceded
	row.gd += scored - conceded
	if scored > conceded:
		row.wins += 1
		row.pts += 3
	elif scored == conceded:
		row.draws += 1
		row.pts += 1
	else:
		row.losses += 1

func _rollover() -> void:
	var played: int = Tally._league(self,season).apps if mode=="player" else 0
	Office.season_over(self)
	Story.season_over(self)
	Saga.season_over(self)
	Legacy.finish(self)
	if mode=="player": Pathway.honours(self)
	var rows := standings()
	Market.prize_money(self, rows)
	var rank := rows.find(table[club_id]) + 1
	var jobless: bool = Office.idle(self)
	Chronicle.close(self,rank)
	if rank == 1 and not jobless:
		titles += 1
		_improve(2.0)
	var team: Dictionary = table[club_id]
	if not jobless: season_log.append({
		"season":season, "rank":rank, "club":club, "winner":rows[0].name, "pts":team.pts,
		"goals":season_goals, "assists":season_assists, "target_met":target_met,
		"skill":skill, "wins":team.wins, "draws":team.draws, "losses":team.losses
	}.merged({"clean":Keeper.book(self).league.clean,"saves":Keeper.book(self).league.saves,"apps":Keeper.book(self).league.apps} if Keeper.mine(self) else {"apps":played} if mode=="player" else {}))
	# A title can be the last step to become a legend.
	if mode=="player": Legend.rise(self)
	var line := "S%d   Champions  %s   •   #%d   •   %d pts" % [season, rows[0].name, rank, team.pts]
	if mode == "player":
		line += "   •   %d clean sheets" % Keeper.book(self).league.clean if Keeper.mine(self) else "   •   %dG %dA" % [season_goals, season_assists]
	if target_met:
		line += "   •   Target met"
	records.append(line)
	if mode=="player": Pathway.recall(self)
	_reset_objective()
	preload("res://career/youth.gd").season_over(self)
	Development.age_squads(self)
	if not background: Medical.new_season(self)
	for entry in preload("res://career/free_agents.gd").pool(self).duplicate():
		entry.player.age+=1
		if entry.player.age>36: legacy.unsigned.erase(entry)
	preload("res://career/graduates.gd").finish(self)
	if mode == "player":
		if not Contract.unattached(self):
			earnings += wage * 8
			years -= 1
			if years == 0: Contract.expire(self)
		fitness = 100
		squad()[9].fitness = fitness
	season += 1
	week = 1
	_reset_table()
	if not background: _unveil()

# The season's kits need no storage. Only the news does.
func _unveil() -> void:
	var kits = load("res://game/kits.gd")
	kits.signings = legacy.get("sponsors",{})
	var id: int = kit_id(club_id)
	var terms: Dictionary = kits.deal(id,season)
	var strips: Array = kits.season_set(id,season)
	var line := "%s unveil their new kits, with %s away and %s as third colour."%[club,kits.shade(strips[1].shirt).to_lower(),kits.shade(strips[2].shirt).to_lower()]
	if terms.since==season and terms.before>=0: line += " %s replace %s on the shirt."%[kits.brand(terms.brand).name,kits.brand(terms.before).name]
	Legacy._story(self,line)

var slot := 0
var last_mark := 0.0	# rating of the last league match, for the pages only

static func slot_path(kind:String,index:int) -> String:
	return "user://"+kind+("" if index==0 else "_%d"%index)+".career"

static func slots(kind:String) -> Array:
	var found = []
	for path in DirAccess.get_files_at("user://"):
		if not path.ends_with(".career"): continue
		var number = path.trim_prefix(kind+"_").trim_suffix(".career").to_int()
		if number>=0 and slot_path(kind,number)=="user://"+path:
			found.append(number)
	found.sort()
	found.reverse()
	return found

func use_new_slot(kind:String):
	var existing = slots(kind)
	slot = 0 if existing.is_empty() else existing[0]+1
	while FileAccess.file_exists(slot_path(kind,slot)+".manual") or FileAccess.file_exists(slot_path(kind,slot)+".bak"):
		slot+=1

func _save(suffix: String = "", backup: bool = true) -> void:
	if background: return
	var path := slot_path(mode,slot)+suffix
	seed_state = rng.state
	var data := {"version":4}
	for key in FIELDS:
		data[key] = get(key)
	save_error = not Storage.write(path, data, backup)

func manual_save() -> bool:
	if mode.is_empty():
		return false
	_save(".manual")
	return not save_error

func load_manual() -> bool:
	if not _load_slot(mode, ".manual"):
		return false
	_save()
	return not save_error

func restore_backup(kind: String) -> bool:
	if not _load_slot(kind, ".bak"):
		return false
	_save("", false)
	return not save_error

func resume(kind: String) -> bool:
	return _load_slot(kind, "")

func _load_slot(kind: String, suffix: String) -> bool:
	if kind not in ["player", "manager"]:
		return false
	var data := Storage.read(slot_path(kind,slot)+suffix)
	if data.get("mode") != kind:
		return false
	if not data.has("manager_name"): data.manager_name = ""
	if not data.has("league_id"):
		data.league_id = 0
	if data.version<4:
		if data.league_id not in range(DIVISIONS.size()): return false
		data.competition_key = Universe.ids[data.league_id]
		data.registrations = Universe.lists[data.league_id].duplicate()
		data.world = {}
	if not data.has("budgets"):
		data.budgets = []
	if data.version < 3:
		data.merge({"legacy":{}, "club_id":0, "offers":[], "wage":5000, "years":2, "earnings":0,
			"trust":55, "fitness":100, "form":6.5, "transfers":[], "deals":[], "signed":false, "next_id":217}, true)
	if data.version == 1:
		if not data.get("records") is Array:
			return false
		# Legacy saves have career totals but no individual match statistics.
		# Only year one can recover its exact goal contributions.
		data.season_goals = data.get("goals") if data.get("season") == 1 else 0
		data.season_assists = data.get("assists") if data.get("season") == 1 else 0
		data.season_log = []
		data.targets_met = 0
		data.target_met = false
		data.titles = 0
		for record in data.records:
			if record is String and "Finished #1   " in record:
				data.titles += 1
	if not data.has("youth"): data.youth = []
	if not data.has("cups"):
		data.cups = {}
		if data.version==4 and data.league_id in range(3,12) and data.world is Dictionary and data.world.size()==8:
			for i in range(12,Universe.groups.size()):
				var other = get_script().new()
				other.background = true
				other.begin("manager",i,0,false)
				data.world[Universe.ids[i]] = Universe.snapshot(other)
	# Old 14-league careers keep their clubs, transfers and existing cup draws.
	if data.version==4 and data.league_id in range(3,17) and data.world is Dictionary and data.world.size()==13:
		for i in range(17,Universe.groups.size()):
			var added = get_script().new()
			added.background = true
			added.begin("manager",i,0,false)
			data.world[Universe.ids[i]] = Universe.snapshot(added)
	if not _valid_save(data):
		return false
	if kind == "player":
		var profile: Dictionary = data.rosters[data.club_id][9]
		profile.merge(DEFAULT_PROFILE)
		for key in DEFAULT_PROFILE:
			if not profile[key] is int:
				return false
		if profile.skin not in range(4) or profile.hair not in range(4) or profile.boots not in range(4) or profile.style not in range(3):
			return false
		for key in LOOKS:
			if profile.has(key) and (not profile[key] is int or profile[key] not in range(LOOKS[key])):
				profile.erase(key)
		for key in LOOK_AMOUNTS:
			if profile.has(key) and not (profile[key] is float and absf(profile[key]) <= 1.0):
				profile.erase(key)
		if profile.has("pulls") and not (profile.pulls is Array and profile.pulls.size() == LOOK_SLIDERS and profile.pulls.all(func(v): return v is float and absf(v) <= 1.0)):
			profile.erase("pulls")
		if profile.get("shirt",10) is int and profile.get("shirt",10) not in range(1,100):
			profile.erase("shirt")
	for key in FIELDS:
		set(key, data[key])
	if data.version<4: world = {} if background else Universe.create(self)
	if kind=="player" and not squad()[9].has("caps"):
		var pro=squad()[9]
		pro.caps=0
		pro.international_goals=0
		for line in preload("res://career/cups.gd").record(self):
			if line.status=="Selected":
				pro.caps+=1
				pro.international_goals+=line.goals
	if budgets.is_empty():
		budgets = Market.initial_budgets(self)
	if data.version < 3:
		_initialize_rosters()
		Market.recruit(self)
	rng.seed = 481516 + league_id
	rng.state = seed_state
	Universe.preseason(self)
	save_error = false
	_check_objective()
	if mode == "player": preload("res://career/academy.gd").catch_up(self)
	# The gala of 0.25.0 is one of several evenings now.
	Prizes.adopt(self)
	return true

func _valid_save(data: Dictionary) -> bool:
	if data.get("mode") not in ["player", "manager"]:
		return false
	for key in FIELDS:
		if typeof(data.get(key)) != typeof(get(key)):
			return false
	if data.league_id not in range(Universe.groups.size()): return false
	if data.competition_key!=Universe.ids[data.league_id] or data.registrations!=Universe.lists[data.league_id]: return false
	var seen := {}
	if data.version>=4 and not Universe.valid(data.world,data.league_id,seen): return false
	var clubs: Array = Universe.groups[data.league_id]
	var length = (clubs.size()-1)*2
	if not data.budgets.is_empty() and data.budgets.size() != clubs.size():
		return false
	for balance in data.budgets:
		if not balance is int or balance < 0:
			return false
	if not Legacy.valid(data.legacy):
		return false
	if data.club_id not in range(clubs.size()) or data.years not in [1,2,3]:
		return false
	for offer in data.offers:
		if not offer is Dictionary:
			return false
		for key in ["club", "wage", "bonus", "years", "fee"]:
			if not offer.get(key) is int or offer[key] < 0:
				return false
		if offer.years not in [1,2,3] or offer.club not in range(clubs.size()) or offer.club == data.club_id:
			return false
	if data.table.size() != clubs.size() or data.rosters.size() != clubs.size():
		return false
	if data.week < 1 or data.week > length or data.season < 1 or absi(data.tactic) > 1:
		return false
	if not is_finite(data.skill) or data.skill < 0 or data.skill > 99:
		return false
	if not Universe.whole(data.archive,data.season,data.week,length,clubs.size()/2):
		return false
	for game in data.archive:
		if not game is Array or game.size() != 6:
			return false
		for v in game:
			if not v is int or v < 0:
				return false
		if game[2] >= clubs.size() or game[3] >= clubs.size():
			return false
	for i in clubs.size():
		var row = data.table[i]
		if not row is Dictionary or row.get("name") != clubs[i]:
			return false
		for key in ["played","gd","pts","wins","draws","losses","gf","ga"]:
			if not row.get(key) is int:
				return false
		var roster = data.rosters[i]
		if not roster is Array or roster.size() != ROLES.size():
			return false
		for p in roster:
			if not p is Dictionary or not p.get("name") is String or p.get("position") not in ROLES:
				return false
			for key in ["number","age","rating"]:
				if not p.get(key) is int:
					return false
			if data.version >= 3:
				for key in Development.TRAITS + ["potential","fitness","id"]:
					if not p.get(key) is int:
						return false
				if p.id in seen or p.id < 1 or (p.id >= data.next_id and p.id<1000000):
					return false
				seen[p.id] = true
	if data.version >= 3 and data.mode == "player" and data.rosters[data.club_id][9].id != 10:
		return false
	for entries in [data.history, data.results, data.records, data.transfers]:
		for entry in entries:
			if not entry is String:
				return false
	return true

# Numbers identify formation slots, so the replacement inherits the shirt.
func select_starter(slot:int, reserve:int) -> bool:
	if mode != "manager" or slot < 0 or slot >= 11 or reserve < 11 or reserve >= 18:
		return false
	if (slot == 0) != (reserve == 11) or Medical.out(squad()[reserve]):
		return false
	var lineup = squad()
	var old = lineup[slot]
	lineup[slot] = lineup[reserve]
	lineup[reserve] = old
	lineup[slot].number = slot+1
	lineup[reserve].number = reserve+1
	_save()
	return true

func match_squads() -> Array:
	return Roles.eleven(self)+Medical.arranged(self,opponent_id()).slice(0,11)

func rename_player(value:String):
	var clean = value.strip_edges().left(18)
	if mode=="player" and not clean.is_empty():
		squad()[9].name = clean
		_save()

# Reload the committed world into a separate instance so a failed write
# cannot change the active career or share mutable league snapshots.
func retire_to_management():
	if mode=="player" and squad()[9].has("loan"): return null
	if mode!="player" or squad()[9].age<18: return null
	_save()
	if save_error: return null
	var coach = get_script().new()
	coach.slot = slot
	if not coach.resume("player"): return null
	coach.use_new_slot("manager")
	coach.mode = "manager"
	var pro = coach.squad()[9]
	coach.manager_name = pro.name
	var replacement = {"position":pro.position,"number":pro.number,"age":18,
		"name":FIRST[coach.rng.randi()%FIRST.size()]+" "+LAST[coach.rng.randi()%LAST.size()],
		"rating":coach.rng.randi_range(58,72)}
	Development.initialize(replacement,coach.next_id,false)
	coach.next_id+=1
	# A number that the club has given away stays free.
	while replacement.number in Farewell.resting(coach,coach.kit_id(coach.club_id)): replacement.number += 1
	coach.squad()[9] = replacement
	Keeper.depart(replacement,coach.squad())
	coach.skill = coach._strength(coach.club_id)
	coach.offers.clear()
	coach.signed = false
	# A great player is a name from the first day.
	var office: Dictionary = Office.of(coach)
	office.background = 0
	office.rep = maxf(office.rep,clampf((skill-62)*2.6,8,90))
	# Evenings in a classroom pay off now.
	if int(pro.get("story",{}).get("licence",0)) >= Week.EVENINGS:
		office.licence = true
		office.rep = minf(100,office.rep+8)
	coach.transfers.append("S%d R%d    %s retired and took charge of %s"%[season,week,pro.name,club])
	coach._save()
	return null if coach.save_error else coach
