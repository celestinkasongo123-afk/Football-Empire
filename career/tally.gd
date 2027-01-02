extends RefCounted
## Goals, assists, clean sheets and saves of the created player in every competition. Nothing is
## kept twice: the league has its own figures, and all the others still have a line for each match.

const Tour := preload("res://career/tournaments.gd")
const Youth := preload("res://career/youth.gd")
const Nations := preload("res://career/nations.gd")
const Academy := preload("res://career/academy.gd")
const FIELDS := ["apps","goals","assists","clean","saves"]
const FRIENDLY := "U18 friendly"
const EVER := 0	# instead of a season: the whole career

static func _none(name: String, kind: String) -> Dictionary: return {"name":name,"kind":kind,"apps":0,"goals":0,"assists":0,"clean":0,"saves":0}

static func _add(out: Dictionary, name: String, kind: String, line: Dictionary) -> void:
	var row: Dictionary = out.get_or_add(name,_none(name,kind))
	row.apps += 1
	for f in ["goals","assists","saves"]: row[f] += int(line.get(f,0))
	row.clean += int(line.get("clean",false))

## One row for each competition, the league first. `season` is EVER for the whole career.
static func rows(c, season := -1) -> Array:
	if c.mode != "player" or c.rosters.is_empty(): return []
	if season < 0: season = c.season
	var out := {}
	var league := _league(c,season)
	if league.apps+league.goals+league.assists+league.clean+league.saves > 0: out[league.name] = league
	var id: int = c.squad()[9].id
	for shelf in [["cups","cup"],["nations","nation"],["youth","youth"]]:
		var all: Dictionary = c.legacy.get(shelf[0],{})
		for year in all:
			if season != EVER and int(year) != season: continue
			for t in all[year].values(): for l in t.lines:
				if l.get("appeared",false) and int(l.get("player_id",id)) == id: _add(out,t.name,"nation" if shelf[1] == "youth" and t.get("nations",false) else shelf[1],l)
	if c.squad()[9].has("academy") or Academy.active(c):
		for r in Academy.record(c).history: if r.fit and (season == EVER or r.season == season): _add(out,"Academy Cup" if r.get("cup",false) else "Academy League","youth",r)
	for r in c.youth:
		if r.get("status","") == "Selected" and str(r.get("competition","")).begins_with(FRIENDLY) and (season == EVER or int(r.season) == season): _add(out,"U18 friendlies","nation",r)
	return out.values()

static func _league(c, season: int) -> Dictionary:
	var goalie: bool = c.Keeper.mine(c)
	var out := _none(preload("res://career/agenda.gd").title_of(c) if season == c.season else "League","league")
	var id: int = c.squad()[9].id
	if season == c.season or season == EVER:
		var ever: bool = season == EVER
		out.apps = int(c.legacy.get("lifetime" if ever else "current",{}).get(id,{}).get("apps",0))
		var apart: Dictionary = c.squad()[9].get("elsewhere",{})
		if not ever and apart.get("season",0) == season: out.apps += int(apart.apps)
		out.goals = c.goals if ever else c.season_goals
		out.assists = c.assists if ever else c.season_assists
		if goalie:
			if not ever: out.merge({"clean":int(c.Keeper.book(c).league.clean),"saves":int(c.Keeper.book(c).league.saves)},true)
			else:
				# The book of a goalkeeper knows the league only for a season, the log has the others.
				out.clean = int(c.Keeper.book(c).league.clean)
				out.saves = int(c.Keeper.book(c).league.saves)
				for y in c.season_log:
					out.clean += int(y.get("clean",0))
					out.saves += int(y.get("saves",0))
		return out
	for y in c.season_log: if int(y.season) == season:
		out.goals += int(y.goals)
		out.assists += int(y.assists)
		out.apps += int(y.get("apps",0))
		out.clean += int(y.get("clean",0))
		out.saves += int(y.get("saves",0))
	return out

## Everything together. With `club` only what counts for the club, not for the country.
static func total(c, season := -1, club := false) -> Dictionary:
	var sum := _none("All competitions","all")
	for r in rows(c,season): if not club or r.kind != "nation": for f in FIELDS: sum[f] += r[f]
	return sum

## "11 G   7 A", or clean sheets and saves of a goalkeeper.
static func short(c, season := -1) -> String:
	var t := total(c,season)
	return "%d CS   %d SV"%[t.clean,t.saves] if c.Keeper.mine(c) else "%d G   %d A"%[t.goals,t.assists]
