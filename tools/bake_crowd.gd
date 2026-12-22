extends SceneTree
## Renders the supporter atlas from the project's own athlete model.
## Rows 0-1 watch, rows 2-3 celebrate. Rows 4-7 repeat both as a shirt mask.
## Needs a display: godot --rendering-driver opengl3 --script tools/bake_crowd.gd
const CELL := Vector2i(96,160)
const OVER := 3
const WIDTH := 1.32

func _initialize():
	call_deferred("run")

func pose(model, n: int, cheer: bool):
	var rng := RandomNumberGenerator.new()
	rng.seed = n*31+int(cheer)
	model.animate(0,.016,false)
	var seated := n%2==0 and not cheer
	if seated:
		model.pelvis.position = Vector3(0,.50,.10)
		model.torso.rotation = Vector3(-.10-.16*rng.randf(),rng.randf_range(-.15,.15),0)
		for i in 2:
			model.thighs[i].rotation = Vector3(1.42,0,(i*2-1)*.13)
			model.knees[i].rotation = Vector3(-1.48,0,0)
			model.shoulders[i].rotation = Vector3(.62,0,(i*2-1)*.10)
			model.elbows[i].rotation = Vector3(.55+rng.randf()*.5,(i*2-1)*.62,0)
	else:
		for i in 2:
			model.shoulders[i].rotation = Vector3(.1+.3*rng.randf(),0,(i*2-1)*(.14+.12*rng.randf()))
			model.elbows[i].rotation = Vector3(.5+rng.randf()*1.1,(i*2-1)*.85,0)
	if cheer:
		model.torso.rotation = Vector3(.06,rng.randf_range(-.2,.2),rng.randf_range(-.08,.08))
		model.head.rotation = Vector3(.12,0,0)
		for i in 2:
			var side := i*2-1
			match n%4:
				0: # both fists up
					model.shoulders[i].rotation = Vector3(0,0,side*(2.62+.2*rng.randf()))
					model.elbows[i].rotation = Vector3(.3,0,side*.1)
				1: # clapping overhead
					model.shoulders[i].rotation = Vector3(2.5,0,side*.22)
					model.elbows[i].rotation = Vector3(.55,0,-side*.2)
				2: # one arm punching
					model.shoulders[i].rotation = Vector3(.2,0,side*(2.75 if i==1 else .5))
					model.elbows[i].rotation = Vector3(.35 if i==1 else 1.3,0,0)
				3: # arms wide
					model.shoulders[i].rotation = Vector3(0,0,side*(2.05+.2*rng.randf()))
					model.elbows[i].rotation = Vector3(.15,0,side*.25)
	# Hands, spine and collarbones follow from the posed joints.
	model._finish(0.0)

func run():
	var stage := SubViewport.new()
	stage.size = CELL*OVER
	stage.own_world_3d = true
	stage.transparent_bg = true
	stage.msaa_3d = Viewport.MSAA_4X
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	var camera := Camera3D.new()
	stage.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = WIDTH*CELL.y/CELL.x
	camera.position = Vector3(0,camera.size*.5+.45,-6)
	camera.look_at(Vector3(0,camera.size*.5-.03,0))
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c8d6ff")
	env.ambient_light_energy = .42
	camera.environment = env
	for spec in [[Vector3(-38,155,0),1.25,"fff1df"],[Vector3(-30,-60,0),.55,"a9c4ff"]]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = spec[0]
		light.light_energy = spec[1]
		light.light_color = Color(spec[2])
		stage.add_child(light)
	var sheet := Image.create_empty(CELL.x*8,CELL.y*8,false,Image.FORMAT_RGBA8)
	var trousers := ["151a26","2b3550","3a3a3e","22262e","4a4438","1b2338"]
	for cheer in 2:
		for n in 16:
			var passes: Array[Image] = []
			for white in 2:
				var model = preload("res://world/athlete.gd").new()
				stage.add_child(model)
				var legs := Color(trousers[n%6])
				var shirt := Color.WHITE if white else Color.BLACK
				var kit := {"shirt":shirt,"trim":shirt,"shorts":legs,"socks":legs,"pattern":"sleeves","plain":true}
				model.setup(0,n+2,(n*5+n/4)%4,[0,1,2,4,0,5,3,6][(n*3+n/5)%8],n%2,{"kit":kit,"accessory":3 if n%3 else 0,
					"height_cm":168+(n*7)%22,"weight_kg":66+(n*11)%30,"face":[0,4,3,0,5,0][n%6],"spectator":true},false)
				pose(model,n,cheer==1)
				for i in 3: await process_frame
				await RenderingServer.frame_post_draw
				var image := stage.get_texture().get_image()
				image.convert(Image.FORMAT_RGBA8)
				image.resize(CELL.x,CELL.y,Image.INTERPOLATE_LANCZOS)
				passes.append(image)
				model.free()
			var at := Vector2i(n%8*CELL.x,(n/8+cheer*2)*CELL.y)
			for y in CELL.y:
				for x in CELL.x:
					var black := passes[0].get_pixel(x,y)
					var white := passes[1].get_pixel(x,y)
					var gain := clampf((white.g-black.g)*1.08,0,1)
					var alpha := maxf(black.a,white.a)
					sheet.set_pixel(at.x+x,at.y+y,Color(black,alpha))
					sheet.set_pixel(at.x+x,at.y+y+CELL.y*4,Color(gain,gain,gain,1))
	# Bleed colour outwards so minified edges do not pick up black.
	sheet.fix_alpha_edges()
	assert(sheet.save_png("res://art/crowd.png")==OK)
	print("Baked ",sheet.get_size())
	quit()
