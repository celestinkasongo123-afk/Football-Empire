extends SceneTree

const Look := preload("res://world/athlete_look.gd")

func _initialize():
	call_deferred("run")

func run():
	var preview := preload("res://ui/player_preview.gd").new()
	preview.size = Vector2(804,804)
	root.add_child(preview)
	preview.show_kit(0,1,2)
	var player = preview.model
	assert(player.number_text == "10")
	var ten := lettering(player)
	assert(player.cinematic)
	var portrait := face_vertices(player)
	var initial_height: float = player.head.global_position.y
	var initial_width: float = player.body.scale.x
	for i in 4:
		var profile := {"height_cm":203, "weight_kg":106, "shirt":99, "position":"GK",
			"face":i, "accessory":i, "celebration":i%3}
		preview.show_kit(i,i,i,profile)
		assert(player.keeper and player.number_text == "99")
		# The printed sheet itself must carry a different, visible number.
		assert(lettering(player) != ten and ink(lettering(player)) > .06)
		assert(player.head.global_position.y > initial_height)
		assert(player.body.scale.x > initial_width)
		assert(player.get_child_count() == 1)
		assert(player.celebration == i%3)
		preview.celebrate()
		preview._process(.52)
		assert(player.elbows[1].global_position.y > player.pelvis.global_position.y + .4)
		preview._process(1.5)
		assert(player.event.is_empty())
		preview.zoom()
		preview.turn()
	assert(player.head.global_transform.is_finite())
	player.cinematic = false
	player.setup(0,10,0,1,2)
	var match_vertices := face_vertices(player)
	assert(match_vertices > 800 and match_vertices < portrait)
	var shared: Mesh = player.face.mesh
	player.setup(0,10,0,1,2)
	assert(player.face.mesh == shared)
	player.rotation.y = 0
	assert(not player.keeper)
	for kind in player.DURATIONS:
		player.action(kind,-1.0)
		if kind == "header": player.elapsed = 0.0	# with the way up
		var duration: float = player.DURATIONS[kind]
		player.animate(0,1.0/60,false)
		player.animate(0,duration*.45-1.0/60,false)
		match kind:
			"slide","block": assert(player.pelvis.position.y < .75)
			"dive","stretch": assert(player.head.global_position.x < -.7)
			"catch": assert(player.hands().z < player.torso.global_position.z-.3 and player.hands().y > 1.1)
			"claim": assert(player.hands().y > 1.7 and player.pelvis.position.y > 1.1)
			"header": assert(player.pelvis.position.y > 1.0)
			"scissor": assert(player.head.global_position.y < .8)
			"celebrate": assert(player.elbows[1].global_position.y > player.shoulders[1].global_position.y)
		player.animate(0,duration,false)
		# Standing about, the weight goes from one foot to the other.
		assert(player.event.is_empty() and absf(player.pelvis.position.x) < .13,kind)
	for step in 240:
		player.animate(8,1.0/60,step%60 == 0)
		for foot in player.feet:
			assert(foot.global_transform.is_finite() and foot.global_position.y >= .08)
	var ball := preload("res://world/ball.gd").new()
	root.add_child(ball)
	var mesh: ArrayMesh = ball.get_child(0).mesh
	assert(mesh.surface_get_array_index_len(0) == (12*5+20*6)*3*5*3)
	for vertex in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		assert(vertex.length() > .109 and vertex.length() <= .11001)
	print("Athlete customization, preview, 8 actions, locomotion and ball geometry passed")
	quit()


func lettering(player: Node3D) -> PackedByteArray:
	var sheet: Texture2D = player.outfit.material_override.get_shader_parameter("letters")
	return sheet.get_image().get_data()

func ink(pixels: PackedByteArray) -> float:
	var total := 0
	for i in range(0,pixels.size(),37):
		total += pixels[i]
	return total/255.0/(pixels.size()/37.0)

func face_vertices(player: Node3D) -> int:
	var mesh: ArrayMesh = player.face.mesh
	# Skinned heads are stored where they sit on the standing body.
	var skull: Vector3 = Look.frame(Look.BONES.find("Head")).origin
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for index in points.size():
		assert(points[index].is_finite() and normals[index].is_finite())
		assert(points[index].distance_to(skull) < .32)
		assert(is_equal_approx(normals[index].length(),1.0))
	return points.size()
