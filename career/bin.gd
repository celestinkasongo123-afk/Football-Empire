extends RefCounted
## Deleted careers. They leave the list at once, but the last few stay in a folder of their
## own with everything that belongs to them, and can be brought back.

const FOLDER := "user://deleted/"
const KEEP := 5
const PARTS := ["",".bak",".manual",".manual.bak"]	# the save, the autosave before it, the checkpoint
const Career = preload("res://career/career.gd")
const Album = preload("res://career/album.gd")

static func photos(kind: String, slot: int) -> String: return "%s/%s_%d"%[Album.DIR,kind,slot]

## Puts a career into the bin. False when it could not be moved; then it stays where it is.
static func throw(kind: String, slot: int) -> bool:
	var from: String = Career.slot_path(kind,slot)
	if not PARTS.any(func(part): return FileAccess.file_exists(from+part)): return false
	Album.wait()
	var base := "%s_%d_%d"%[kind,slot,int(Time.get_unix_time_from_system())]
	var id := base
	var n := 1
	while DirAccess.dir_exists_absolute(FOLDER+id):
		n += 1
		id = "%s%03d"%[base,n]
	if DirAccess.make_dir_recursive_absolute(FOLDER+id) != OK: return false
	var moved := []
	for part in PARTS:
		if not FileAccess.file_exists(from+part): continue
		if DirAccess.rename_absolute(from+part,FOLDER+id+"/career"+part) != OK:
			for done in moved: DirAccess.rename_absolute(FOLDER+id+"/career"+done,from+done)
			DirAccess.remove_absolute(FOLDER+id)
			return false
		moved.append(part)
	if DirAccess.dir_exists_absolute(photos(kind,slot)): DirAccess.rename_absolute(photos(kind,slot),FOLDER+id+"/photos")
	for old in list().slice(KEEP): erase(old.id)
	return true

## Everything in the bin, the newest first: id, kind, slot, time.
static func list() -> Array:
	var out := []
	if not DirAccess.dir_exists_absolute(FOLDER): return out
	for name in DirAccess.get_directories_at(FOLDER):
		var part := name.split("_")
		if part.size() != 3 or part[0] not in ["player","manager"] or not part[1].is_valid_int() or not part[2].is_valid_int(): continue
		if not PARTS.any(func(p): return FileAccess.file_exists(FOLDER+name+"/career"+p)): continue
		out.append({"id":name,"kind":part[0],"slot":int(part[1]),"time":int(part[2])})
	out.sort_custom(func(a,b): return a.time > b.time)
	return out

## The save inside, for its name and club.
static func read(id: String) -> Dictionary:
	for part in PARTS:
		var data: Dictionary = Career.Storage.read(FOLDER+id+"/career"+part)
		if not data.is_empty(): return data
	return {}

## Back into the list, into its old place when that is free. The number of the place or -1.
static func restore(id: String) -> int:
	var row: Array = list().filter(func(r): return r.id == id)
	if row.is_empty(): return -1
	var kind: String = row[0].kind
	var slot: int = row[0].slot
	var taken := func(n: int) -> bool: return PARTS.any(func(part): return FileAccess.file_exists(Career.slot_path(kind,n)+part))
	if taken.call(slot):
		slot = 0
		while taken.call(slot): slot += 1
	var to: String = Career.slot_path(kind,slot)
	for part in PARTS:
		if FileAccess.file_exists(FOLDER+id+"/career"+part) and DirAccess.rename_absolute(FOLDER+id+"/career"+part,to+part) != OK: return -1
	if DirAccess.dir_exists_absolute(FOLDER+id+"/photos") and not DirAccess.dir_exists_absolute(photos(kind,slot)):
		DirAccess.make_dir_recursive_absolute(Album.DIR)
		DirAccess.rename_absolute(FOLDER+id+"/photos",photos(kind,slot))
	DirAccess.remove_absolute(FOLDER+id)
	return slot

## Gone for good. Only takes away what the game itself has put there.
static func erase(id: String) -> void:
	for part in PARTS: if FileAccess.file_exists(FOLDER+id+"/career"+part): DirAccess.remove_absolute(FOLDER+id+"/career"+part)
	if DirAccess.dir_exists_absolute(FOLDER+id+"/photos"):
		for file in DirAccess.get_files_at(FOLDER+id+"/photos"): if file.ends_with(".webp"): DirAccess.remove_absolute(FOLDER+id+"/photos/"+file)
		DirAccess.remove_absolute(FOLDER+id+"/photos")
	DirAccess.remove_absolute(FOLDER+id)
