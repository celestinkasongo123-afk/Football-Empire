extends RefCounted

# Older saves use Godot's length-prefixed store_var directly.
# V3 adds a magic header and checksum before data is deserialized.
const MAGIC := 0x33434546
const MAX_BYTES := 128 * 1024 * 1024

static func digest(bytes: PackedByteArray) -> PackedByteArray:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(bytes)
	return ctx.finish()

static func read(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if not file or file.get_length() < 8 or file.get_length() > MAX_BYTES:
		return {}
	var value
	var header := file.get_32()
	if header == MAGIC:
		if file.get_length() < 40:
			return {}
		var expected := file.get_buffer(32)
		var bytes := file.get_buffer(file.get_length() - 36)
		if digest(bytes) != expected:
			return {}
		value = bytes_to_var(bytes)
		if not value is Dictionary or value.get("version") not in [3,4]:
			return {}
	else:
		if header != file.get_length() - 4:
			return {}
		file.seek(0)
		value = file.get_var(false)
		if not value is Dictionary or value.get("version") not in [1,2]:
			return {}
	return value

static func write(path: String, data: Dictionary, backup: bool) -> bool:
	var bytes := var_to_bytes(data)
	if bytes.size() + 36 > MAX_BYTES:
		return false
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if not file:
		return false
	file.store_32(MAGIC)
	file.store_buffer(digest(bytes))
	file.store_buffer(bytes)
	file.flush()
	var result := file.get_error()
	file.close()
	if result != OK:
		return false
	if backup and FileAccess.file_exists(path):
		if DirAccess.copy_absolute(path, path + ".bak.tmp") != OK:
			return false
		if DirAccess.rename_absolute(path + ".bak.tmp", path + ".bak") != OK:
			return false
	return DirAccess.rename_absolute(path + ".tmp", path) == OK
