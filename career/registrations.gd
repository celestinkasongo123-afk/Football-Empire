extends RefCounted
const Development = preload("res://career/development.gd")
static var database = {}

static func rows(key):
	if database.is_empty():
		database = JSON.parse_string(FileAccess.get_file_as_string("res://data/registrations.json"))
	return database.clubs.get(key,[])

static func apply(c):
	for n in c.rosters.size():
		for row in rows(c.registrations[n]):
			var p = c.rosters[n][int(row.slot)]
			var age = 2026-int(row.dob.left(4))-int(row.dob.substr(5)>"08-01")
			p.name = row.name
			p.uid = row.uid
			p.dob = row.dob
			p.age = age
			p.nation = row.nation
			if row.foot_ids.has("Q2183543"): p.foot = "Left"
			if row.number>0: p.shirt = int(row.number)
			var experience = 0
			for spell in row.history:
				if spell.team==row.team: experience=maxi(experience,2026-int(spell.start.left(4)))
			p.rating = clampi(72+mini(6,experience)+int(row.slot<11)*4-maxi(0,21-age)-maxi(0,age-31),62,86)
			p.potential = mini(92,p.rating+maxi(0,27-age))
			Development.attributes(p)

static func take_over(c,slot):
	var team = c.squad()
	var pro = team[slot]
	if not pro.has("uid") or pro.position=="GK": return false
	var spare = team[9]
	team[slot] = spare
	team[9] = pro
	spare.id = pro.id
	spare.number = slot+1
	spare.rating = 68
	spare.potential = 78
	spare.erase("shirt")
	Development.attributes(spare)
	pro.id = 10
	pro.number = 10
	pro.merge(c.DEFAULT_PROFILE)
	pro.merge({"stage":2 if pro.age>=23 else 1,"height_cm":178,"weight_kg":73,"birthplace":"","shirt":slot+1})
	c.skill = float(pro.rating)
	c.trust = 65 if slot<11 else 46
	c.wage = c.Market.salary(c,c.club_id)
	c._reset_objective()
	c.Market.recruit(c)
	c._save()
	return not c.save_error

# The lineup is a per-match copy. Prefer the chosen pro, then source numbers.
static func shirts(lineup,player_mode):
	if lineup.size()!=22: return
	for first in [0,11]:
		var used = {}
		for priority in 3:
			for i in range(first,first+11):
				var p = lineup[i]
				if priority!=(0 if player_mode and i==9 else 1 if p.has("uid") else 2): continue
				var n = p.get("shirt",p.get("number",i-first+1))
				if used.has(n):
					n = 12
					while used.has(n): n+=1
				p.shirt = n
				used[n] = true
