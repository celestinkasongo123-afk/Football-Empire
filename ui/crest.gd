extends Control

const COLORS = ["1453de","008071","b62433","ad163e","7735bb","246143","ebb62c","0e4c78","ce4421","8e3366","00a0b2","3556ba"]
const TEXT = ["NFC","EMC","WBU","RDG","KVA","HIL","HAV","STM","ASH","OAK","RIV","CAL"]
var club:int

func _draw():
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*size.x/120.0)
	var base = Color(COLORS[club])
	var trim = Color("fff3d3") if club%2 else Color("ecfbff")
	var navy = Color("061636")
	for k in 3:
		var offset = 5*k
		var shape = PackedVector2Array([Vector2(60,4),Vector2(114,16),Vector2(108,79),Vector2(95,101),Vector2(60,124),Vector2(25,101),Vector2(12,79),Vector2(6,16)])
		for i in shape.size():
			shape[i] = shape[i].move_toward(Vector2(60,59),offset*1.4)
		draw_colored_polygon(shape,[trim,navy,base][k])
	if club%3==0:
		for x in [35,55,75]:
			draw_rect(Rect2(x,25,10,65),trim)
	elif club%3==1:
		draw_polyline([Vector2(24,42),Vector2(60,24),Vector2(96,42)],trim,8,true)
		draw_polyline([Vector2(31,76),Vector2(60,96),Vector2(89,76)],trim,8,true)
	else:
		draw_circle(Vector2(60,60),34,trim,false,8,true)
	draw_rect(Rect2(14,43,92,34),navy)
	draw_string(preload("res://art/Interface.ttf"),Vector2(14,71),TEXT[club],HORIZONTAL_ALIGNMENT_CENTER,92,33,trim)
