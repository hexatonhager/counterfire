class_name CFUiSource
extends RefCounted
## The UI source text for the source checks: ui/game_ui.gd plus every ui/cf_*.gd
## helper file that audit item C3 moved out of it, joined in one string.
##
## The checks look for a menu label, a button id or a version tag in the UI code.
## The code is split over several files now, so the checks read them together and
## keep finding the label wherever it lives. Nothing else about a check changes.

static var _cache: String = ""

static func text() -> String:
	if _cache != "":
		return _cache
	var out: String = ""
	var dir: DirAccess = DirAccess.open("res://ui")
	if dir == null:
		return game_ui_text()
	var names: Array = []
	dir.list_dir_begin()
	var n: String = dir.get_next()
	while n != "":
		if not dir.current_is_dir() and n.ends_with(".gd"):
			names.append(n)
		n = dir.get_next()
	dir.list_dir_end()
	names.sort()
	# game_ui.gd last, then the helper files in name order.
	for nm in names:
		if nm != "game_ui.gd":
			out += FileAccess.get_file_as_string("res://ui/" + nm) + "\n"
	out += game_ui_text()
	_cache = out
	return out

static func game_ui_text() -> String:
	var path: String = "res://ui/" + "game_ui.gd"
	return FileAccess.get_file_as_string(path)
