extends Node3D
## Supporters drawn as instanced cards from a baked atlas. Two triangles each.
const CLOTHES := ["12151c","1c2333","2a2e36","4b5057","8f959c","d9dcdf","23406b","5a2630","3d4a38","74624a","c7b79a","30415c"]
var home := ShaderMaterial.new()
var away := ShaderMaterial.new()
var batches: Array[MultiMesh] = []
var attendance := 0
var clock := 0.0

func _init() -> void:
	name = "Crowd"
	for material in [home,away]:
		material.shader = preload("res://world/shaders/crowd.gdshader")
		material.set_shader_parameter("atlas",preload("res://art/crowd.png"))
		material.set_shader_parameter("shirts",preload("res://art/crowd.png"))

func fill(people: Dictionary, colours: Array, rng: RandomNumberGenerator) -> void:
	attendance = people.at.size()
	var card := _card()
	for end in 2:
		var seats := PackedInt32Array()
		for i in people.away.size():
			if people.away[i]==end: seats.append(i)
		if seats.is_empty(): continue
		# A coprime stride scatters the order, so trimming the visible count
		# thins every block evenly.
		var stride := 7919
		while seats.size()%stride==0: stride += 2
		var data := PackedFloat32Array()
		data.resize(seats.size()*20)
		var team: Color = colours[end]
		for n in seats.size():
			var i := seats[(n*stride)%seats.size()]
			var p: Vector3 = people.at[i]
			var tint := Color(CLOTHES[rng.randi_range(0,CLOTHES.size()-1)])
			if rng.randf()<(.94 if people.kop[i] else .50): tint = team.lerp(Color("3a4150"),rng.randf()*(.12 if people.kop[i] else .35))
			tint = tint.darkened(rng.randf()*.3).srgb_to_linear()
			var o := n*20
			data[o] = 1; data[o+3] = p.x+rng.randf_range(-.05,.05)
			data[o+5] = 1; data[o+7] = p.y
			data[o+10] = 1; data[o+11] = p.z+rng.randf_range(-.05,.05)
			data[o+12] = tint.r; data[o+13] = tint.g; data[o+14] = tint.b; data[o+15] = 1
			data[o+16] = rng.randf(); data[o+17] = rng.randf()
			data[o+18] = people.shade[i]*rng.randf_range(.72,1.06); data[o+19] = rng.randf()
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.use_custom_data = true
		batch.mesh = card
		batch.instance_count = seats.size()
		batch.buffer = data
		var node := MultiMeshInstance3D.new()
		node.multimesh = batch
		node.material_override = away if end else home
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.extra_cull_margin = 1.2
		add_child(node)
		batches.append(batch)

func _card() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Vector2 in [Vector2(0,0),Vector2(0,1),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(1,0)]:
		tool.set_uv(p)
		tool.set_normal(Vector3.BACK)
		tool.add_vertex(Vector3((p.x-.5)*1.32,p.y*2.2-.03,0))
	return tool.commit()

func density(share: float) -> void:
	for batch in batches:
		batch.visible_instance_count = roundi(batch.instance_count*share)

func light(tone: Color, power: float) -> void:
	for material in [home,away]:
		material.set_shader_parameter("light",tone)
		material.set_shader_parameter("power",power)

func flash(share: float) -> void:
	for material in [home,away]: material.set_shader_parameter("flashes",share)

func react(home_mood: float, away_mood: float) -> void:
	home.set_shader_parameter("excitement",home_mood)
	away.set_shader_parameter("excitement",away_mood)

func advance(delta: float) -> void:
	clock += delta
	home.set_shader_parameter("clock",clock)
	away.set_shader_parameter("clock",clock)
