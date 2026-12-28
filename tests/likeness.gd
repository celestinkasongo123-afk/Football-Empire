extends SceneTree

const Career = preload("res://career/career.gd")
const R = preload("res://career/registrations.gd")
const Look = preload("res://world/athlete_look.gd")
const Faces = preload("res://ui/faces.gd")
const Match = preload("res://game/match.gd")
const CLUB = "en.afc-bournemouth"
const KROUPI = "tm-955357"

func _initialize():
	call_deferred("run")

func run():
	assert(OS.get_environment("FE_TEST")=="1")
	test_planes()
	var c = Career.new()
	c.begin("player",3,0,false)
	var league = c.Universe.db.competitions[0]
	assert(CLUB in league.clubs and league.clubs.size()==20)
	var total = 0
	var shapes = {}
	for club in league.clubs:
		for row in R.squads.clubs[club]:
			var card = R.card(row[0])
			var described = Look.likeness(card)
			assert(described.has("cut"),card.name)
			var resolved = Look.resolve(Look.identity(card,0),-1,-1,card)
			assert(resolved.hair==described.cut and resolved.tone==described.skin)
			assert(resolved.eyes==described.eyes and resolved.shade==described.shade)
			total += 1
			if club==CLUB:
				assert(described.pulls.size()==Career.LOOK_SLIDERS)
				shapes[str(described.pulls)] = true
	assert(shapes.size()==25 and total==497)
	print(total," profiles across ",league.clubs.size()," clubs, ",shapes.size()," unique Bournemouth sculpts")

	# Simulate a pre-update opponent saved with his UID and no cosmetic fields.
	var slot = -1
	var plan = R.plan(CLUB,true)
	for i in plan:
		if plan[i].uid==KROUPI: slot = i
	assert(slot>=0 and c.squad()[slot].uid==KROUPI)
	var old = c.squad()[slot].duplicate(true)
	assert(not old.has("skin"))
	var game = Match.new()
	preload("res://game/controls.gd").install()
	game.configure("manager",70,0)
	game.lineup = c.rosters[1].slice(0,11)+c.squad().slice(0,11)
	assert(slot<11)
	root.add_child(game)
	var player = game.players[11+slot]
	check_kroupi(player,"head")
	var dimensions = player.body.scale
	var original = player.face.mesh
	test_lens(player)
	assert(player.face.mesh==original)
	var other = game.players[0]
	game.dress(other,0,{"uid":"tm-465555","position":"GK"})
	assert(other.beard!=null)
	test_lens(other)
	# A change of team or number cannot change the player.
	game.dress(player,7,old.merged({"shirt":17,"number":8},true))
	assert(player.face.mesh==original and player.body.scale.is_equal_approx(dimensions))
	player.cinematic = true
	player.setup(0,9,-1,-1,-1,old)
	check_kroupi(player,"face")
	assert(player.face.mesh!=original and player.body.scale.is_equal_approx(dimensions))
	assert(not old.has("skin") and not old.has("pulls"))

	assert(R.take_over(c,slot))
	var saved = Career.new()
	assert(saved.resume("player"))
	var p = saved.squad()[9]
	assert(p.uid==KROUPI and p.id==10 and p.cut==31 and p.physique==3)
	assert(p.pulls==Look.described[KROUPI].pulls)
	player.cinematic = false
	game.lineup = saved.match_squads()
	game.mode = "player"
	game.dress(player,9,p)
	check_kroupi(player,"head")
	assert(player.body.scale.is_equal_approx(dimensions))
	var key = Faces.key_for(p,{})
	p.physique = 1
	assert(Faces.key_for(p,{})!=key)
	p.cut = 32
	p.eyes = 1
	p.shade = 4
	p.skin = 1
	saved._save()
	assert(saved.resume("player"))
	game.dress(player,9,saved.squad()[9])
	assert(player.look.hair==32 and player.look.eyes==1 and player.look.shade==4)
	assert(player.body.scale.x<dimensions.x and is_equal_approx(player.body.scale.y,dimensions.y))
	assert(player.get_node("Body/Limbs").material_override.get_shader_parameter("definition")<0)
	print("Kroupi opponent, transfer, portrait, takeover, save, custom build and edit passed")
	game.free()
	var app = preload("res://main.tscn").instantiate()
	root.add_child(app)
	assert(app.career.resume("player"))
	app.profile()
	var form = app.creator
	assert(form.value.cut==32 and form.value.eyes==1)
	form.step("shirt",1)
	var shirt = form.details().shirt
	form.draw(1)
	form.restore_squad_look()
	assert(form.details().shirt==shirt and form.value.cut==31 and form.value.physique==3)
	assert(form.pulls==Look.described[KROUPI].pulls)
	assert(app.career.squad()[9].eyes==1)
	form.leave()
	app.profile()
	assert(form.value.cut==32)
	form.restore_squad_look()
	form.save()
	assert(saved.resume("player") and saved.squad()[9].cut==31 and saved.squad()[9].eyes==0)
	print("Squad look preview, cancel and save passed")
	quit()

func check_kroupi(player,prefix):
	assert(player.look.shade==8 and player.look.tone==3 and player.look.eyes==0)
	assert(player.look.hair==31 and player.look.colour_id==0 and player.beard==null)
	assert(player.face.mesh!=Look.mesh(prefix+"3"))
	assert(player.face.mesh.get_blend_shape_count()==4)
	var arrays = player.face.mesh.surface_get_arrays(0)
	assert(arrays[Mesh.ARRAY_TEX_UV2].size()==arrays[Mesh.ARRAY_VERTEX].size())
	assert(player.face.material_override.get_shader_parameter("eye_row")==0.0)
	assert(player.face.material_override.get_shader_parameter("line_up")>0.0)
	assert(not player.strands.is_empty())

func test_lens(player):
	var camera = Camera3D.new()
	root.add_child(camera)
	var original = player.face.mesh
	var distant = player.hair
	var stubble = player.beard
	camera.fov = 50
	var point = player.head.global_position
	camera.position = point + Vector3.BACK*2
	player.face.set_blend_shape_value(1,.47)
	player.frame_detail(camera)
	assert(player.close_up and player.hair.visible and not distant.visible)
	assert(player.face.mesh.surface_get_array_len(0)>original.surface_get_array_len(0))
	assert(is_equal_approx(player.face.get_blend_shape_value(1),.47))
	if stubble: assert(not stubble.visible and player.beard.visible)
	var close_mesh = player.face.mesh
	player.own_clock = 0.0
	player.head_turn = 0.0
	player.gaze = player.global_transform * Vector3(3,0,-4)
	player._look_around(.05)
	var glance = player.face.material_override.get_shader_parameter("glance")
	assert(glance.x < 0 and glance.x >= -.46 and glance.y > 0)
	player.gaze = Vector3.INF
	camera.position = point + Vector3.BACK*4.6
	player.frame_detail(camera)
	assert(player.close_up)
	camera.position = point + Vector3.BACK*10
	player.frame_detail(camera)
	assert(not player.close_up and player.face.mesh==original and distant.visible)
	assert(player.face.material_override.get_shader_parameter("glance")==Vector2.ZERO)
	if stubble: assert(player.beard==stubble and stubble.visible)
	camera.fov = 15
	player.frame_detail(camera)
	assert(player.close_up and player.face.mesh==close_mesh)
	var quality = player.Groom.quality
	player.Groom.quality = 0
	player.frame_detail(camera)
	assert(not player.close_up)
	player.Groom.quality = quality
	camera.free()

func test_planes():
	for prefix in ["head","face"]:
		for index in Look.FACES:
			var base = Look.sculpt(prefix,index,[])
			assert(base == Look.sculpt(prefix,index,[],false,"unregistered"))
			assert(base.get_blend_shape_count()==4)
			var original_size = Look.mesh(prefix+str(index)).surface_get_array_len(0)
			if prefix=="face": assert(base.surface_get_array_len(0)>original_size)
			else: assert(base.surface_get_array_len(0)==original_size)
		for uid in Look.Planes.CUSTOM:
			var index = Look.Planes.CUSTOM[uid][0]
			var standard = Look.sculpt(prefix,index,[])
			var custom = Look.sculpt(prefix,index,[],false,uid)
			assert(standard != custom)
			assert(custom == Look.sculpt(prefix,index,[],false,uid))
			var other = (index+1)%Look.FACES
			assert(Look.sculpt(prefix,other,[],false,uid)==Look.sculpt(prefix,other,[]))
			var a = standard.surface_get_arrays(0)
			var b = custom.surface_get_arrays(0)
			var distance = 0.0
			for i in a[Mesh.ARRAY_VERTEX].size():
				var normal = b[Mesh.ARRAY_NORMAL][i]
				assert(normal.is_finite() and is_equal_approx(normal.length(),1.0))
				distance = maxf(distance,a[Mesh.ARRAY_VERTEX][i].distance_to(b[Mesh.ARRAY_VERTEX][i]))
			assert(distance > .0005 and distance < .016)
			assert(a[Mesh.ARRAY_INDEX] == b[Mesh.ARRAY_INDEX])
	print("12 bases and six custom sculpts checked at both detail levels")
