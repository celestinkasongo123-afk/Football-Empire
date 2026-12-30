extends RefCounted
## Injuries, bookings and bans in the active league, and who covers for whom.
##
## A player carries `hurt` (name, rounds left, total), `suspension` (rounds) and
## `bookings`. The squad order never changes: `arranged` returns a copy with the
## absent starters swapped for the best fit on the bench, so everybody returns to
## his own place. Match, strength and statistics all read that copy.
##
## Leagues in the background skip all of this.

const Selection = preload("res://career/selection.gd")
# Name, shortest and longest absence in rounds, weight.
const KINDS = [["Bruised ankle",1,1,26],["Muscle strain",1,3,24],["Knee knock",1,2,18],["Groin strain",2,4,10],
	["Hamstring tear",3,6,10],["Ankle ligament injury",4,8,6],["Broken metatarsal",7,11,4],["Knee ligament injury",14,24,2]]
const BAN := 5	# bookings for a one-match ban
const MOST := 4	# absences a squad has to cope with at once
const SUMMER := 8	# rounds of healing between seasons
## Set by the options: 1 normal, less for fewer injuries, 0 for none.
static var level := 1.0

static func injured(p: Dictionary) -> bool:
	return p.has("hurt")

static func out(p: Dictionary) -> bool:
	return p.has("hurt") or p.get("suspension",0)>0 or p.has("unsigned")

static func away(p: Dictionary) -> int:
	return maxi(p.get("hurt",{}).get("left",0),p.get("suspension",0))

static func reason(p: Dictionary) -> String:
	if p.has("unsigned"): return "Without a club"
	if p.has("hurt"): return p.hurt.name
	return "Suspended" if p.get("suspension",0)>0 else ""

static func _pro(c, team: int, slot: int) -> bool:
	return slot==9 and c.mode=="player" and team==c.club_id

## Absent starters and the bench places that stand in, as slot to index. The
## created player is left out: selection decides about him.
##
## In a second position the created player takes the place of one of the eleven, who moves to
## the middle. If somebody on the bench is better there, the bench gets the place. `plain`
## leaves that out, for selection itself.
static func covers(c, team: int, plain := false) -> Dictionary:
	var swaps := {}
	if c.background: return swaps
	var roster: Array = c.rosters[team]
	var home := -1 if plain else _guest(c,team)
	for slot in 11:
		if slot!=home and not out(roster[slot]) or _pro(c,team,slot): continue
		var best := -INF
		var pick := -1
		for i in range(11,18):
			var p: Dictionary = roster[i]
			if out(p) or i in swaps.values() or (roster[slot].position=="GK")!=(p.position=="GK"): continue
			var need: String = "AM" if slot==home else roster[slot].position
			var value: float = p.rating-(0 if p.position==need else 2 if need in c.Roles.others(p) else 6 if p.position in Selection.COVER.get(need,[]) else 14)
			if value>best:
				best = value
				pick = i
		if slot==home and not out(roster[slot]) and roster[slot].rating-(0 if roster[slot].position=="AM" else 6 if roster[slot].position in Selection.COVER["AM"] else 10)+1>=best: continue
		if pick>=0: swaps[slot] = pick
	return swaps

## The squad place the created player borrows today, or -1.
static func _guest(c, team: int) -> int:
	if team!=c.club_id or not c.Roles.active(c) or c.Contract.unattached(c): return -1
	var day: Dictionary = c.match_plan()
	return c.Roles.home(c,day.position) if day.role=="Starter" and day.position!=c.squad()[9].position else -1

static func arranged(c, team: int) -> Array:
	var roster: Array = c.rosters[team].duplicate()
	var swaps := covers(c,team)
	for slot in swaps:
		var starter = roster[slot]
		roster[slot] = roster[swaps[slot]]
		roster[swaps[slot]] = starter
	if _guest(c,team)==3:
		# On the pitch the second centre-back makes room, see Development.place.
		var spare = roster[3]
		roster[3] = roster[4]
		roster[4] = spare
	return roster

static func absent(c, team: int) -> Array:
	return c.rosters[team].filter(func(p): return out(p))

static func _hurt(c, p: Dictionary, rng: RandomNumberGenerator, team: int) -> void:
	var weights := PackedFloat32Array(KINDS.map(func(k): return k[3]))
	var kind: Array = KINDS[rng.rand_weighted(weights)]
	var left: int = rng.randi_range(kind[1],kind[2])
	if p.get("fragile",0)>0:
		# Coming back too early makes the next one worse.
		left += 2
		p.erase("fragile")
	p.hurt = {"name":kind[0],"left":left,"total":left}
	if not p.has("injuries"): p.injuries = []
	p.injuries.push_front({"name":kind[0],"rounds":left,"season":c.season,"week":c.week})
	if p.injuries.size()>12: p.injuries.pop_back()
	var rounds := "%d round%s"%[left,"" if left==1 else "s"]
	if team==c.club_id:
		c.Legacy.ready(c)
		if left>1 or _is_pro(c,p): c.Legacy._story(c,"%s is out for %s. Diagnosis: %s."%[p.name,rounds,kind[0].to_lower()])
		if _is_pro(c,p):
			c.Inbox.send(c,"injury",kind[0],"You are out for %s. Choose your treatment in the medical room."%rounds,"Medical")
			c.Pathway.milestone(c,"Injured   •   "+kind[0])

static func _is_pro(c, p: Dictionary) -> bool:
	return c.mode=="player" and p.id==10

static func _ban(c, p: Dictionary, rounds: int, why: String, team: int) -> void:
	p.suspension = p.get("suspension",0)+rounds
	if team!=c.club_id: return
	if _is_pro(c,p): c.Inbox.send(c,"ban","Suspended",why+" You miss the next %s."%("match" if rounds==1 else "%d matches"%rounds),"Medical")
	elif c.mode=="manager":
		c.Legacy.ready(c)
		c.Legacy._story(c,"%s is suspended for the next match. %s"%[p.name,why])

## Settles one league round. `stats` holds the played match, own side first.
## Everybody who was absent has now missed a match; then new cases follow.
static func round_over(c, stats: Array, minutes: int) -> void:
	if c.background: return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["medical",c.competition_key,c.season,c.week])
	for pair in c.fixtures():
		for side in 2:
			var team: int = pair[side]
			var live := []
			if stats.size()==22 and c.club_id in pair: live = stats.slice(0,11) if team==c.club_id else stats.slice(11,22)
			_team(c,team,live,minutes,rng)

static func _team(c, team: int, live: Array, minutes: int, rng: RandomNumberGenerator) -> void:
	var roster: Array = c.rosters[team]
	var eleven := arranged(c,team).slice(0,11)
	# Who really played, with his own line where the match was played.
	var lines := []
	for i in 11:
		var p: Dictionary = eleven[i]
		var line: Dictionary = live[i] if live.size()==11 else {}
		if _pro(c,team,i) and minutes<=0: continue
		lines.append([p,line,i])
		if line.has("replaced") and line.get("reserve",9)!=9 and (c.mode=="manager" or not _pro(c,team,i)):
			# After a change both men have a line. The first one started.
			lines[-1][1] = line.replaced
			lines.append([arranged(c,team)[line.reserve],line,i])
	for p in roster:
		if p.has("hurt"):
			p.hurt.left -= 1
			if p.hurt.left<=0: _back(c,p)
		if p.get("suspension",0)>0:
			p.suspension -= 1
			if p.suspension==0: p.erase("suspension")
		if p.get("fragile",0)>0:
			p.fragile -= 1
			if p.fragile==0: p.erase("fragile")
	var missing := roster.filter(func(p): return out(p)).size()
	for item in lines:
		var p: Dictionary = item[0]
		var line: Dictionary = item[1]
		var role: String = c.Legacy.role(p.position)
		var played := not line.is_empty()
		var cards: int = line.get("yellows",0) if played else int(rng.randf()<{"GK":.03,"DEF":.16,"MID":.15,"FWD":.09}[role])
		# A squad has two goalkeepers. One of them is always there.
		var last: bool = p.position=="GK" and roster.any(func(other): return other.position=="GK" and other.id!=p.id and out(other))
		var room: bool = (missing<MOST or _is_pro(c,p)) and not last
		var red: bool = line.get("reds",0)>0 if played else rng.randf()<.004
		if red:
			if room:
				_ban(c,p,1,"You were sent off." if _is_pro(c,p) else "He was sent off.",team)
				missing += 1
		elif cards>0:
			p.bookings = p.get("bookings",0)+cards
			if p.bookings>=BAN:
				p.bookings = 0
				if room:
					_ban(c,p,1,"That was your fifth booking." if _is_pro(c,p) else "That was his fifth booking.",team)
					missing += 1
		if level<=0 or not room or out(p) or missing>=MOST and not _is_pro(c,p): continue
		var tired: float = (c.fitness if _is_pro(c,p) else p.get("fitness",100))
		var risk := .013*level*(1.3 if p.age>31 else 1.0)*(1.0+maxf(0,76-tired)/22.0)
		if p.get("fragile",0)>0: risk *= 4.0
		if played: risk *= .35
		if team==c.club_id: risk *= c.Office.risk(c)
		if _is_pro(c,p): risk *= minutes/90.0*(.75 if c.Life.has(c,"recovery") else 1.0)
		if line.get("hurt",false) or rng.randf()<risk:
			_hurt(c,p,rng,team)
			missing += 1

static func _back(c, p: Dictionary) -> void:
	p.erase("hurt")
	if _is_pro(c,p):
		c.fitness = maxi(74,c.fitness)
		p.fitness = c.fitness
		c.Inbox.send(c,"fit","Fit again","You are back in training and available for the next match.","Manager")

## Summer: long injuries heal on, bookings start again. Bans are carried over.
static func new_season(c) -> void:
	for roster in c.rosters:
		for p in roster:
			p.erase("bookings")
			p.erase("fragile")
			if p.has("hurt"):
				p.hurt.left -= SUMMER
				if p.hurt.left<=0: p.erase("hurt")

## A league the player leaves is no longer followed in detail.
static func discharge(rosters: Array) -> void:
	for roster in rosters:
		for p in roster:
			if p.id==10: continue
			for key in ["hurt","suspension","bookings","fragile"]: p.erase(key)

const CARE = [["REST","No cost and no risk"],["PRIVATE PHYSIO","A quarter shorter"],["RUSH BACK","Play next round, but it can break down again"]]

static func fee(c) -> int:
	return c.wage*2

## Treatments still open for the created player, as positions in CARE.
static func options(c) -> Array:
	var p: Dictionary = c.squad()[9]
	if c.mode!="player" or not p.has("hurt") or p.hurt.has("care"): return []
	var out_list := [0]
	if p.hurt.left>=2 and c.earnings>=fee(c): out_list.append(1)
	if p.hurt.left<=2: out_list.append(2)
	return out_list

static func treat(c, choice: int) -> bool:
	if choice not in options(c): return false
	var p: Dictionary = c.squad()[9]
	p.hurt.care = choice
	match choice:
		1:
			c.earnings -= fee(c)
			p.hurt.left = maxi(1,p.hurt.left-maxi(1,roundi(p.hurt.left*.25)))
		2:
			p.erase("hurt")
			p.fragile = 3
			c.fitness = mini(c.fitness,68)
			p.fitness = c.fitness
	c._save()
	return true
