extends Control

# Screen-printed pitch diagram and a panelled football.
const LIME = Color("cbff40")
const DARK = Color("101d35")
func _draw():
	draw_rect(Rect2(0,0,1920,1080),DARK)
	draw_colored_polygon([Vector2(1040,0),Vector2(1920,0),Vector2(1920,1080),Vector2(680,1080)],Color("2154ec"))
	for i in 34:
		draw_line(Vector2(1040+i*38,0),Vector2(680+i*38,1080),Color("365fee"),2)
	draw_set_transform(Vector2(1460,540),-0.32)
	for r in [408,420,552]:
		draw_arc(Vector2.ZERO,r,0,TAU,140,Color("7098ff"),2,true)
	for y in [-240,-205,125,175]:
		draw_line(Vector2(-670,y),Vector2(50,y),LIME,10,true)
	draw_circle(Vector2(24,38),337,DARK,true,-1,true)
	draw_circle(Vector2.ZERO,335,Color("f1f5ff"),true,-1,true)
	for i in 5:
		var dir = Vector2.from_angle(TAU*i/5-1.57)
		var side = dir.orthogonal()
		var points = PackedVector2Array()
		for p in [Vector2(0,188),Vector2(99,247),Vector2(84,320),Vector2(0,334),Vector2(-84,320),Vector2(-99,247)]:
			points.append(dir*p.y+side*p.x)
		draw_colored_polygon(points,DARK)
		draw_line(dir*90,dir*200,DARK,10,true)
		draw_line(points[1],points[5].rotated(-TAU/5),DARK,10,true)
	var center = PackedVector2Array()
	for i in 5:
		center.append(Vector2.from_angle(TAU*i/5-1.57)*119)
	draw_colored_polygon(center,DARK)
