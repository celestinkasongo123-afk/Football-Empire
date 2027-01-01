extends RefCounted
## What a side does out on the wings, on top of its style. A manager decides all of it. In
## Player Career the coach has the wingers, and the player asks the others for the rest.

const ROWS := ["wingers","delivery","backs","focus"]
const NAMES := {"wingers":"Wingers","delivery":"Balls into the box","backs":"Full-backs","focus":"Attacks"}
const CHOICES := {
	"wingers":[["style","As the style has it"],["line","Stay on the line"],["inside","Cut inside"]],
	"delivery":[["style","As the style has it"],["mixed","Whatever is on"],["early","Early, behind the line"],["high","High, to somebody's head"],["low","Low or pulled back"]],
	"backs":[["style","As the style has it"],["go","Overlap"],["stay","Stay back"]],
	"focus":[["even","Wherever there is room"],["left","Down the left"],["right","Down the right"],["wings","Down both wings"],["middle","Through the middle"]]}
const WORDS := {
	"wingers line":"They look for the corner and keep the pitch wide, whatever foot they have.",
	"wingers inside":"They come in to shoot or to play it through. Somebody else has to keep the width.",
	"delivery mixed":"They look up and take the best ball there is.",
	"delivery early":"In behind a line that is still running back. Fewer arrive, and those are dangerous.",
	"delivery high":"For a side with a tall striker.",
	"delivery low":"To the goal line first, then hard across the goal or back to somebody who arrives late.",
	"backs go":"They run past the winger. There is room behind them when the ball is lost.",
	"backs stay":"Four stay behind the ball. The winger is more on their own.",
	"focus even":"No side comes first.",
	"focus left":"Most balls go to the left.",
	"focus right":"Most balls go to the right.",
	"focus wings":"Out to the wing as often as they can.",
	"focus middle":"Short ways through the centre. The wings are only there when nothing else is on."}
const ASKED := ["delivery","backs"]	# what a player can ask for

static func first(key: String) -> String: return CHOICES[key][0][0]

## What has been chosen, with the first choice for everything else.
static func of(c) -> Dictionary:
	var out := {}
	var kept: Dictionary = c.legacy.get("wings",{}) if c.legacy is Dictionary else {}
	for key in ROWS:
		var value = kept.get(key,"")
		out[key] = value if _place(key,value) >= 0 and may(c,key) else first(key)
	return out

static func _place(key: String, value) -> int:
	for n in CHOICES[key].size(): if CHOICES[key][n][0] == value: return n
	return -1

static func may(c, key: String) -> bool: return c.mode == "manager" or c.mode == "player" and key in ASKED and not c.Keeper.mine(c)

static func title(key: String, value: String) -> String: return CHOICES[key][maxi(0,_place(key,value))][1]

static func step(c, key: String, by: int) -> void:
	if not may(c,key): return
	var now := _place(key,of(c)[key])
	c.Legacy.ready(c).get_or_add("wings",{})[key] = CHOICES[key][posmod(now+by,CHOICES[key].size())][0]
	c._save()

## The plan of a style with these wishes worked in. The plan of the style itself stays as it is.
static func blend(plan: Dictionary, wishes: Dictionary) -> Dictionary:
	if wishes.is_empty(): return plan
	var out := plan.duplicate()
	match wishes.get("wingers","style"):
		"line": out.wingers = 1.0
		"inside": out.wingers = -1.0
	if wishes.get("delivery","style") != "style": out.delivery = wishes.delivery
	match wishes.get("backs","style"):
		"go": out.merge({"overlap":true,"backs":1},true)
		"stay": out.merge({"overlap":false,"backs":-1},true)
	match wishes.get("focus","even"):
		"left": out.merge({"side":-1,"focus":.25},true)
		"right": out.merge({"side":1,"focus":.25},true)
		"wings": out.merge({"wide":out.wide+4.0,"focus":.6},true)
		"middle": out.merge({"wide":out.wide-4.0,"focus":-.9},true)
	return out
