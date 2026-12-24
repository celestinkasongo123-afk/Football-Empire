extends RefCounted
## The photographs of a career. The pictures lie in a folder next to the save,
## the list of them in the career itself. A save works without the folder, the
## news then show other pictures.

const KEEP := 64
const DIR := "user://photos"
static var work := -1

static func folder(c) -> String: return "%s/%s_%d"%[DIR,c.mode,c.slot]
static func path(c, file: String) -> String: return folder(c)+"/"+file
static func list(c) -> Array: return c.legacy.get("album",[])

## Writes new pictures on another thread and returns their entries.
## Each picture is {image,kind,weight,minute} and may name a player in `who`.
static func store(c, pictures: Array, note := {}) -> Array:
	if pictures.is_empty() or c.mode == "": return []
	var book: Dictionary = c.Legacy.ready(c)
	var rows: Array = book.get_or_add("album",[])
	if rows.is_empty() and int(book.get("album_n",0)) == 0: _clear(c)
	DirAccess.make_dir_recursive_absolute(folder(c))
	var out := []
	var jobs := []
	for picture in pictures:
		book.album_n = int(book.get("album_n",0))+1
		var row := {"file":"p%05d.webp"%book.album_n,"kind":picture.kind,"weight":int(picture.weight),"season":c.season,"week":mini(c.week,c.rounds()),"minute":int(picture.get("minute",0))}
		row.merge(note,true)
		for field in ["who","name","goal","club"]: if picture.has(field): row[field] = picture[field]
		rows.push_front(row)
		out.append(row)
		if picture.get("image") is Image: jobs.append([picture.image,path(c,row.file)])
	_prune(c,rows)
	if not jobs.is_empty():
		wait()
		work = WorkerThreadPool.add_task(func(): for job in jobs: job[0].save_webp(job[1],true,.80))
	return out

static func wait() -> void:
	if work >= 0: WorkerThreadPool.wait_for_task_completion(work)
	work = -1

## The oldest ordinary pictures go first, great moments stay.
static func _prune(c, rows: Array) -> void:
	while rows.size() > KEEP:
		var worst := -1
		for i in range(rows.size()-1,11,-1):
			if worst < 0 or rows[i].weight < rows[worst].weight: worst = i
		if worst < 0: worst = rows.size()-1
		DirAccess.remove_absolute(path(c,rows[worst].file))
		rows.remove_at(worst)

## Pictures of an older career that used the same place.
static func _clear(c) -> void:
	if not DirAccess.dir_exists_absolute(folder(c)): return
	for file in DirAccess.get_files_at(folder(c)):
		if file.begins_with("p") and file.length() == 11 and file.ends_with(".webp"): DirAccess.remove_absolute(folder(c)+"/"+file)

## The best picture of a round, if somebody took one.
static func find(c, season: int, week: int, kinds := [], who := -1) -> Dictionary:
	var best := {}
	for row in list(c):
		if row.season != season or row.week != week or not kinds.is_empty() and row.kind not in kinds or who >= 0 and row.get("who",-1) != who: continue
		if best.is_empty() or row.weight > best.weight: best = row
	return best
