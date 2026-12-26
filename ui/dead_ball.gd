extends Control
## What a set-piece taker sees: where the ball is aimed, the way it will take,
## the power, the bend and the buttons. Lies over the whole match picture.

const Style = preload("res://ui/style.gd")
const Prompts = preload("res://ui/prompts.gd")
const KEYS = {"A":"J","B":"K","X":"L","LB":"Q","RT":"E","RB":"SHIFT","LS":"WASD","LT":"CTRL"}
const NAMES = {"free":"FREE KICK","wide":"FREE KICK","corner":"CORNER","penalty":"PENALTY"}
const STEADY = .88	# more power than this makes the shot wild

var app
var keys
var shown := 0.0
var last := ""

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	keys = Prompts.new()
	keys.names = KEYS
	keys.plate = true
	add_child(keys)
	keys.visible = false

## True while the taker is the person at the keyboard, so that other parts of the
## picture make room.
func busy() -> bool:
	return is_instance_valid(app.game) and app.game.sets.human()

func _process(delta):
	if not is_instance_valid(app.game): return
	var sets = app.game.sets
	var on: bool = sets.kind != "" and sets.age > .05 and app.game.delay <= 0
	shown = move_toward(shown,1.0 if on else 0.0,delta*5)
	modulate.a = shown
	var mine: bool = busy() and sets.run < 0 and on
	var waiting: bool = on and sets._free_star() >= 0 and sets.team == 0 and sets.run < 0 and sets.kind != "penalty"
	var state: String = sets.kind+("mine" if mine else "wait" if waiting else "")
	if state != last:
		last = state
		if mine: keys.items = _prompts(sets.kind)
		elif waiting: keys.items = [["LS","Find space"],["A","Ask for the ball"]]
		keys.visible = mine or waiting
		var wide := 30.0
		for item in keys.items: wide += Style.glyph_width(item[0] if Prompts.pad else KEYS.get(item[0],item[0]),34)+Style.measure(item[1],26)+46
		keys.size = Vector2(wide,52)
		keys.position = Vector2((1920-wide)*.5,1012 if mine else 760)
	visible = shown>0
	if visible: queue_redraw()

func _prompts(kind: String) -> Array:
	match kind:
		"penalty": return [["LS","Aim"],["B","Hold for power"],["RB","Dip"]]
		"free": return [["LS","Aim"],["B","Hold for power"],["LB+RT","Bend"],["RB","Dip"],["X","Cross"],["A","Short"]]
	return [["LS","Aim"],["X","Deliver"],["LB+RT","Bend"],["RB","Drive it"],["A","Short"]]

func _draw():
	if shown <= 0 or not is_instance_valid(app.game): return
	var g = app.game
	var sets = g.sets
	if sets.kind == "" or sets.taker < 0: return
	_card(g,sets)
	if not sets.human() or sets.run >= 0 or sets.view.is_empty(): return
	var view: Camera3D = g.view
	_path(view,sets)
	if sets.kind in ["free","penalty"]: _target(view,sets)
	else: _ground(view,sets)
	_gauges(sets)

## Who takes it, and from where.
func _card(g,sets):
	var far: float = sets.at.distance_to(sets.place(52.5,0))
	var title: String = NAMES[sets.kind]+("   •   %d M"%roundi(far) if sets.kind in ["free","wide"] else "")
	var who: String = app.matchday.player_name(app,sets.taker) if g.lineup.size() == 22 else ""
	var kit: Color = g.kits[sets.taker/11].shirt
	var area := Rect2(640,150 if app.brand.get("layout",0) == 2 or "phase" in g else 112,640,74)
	var lean := 74*Style.SLANT
	Style.slab(self,area,Style.blue("0f2f63f0"),Style.blue("07193af4"),0,lean)
	Style.slab(self,Rect2(area.position,Vector2(74,74)),kit,kit.darkened(.2),0,lean)
	Style.text(self,app.matchday.shirt_number(g,sets.taker),Rect2(area.position,Vector2(74,74)),42,Color.WHITE if kit.get_luminance() < .5 else Style.NAVY,true,Style.CENTRE)
	Style.text(self,title,Rect2(area.position+Vector2(100,7),Vector2(510,28)),23,Style.LIME)
	Style.text(self,who.to_upper(),Rect2(area.position+Vector2(100,30),Vector2(510,42)),36,Style.WHITE,true)
	if sets.kind == "penalty" and g.gloves.active() and g.gloves.glance != "": Style.chip(self,Rect2(area.position+Vector2(150,82),Vector2(340,40)),g.gloves.glance.to_upper(),Style.GOLD,Style.NAVY,27,true)

func _on_screen(view: Camera3D, spot: Vector3) -> Vector2:
	# The canvas is always 1920 wide, whatever the window is.
	return view.unproject_position(spot)*(size/view.get_viewport().get_visible_rect().size)

func _path(view: Camera3D, sets):
	var points: PackedVector3Array = sets.preview()
	if points.size() < 4: return
	# Only the first part of a shot is shown. The rest is up to the taker.
	var share := .62 if sets.kind in ["free","penalty"] else 1.0
	var count := int(points.size()*share)
	var phase := fposmod(sets.age*1.6,1.0)
	var n := 0.0
	while true:
		var at := (n+phase)*3.0
		if at >= count: break
		var spot := points[int(at)]
		if not view.is_position_behind(spot):
			var fade := 1.0-at/count
			var here := _on_screen(view,spot)
			draw_circle(here,2.4+4.2*fade,Color(Style.NAVY,.55*fade+.15),true,-1,true)
			draw_circle(here,1.4+3.4*fade,Color(Style.LIME,.25+.75*fade),true,-1,true)
		n += 1

func _target(view: Camera3D, sets):
	var spot: Vector3 = sets.reticle
	if view.is_position_behind(spot): return
	var at := _on_screen(view,spot)
	var inside: bool = absf(spot.z) < 3.66 and spot.y < 2.44
	var tone: Color = Style.LIME if inside else Style.CORAL
	var beat := 1.0+.08*sin(sets.age*6)
	draw_arc(at,20*beat,0,TAU,40,Color(Style.NAVY,.75),8,true)
	draw_arc(at,20*beat,0,TAU,40,tone,3.6,true)
	for k in 4:
		var way := Vector2.RIGHT.rotated(k*PI/2)
		draw_line(at+way*16,at+way*29,Color(Style.NAVY,.75),7,true)
		draw_line(at+way*16,at+way*28,tone,3.4,true)
	draw_circle(at,3.2,Color.WHITE,true,-1,true)

func _ground(view: Camera3D, sets):
	var spot: Vector3 = sets.reticle
	for ring in [[1.55,3.2,Style.LIME],[.5,5.0,Color.WHITE]]:
		var line := PackedVector2Array()
		for k in 41:
			var at: Vector3 = spot+Vector3(cos(k*TAU/40),0,sin(k*TAU/40))*ring[0]+Vector3.UP*.03
			if view.is_position_behind(at): return
			line.append(_on_screen(view,at))
		draw_polyline(line,Color(Style.NAVY,.6),ring[1]+3,true)
		draw_polyline(line,ring[2],ring[1],true)

func _gauges(sets):
	var y := 936.0
	# The ball with the side it will be struck on.
	var ball := Vector2(960,y-34)
	draw_circle(ball,30,Style.blue("07193ae8"),true,-1,true)
	Style.icon(self,"ball",ball,46,Style.WHITE)
	if sets.kind != "penalty":
		var bend: float = sets.bend*(1 if sets.team == 0 else -1)
		if sets.kind in ["corner","wide"]: bend = sets.bend
		# Bending to the right means hitting the left of the ball.
		draw_circle(ball+Vector2(clampf(bend,-1,1)*17,6 if sets.dipping else -1),6.5,Style.NAVY,true,-1,true)
		draw_circle(ball+Vector2(clampf(bend,-1,1)*17,6 if sets.dipping else -1),5,Style.LIME,true,-1,true)
		if absf(bend) > .08:
			var way := -signf(bend)
			for k in 1+int(absf(bend)*2.6): Style.chevron(self,ball+Vector2(way*(50+k*16),0),8*way,Style.LIME,4)
	if sets.kind in ["free","penalty"]:
		var area := Rect2(760,y+14,400,20)
		Style.slab(self,area.grow(5),Style.blue("07193ae8"),null,0,30*Style.SLANT)
		Style.slab(self,Rect2(area.position+Vector2(area.size.x*STEADY,0),Vector2(area.size.x*(1-STEADY),20)),Color(Style.CORAL,.45),null,0,20*Style.SLANT)
		Style.meter(self,area,sets.power,Style.CORAL if sets.power > STEADY else Style.LIME)
