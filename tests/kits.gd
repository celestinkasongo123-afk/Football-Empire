extends SceneTree

const Kits = preload("res://game/kits.gd")

func _initialize():
	var model := preload("res://world/athlete.gd").new()
	root.add_child(model)
	var patterns := {}
	var shirts := {}
	for home in 36:
		var kit: Dictionary = Kits.pair(home,home)[0]
		patterns[kit.pattern] = true
		shirts[kit.shirt] = true
		for away in 36:
			var sides := Kits.pair(home,away)
			assert(sides[0].shirt == kit.shirt)
			var colours := [sides[0].shirt,sides[1].shirt,sides[0].keeper,sides[1].keeper]
			for i in colours.size():
				for j in i:
					assert(Kits.distance(colours[i],colours[j]) >= .65)
		for keeper in [false,true]:
			model.setup(0,8,0,0,0,{"kit":kit},keeper)
			var shirt: Color = kit.keeper if keeper else kit.shirt
			# Read the colours back from the material the mesh is drawn with.
			assert(model.outfit.mesh.get_surface_count() == 1)
			assert(worn(model,"shirt").to_html() == shirt.to_html())
			assert(worn(model,"shorts").to_html() == (Color("182239") if keeper else kit.shorts).to_html())
			var bg := shirt.srgb_to_linear().get_luminance()+.05
			var ink := worn(model,"ink").srgb_to_linear().get_luminance()+.05
			assert(maxf(bg,ink)/minf(bg,ink) >= 4.5)
	assert(patterns.size() == 6 and shirts.size() == 36)
	print("36 club kits, shirt numbers and 1296 fixtures passed")
	quit()

func worn(model: Node3D, part: String) -> Color:
	return model.outfit.material_override.get_shader_parameter(part)
