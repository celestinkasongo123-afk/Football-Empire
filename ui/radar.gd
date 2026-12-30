extends Control
## Small pitch map: turf plate, players in shirt colours and the ball.

const Style = preload("res://ui/style.gd")
const FIELD = Rect2(0,0,252,163)
var game

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw():
	if not is_instance_valid(game):
		return
	Style.slab(self,FIELD,Color("0a2f3fb0"),Color("061d2cc8"),0,0)
	for i in 6:
		if i%2==0: draw_rect(Rect2(i*42,0,42,163),Color("1d8a5a30"))
	var ink = Color("e6fff370")
	draw_rect(FIELD.grow(-1),ink,false,1.6)
	draw_line(Vector2(126,1),Vector2(126,162),ink,1.6)
	draw_arc(FIELD.get_center(),22,0,TAU,40,ink,1.6,true)
	for x in [0,212]:
		draw_rect(Rect2(x,33,40,97),ink,false,1.6)
	# The way our team attacks. After half-time the map turns with the picture.
	var way = -1 if game.turned and not game.upfield() else 1
	for i in 3:
		Style.chevron(self,Vector2(126+(i*14-14)*way,178),5*way,Color(Style.LIME,.45+.27*i),2.6)
	if game.places.guide():
		# Still learning the position: a dashed ring shows where it belongs right now.
		var there = point_of(game.places.spot())
		var me = point(game.players[game.STAR])
		for k in 8: draw_arc(there,11,k*TAU/8,k*TAU/8+.5,5,Color(Style.GOLD,.95),2.2,true)
		if me.distance_to(there)>20: draw_line(me.move_toward(there,10),there.move_toward(me,12),Color(Style.GOLD,.45),1.8,true)
	for i in game.players.size():
		if not game.players[i].visible: continue
		var loc = point(game.players[i])
		if i == game.controlled:
			draw_circle(loc,9,Color(Style.LIME,.95),true,-1,true)
			draw_circle(loc,7,Style.NAVY,true,-1,true)
		draw_circle(loc,6,Color.WHITE if i<11 else Color("0b0d18"),true,-1,true)
		draw_circle(loc,4.4,game.kits[i/11].shirt,true,-1,true)
	draw_circle(point(game.ball),4.6,Style.NAVY,true,-1,true)
	draw_circle(point(game.ball),3.4,Color.WHITE,true,-1,true)

func point(body): return point_of(body.position)

func point_of(at: Vector3) -> Vector2:
	return Vector2(126,81.5)+Vector2(at.x,at.z)*2.4*(-1 if game.turned and not game.upfield() else 1)
