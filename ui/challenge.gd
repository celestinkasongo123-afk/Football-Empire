extends RefCounted
## Match objectives on the pitch display. The rules live in career/challenge.gd.

const Rules = preload("res://career/challenge.gd")
const Style = preload("res://ui/style.gd")
const TITLES = {"stops":"Tackles and interceptions","chances":"Chances created","on_target":"Shots on target","dribbles":"Dribbles","crosses_ok":"Crosses that arrive","longs_ok":"Long passes that arrive","throughs_ok":"Through balls that arrive","progress":"Passes forward","box":"Passes into the box","hands":"Saves, claims and punches"}

## Label, count and target of both objectives.
static func facts(row) -> Array:
	var d = row.challenge
	return [[TITLES[d.key],Rules.count(row),d.target],["Completed passes",row.completed,d.passes]]

static func live(a):
	var row = a.game.stats[a.game.STAR]
	if not row.has("challenge"): return null
	var card = a.paint(60,874,430,100,func(s):
		Style.slab(s,Rect2(0,0,430,100),Style.blue("0f2f63c8"),Style.blue("07193ad8"),0,0)
		var rows = facts(row)
		for i in rows.size():
			var done = rows[i][1]>=rows[i][2]
			var y = 6+i*45
			Style.text(s,rows[i][0],Rect2(18,y,290,28),22,Style.WHITE if not done else Style.LIME)
			Style.text(s,"%d / %d"%[rows[i][1],rows[i][2]],Rect2(310,y,102,28),26,Style.LIME if done else Style.WHITE,true,Style.RIGHT)
			Style.meter(s,Rect2(18,y+30,394,7),float(rows[i][1])/maxf(1,rows[i][2]),Style.LIME if done else Style.GOLD))
	card.set_meta("seen",[])
	return card

## Redraws only when a count changes.
static func tick(card,row):
	var now = [Rules.count(row),row.completed]
	if now!=card.get_meta("seen"):
		card.set_meta("seen",now)
		card.queue_redraw()
