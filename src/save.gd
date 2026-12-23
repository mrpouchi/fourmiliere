extends RefCounted
## What survives between runs: unlocked items, the last ant played, the mute switch.
## One small JSON file, written whole to a temporary name and then moved into place.

const Content := preload("res://src/sim/content.gd")

var path := "user://fourmiliere_save.json"
var unlocked := {}              # every item id a run may offer
var last_char := "cracheuse"
var muted := false


## Reads the file; a missing or damaged file gives a fresh start. A damaged one is kept beside it, so the
## next save does not erase what could still be recovered.
func load_file() -> void:
	unlocked = {}
	for id: String in Content.ITEMS:
		if not id in Content.LOCKED:
			unlocked[id] = true
	if not FileAccess.file_exists(path):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary:
		var kept := path.get_basename() + ".bad.json"
		push_warning("save file unreadable, starting fresh; the old one is now %s" % kept)
		DirAccess.rename_absolute(path, kept)
		return
	var list = data.get("unlocked", [])
	if list is Array:
		for id in list:
			if Content.ITEMS.has(id):
				unlocked[id] = true
	if data.get("char", "") in Content.CHAR_IDS:
		last_char = data.char
	muted = data.get("muted", false) == true


## Writes the file.
func store() -> void:
	var extra := []
	for id in unlocked:
		if id in Content.LOCKED:
			extra.append(id)
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("save failed: %s" % error_string(FileAccess.get_open_error()))
		return
	var written := f.store_string(JSON.stringify({"unlocked": extra, "char": last_char, "muted": muted}))
	f.close()
	if not written:
		push_warning("save failed: could not write the file")
		return
	DirAccess.rename_absolute(tmp, path)
