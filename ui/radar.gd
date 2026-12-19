extends Control
var game
func _draw():
	if not is_instance_valid(game):
		return
	var box = Rect2(0,0,252,163)
	draw_rect(box,Color("06182aaa"))
	draw_rect(box,Color.WHITE,false,1)
	draw_line(Vector2(126,0),Vector2(126,163),Color.WHITE)
	draw_arc(box.get_center(),22,0,TAU,32,Color.WHITE)
	for x in [0,212]:
		draw_rect(Rect2(x,33,40,97),Color.WHITE,false)
	for i in game.players.size():
		if not game.players[i].visible: continue
		var color = game.kits[i/11].shirt
		var loc = point(game.players[i])
		if i == game.controlled:
			draw_circle(loc,8,Color("ceff40"))
		draw_circle(loc,5.5,Color.WHITE if i<11 else Color.BLACK)
		draw_circle(loc,4,color)
	draw_circle(point(game.ball),4,Color.WHITE)
func point(body):
	return Vector2(126,81.5)+Vector2(body.position.x,body.position.z)*2.4
