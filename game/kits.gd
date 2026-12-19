extends RefCounted

# In club ID order. Shirt, trim, shorts, socks and tailoring.
const CLUBS := [
	["1751ff","ffffff","edf3ff","1751ff","chevron"],
	["ff590c","10172b","182239","ff590c","yoke"],
	["78dcff","61213a","ffffff","ffffff","sleeves"],
	["de1032","ffffff","ffffff","de1032","stripe"],
	["641ab0","ffc548","361654","641ab0","band"],
	["fff1cc","123258","123258","fff1cc","hoops"],
	["007158","ffffff","007158","ffffff","sleeves"],
	["181d2f","f7c246","181d2f","181d2f","stripe"],
	["9f143f","a9ebff","ffffff","9f143f","yoke"],
	["ffdb16","141931","141931","ffdb16","band"],
	["0ce0de","093078","093078","0ce0de","chevron"],
	["f9fcff","dc1c44","f9fcff","f9fcff","hoops"],

	["cf1244","132752","132752","cf1244","hoops"],
	["243986","ffae1e","243986","ffffff","sleeves"],
	["faf7eb","2841b4","2841b4","faf7eb","band"],
	["ffd038","2343ce","2343ce","ffffff","chevron"],
	["137545","ffdb44","ffffff","137545","stripe"],
	["ec6330","ffffff","ec6330","ffffff","sleeves"],
	["61263f","ffd386","61263f","61263f","yoke"],
	["81ffbf","142037","142037","81ffbf","band"],
	["201b28","ff3865","201b28","ff3865","chevron"],
	["56baff","ffffff","ffffff","56baff","stripe"],
	["ecbbff","492367","492367","ecbbff","yoke"],
	["04489d","ffffff","04489d","ffffff","hoops"],

	["fcfaff","272730","272730","fcfaff","stripe"],
	["991120","f7ca52","ffffff","991120","chevron"],
	["1340ee","111529","111529","1340ee","hoops"],
	["ffc440","5e1734","5e1734","ffc440","sleeves"],
	["098a85","ffffff","ffffff","098a85","band"],
	["292341","c7fd40","292341","292341","yoke"],
	["ba60ed","301846","301846","ba60ed","stripe"],
	["ff475f","ffffff","ff475f","ffffff","band"],
	["3fcfff","101f5b","ffffff","3fcfff","yoke"],
	["205528","fff6d9","ffffff","205528","hoops"],
	["ff9466","26303f","26303f","ff9466","chevron"],
	["233751","ffffff","ffffff","233751","sleeves"]
]

static func _club(id: int) -> Dictionary:
	var row: Array = CLUBS[posmod(id,CLUBS.size())]
	return {"shirt":Color(row[0]), "trim":Color(row[1]), "shorts":Color(row[2]),
		"socks":Color(row[3]), "pattern":row[4]}

static func distance(a: Color, b: Color) -> float:
	return Vector3(a.r-b.r,a.g-b.g,a.b-b.b).length()

static func pair(home_id: int, away_id: int) -> Array:
	var home := _club(home_id)
	var away := _club(away_id)
	if distance(home.shirt,away.shirt) < .65:
		# Keep club colours as trim on the change strip.
		away.trim = away.shirt
		away.shirt = Color("111328") if distance(home.shirt,Color("111328")) > distance(home.shirt,Color.WHITE) else Color.WHITE
		away.shorts = away.shirt
		away.socks = away.shirt
	# Maximise separation from both outfield sides and the other keeper.
	var used := [home.shirt,away.shirt]
	for kit in [home,away]:
		var best := -1.0
		for hex in ["ffde39","45edb2","ff269e","963fff","ff5614","20dbff","101321","fafafa","112dff","c0ff04"]:
			var option := Color(hex)
			var nearest := INF
			for worn in used:
				nearest = minf(nearest,distance(option,worn))
			if nearest > best:
				best = nearest
				kit.keeper = option
		used.append(kit.keeper)
	return [home,away]
