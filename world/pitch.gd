extends Node3D
## Playing surface, paint and the blades drawn around low cameras.
const BLADES := 52000
const SPAN := 15.0
# Above this lens height a blade is thinner than a pixel at 1080p.
const LENS_LIMIT := 7.5
# Turf beyond the lines. The practice ground needs far more of it.
var ground := Vector2(136,96)
var surface := ShaderMaterial.new()
var blade_material := ShaderMaterial.new()
var blades: MultiMeshInstance3D
var density := 0
var clock := 0.0

func _ready() -> void:
	name = "Pitch"
	var field := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = ground
	field.mesh = plane
	surface.shader = preload("res://world/shaders/turf.gdshader")
	_textures(surface)
	field.material_override = surface
	field.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(field)

func _textures(material: ShaderMaterial) -> void:
	material.set_shader_parameter("turf",preload("res://art/turf.png"))
	material.set_shader_parameter("lawn",preload("res://art/ground/turf_photo.webp"))
	material.set_shader_parameter("relief",preload("res://art/ground/turf_normal.webp"))
	material.set_shader_parameter("earth",preload("res://art/ground/earth.webp"))

# Built on demand because most cameras never come low enough to need it.
func _grow() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for n in 4:
		var yaw := n*1.9+rng.randf()
		var side := Vector3(cos(yaw),0,sin(yaw))
		var out := Vector3(-side.z,0,side.x)
		var root := Vector3(rng.randf_range(-.034,.034),0,rng.randf_range(-.034,.034))
		var tall := rng.randf_range(.024,.046)
		var width := rng.randf_range(.0016,.0028)
		var mid := root+out*tall*.16+Vector3.UP*tall*.58
		var tip := root+out*tall*.52+Vector3.UP*tall
		for p: Vector3 in [root-side*width,mid-side*width*.8,root+side*width,
				root+side*width,mid-side*width*.8,mid+side*width*.8,
				mid-side*width*.8,tip,mid+side*width*.8]:
			tool.set_normal(Vector3.UP)
			tool.add_vertex(p)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = tool.commit()
	batch.instance_count = BLADES
	for i in BLADES:
		batch.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(rng.randf()*SPAN,0,rng.randf()*SPAN)))
		batch.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	blade_material.shader = preload("res://world/shaders/blades.gdshader")
	_textures(blade_material)
	blade_material.set_shader_parameter("span",SPAN)
	blades = MultiMeshInstance3D.new()
	blades.name = "Blades"
	blades.multimesh = batch
	blades.material_override = blade_material
	blades.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	blades.custom_aabb = AABB(Vector3(-70,-1,-50),Vector3(140,2,100))
	add_child(blades)
	for key in ["rings","wetness","cut"]:
		blade_material.set_shader_parameter(key,surface.get_shader_parameter(key))

func apply(level: int, rings: bool, wetness: float, cut := 0) -> void:
	density = level
	surface.set_shader_parameter("detailed",level > 0)
	for material in [surface,blade_material]:
		material.set_shader_parameter("rings",rings)
		material.set_shader_parameter("cut",cut)
		material.set_shader_parameter("wetness",wetness)

func tint(hue: Vector3) -> void:
	for material in [surface,blade_material]: material.set_shader_parameter("hue",hue)

func follow(lens: Vector3, delta: float) -> void:
	var wanted := density > 0 and lens.y < LENS_LIMIT
	if wanted and blades == null:
		_grow()
	if blades == null:
		return
	blades.visible = wanted
	if wanted:
		clock += delta
		blade_material.set_shader_parameter("clock",clock)
		var share := clampf((LENS_LIMIT-lens.y)/3.0,.25,1.0)*(1.0 if density == 2 else .42)
		blades.multimesh.visible_instance_count = int(BLADES*share)
