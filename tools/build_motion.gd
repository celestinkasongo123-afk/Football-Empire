extends SceneTree
# Packs the tables of tools/bake_motion.py: godot --headless --path . --script tools/build_motion.gd -- FILE.json
func _initialize():
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	var clips := {}
	for name in data:
		var rows: Array = data[name].rows
		var hips := PackedVector3Array()
		var turns := PackedVector4Array()
		for row in rows:
			hips.append(Vector3(row[0],row[1],row[2]))
			for i in 13: turns.append(Vector4(row[3+i*4],row[4+i*4],row[5+i*4],row[6+i*4]).normalized())
		clips[name] = {"count":rows.size(),"hips":hips,"turns":turns,"leg":int(data[name].leg),"span":float(data[name].get("span",0)),"stands":PackedByteArray(data[name].get("stands",[]))}
	var store := Resource.new()
	store.set_meta("clips",clips)
	assert(ResourceSaver.save(store,"res://art/athlete/motion.res",ResourceSaver.FLAG_COMPRESS)==OK)
	print("Motion clips: ",clips.size())
	quit()
