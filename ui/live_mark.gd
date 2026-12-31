extends Control
## The rating of the player during a match, next to their name, and a short note whenever
## something has raised or lowered it: a chance created counts, not only a goal.

const Marks = preload("res://career/marks.gd")
const Style = preload("res://ui/style.gd")
const STAY := 2.1
# Counters that are worth a note, with the name it gets.
const WATCH := {"goals":["Goals","GOAL"],"assists":["Assists","ASSIST"],"chances":["Chances created","CHANCE CREATED"],"openers":["Passes before the assist","PASS BEFORE THE PASS"],"throughs_ok":["Through balls","THROUGH BALL"],
	"crosses_ok":["Crosses","CROSS ARRIVES"],"longs_ok":["Long passes","LONG PASS"],"box":["Passes into the box","INTO THE BOX"],"progress":["Passes forward","PASS FORWARD"],"tackles":["Tackles and interceptions","TACKLE WON"],
	"interceptions":["Tackles and interceptions","INTERCEPTION"],"blocks":["Tackles and interceptions","BLOCK"],"aerials":["Headers won","HEADER WON"],"dribbles":["Dribbles","PAST A MAN"],"fooled":["Opponents fooled","FOOLED"],"megs":["Opponents fooled","NUTMEG"],"saves":["","SAVE"],"losses":["Balls lost","BALL LOST"]}

var app
var seen := {}
var worth := {}
var mark := 0.0
var note := ""
var gain := 0.0
var age := 9.0
var rest := 0.0

func _ready() -> void: mouse_filter = MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	age += delta
	rest -= delta
	if age < STAY+.3: queue_redraw()
	if rest > 0 or not is_instance_valid(app.game) or app.page != "match": return
	rest = .2
	look(app.game)

## Compares the counters with what they were a moment ago.
func look(g) -> void:
	var row: Dictionary = g.stats[g.STAR]
	var now := {}
	for part in Marks.parts(row,Marks.place(g.role_slot),g.away,g.minute): now[part[0]] = part[2]
	var best := ""
	var most := 0.0
	var fresh := seen.is_empty()
	for key in WATCH:
		var n := int(row.get(key,0))
		if not fresh and n > seen[key]:
			var name: String = WATCH[key][0]
			var step: float = now.get(name,0.0)-worth.get(name,0.0) if name != "" else row.rating-mark
			# Of several at once the one that is worth most: a chance is also a pass forward.
			if absf(step) >= .03 and (best == "" or absf(step) > absf(most)):
				best = WATCH[key][1]
				most = step
		seen[key] = n
	worth = now
	if best != "":
		note = best
		gain = most
		age = 0.0
	if absf(row.rating-mark) > .04:
		mark = row.rating
		queue_redraw()

func _draw() -> void:
	if not is_instance_valid(app.game): return
	# On the name plate, bottom left.
	var tone := Style.score(mark)
	Style.slab(self,Rect2(386,992,82,44),tone,tone.darkened(.14),0,12)
	Style.text(self,"%.1f"%mark,Rect2(386,992,82,44),33,Style.NAVY,true,Style.CENTRE)
	if note == "" or age > STAY: return
	var show := minf(smoothstep(0,.16,age),1-smoothstep(STAY-.35,STAY,age))
	var good := gain >= 0
	var words := note
	var wide := Style.measure(words,25,true)+112
	var x := 506.0-(1-show)*26
	Style.slab(self,Rect2(x,994,wide,42),Color(Style.blue("0f2f63"),.92*show),Color(Style.blue("07193a"),.92*show),0,10)
	Style.text(self,"%+.1f"%gain if absf(gain) >= .05 else "+" if good else "–",Rect2(x+10,994,72,42),27,Color(Style.LIME if good else Style.CORAL,show),true,Style.CENTRE)
	Style.text(self,words,Rect2(x+84,994,wide-90,42),25,Color(1,1,1,show),true)
