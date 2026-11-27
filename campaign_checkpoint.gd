extends RefCounted

const PATH := "user://campaign-stage-start.json"
# Story resume point recorded after a victory (outro or next chapter's intro), so quitting between
# battles does not fall back to the start of the battle that was already won.
const STORY_PATH := "user://campaign-story-resume.json"


func store(snapshot: Dictionary) -> bool:
	if int(snapshot.get("stage", 0)) < 1 or snapshot.get("phase") != "blue" or snapshot.get("result") != "":
		return false
	var data := snapshot.duplicate()
	data.saved_at = int(Time.get_unix_time_from_system())
	var encoded := JSON.stringify(data)
	# The temporary file must share the destination directory for atomic replacement.
	var destination := ProjectSettings.globalize_path(PATH)
	var temporary := "%s.%d.%d.tmp" % [destination, OS.get_process_id(), Time.get_ticks_usec()]
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(encoded)
	file.close()
	if FileAccess.get_file_as_string(temporary) != encoded:
		DirAccess.remove_absolute(temporary)
		return false
	if DirAccess.rename_absolute(temporary, destination) != OK:
		DirAccess.remove_absolute(temporary)
		return false
	return true


static func _write_atomic(path: String, encoded: String) -> bool:
	var destination := ProjectSettings.globalize_path(path)
	var temporary := "%s.%d.%d.tmp" % [destination, OS.get_process_id(), Time.get_ticks_usec()]
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(encoded)
	file.close()
	if FileAccess.get_file_as_string(temporary) != encoded or DirAccess.rename_absolute(temporary, destination) != OK:
		DirAccess.remove_absolute(temporary)
		return false
	return true


func store_story(chapter: int, part: String, party: Array, path: String = STORY_PATH) -> bool:
	if chapter < 1 or part not in ["begin", "complete"]:
		return false
	var data := {"version": 1, "chapter": chapter, "part": part, "party": party.duplicate(true), "saved_at": int(Time.get_unix_time_from_system())}
	return _write_atomic(path, JSON.stringify(data))


func load_story(path: String = STORY_PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK or not parser.data is Dictionary:
		return {}
	var data: Dictionary = parser.data
	if int(data.get("version", 0)) != 1 or int(data.get("chapter", 0)) < 1 or str(data.get("part", "")) not in ["begin", "complete"] or not data.get("party", null) is Array:
		return {}
	return data
