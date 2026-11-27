extends RefCounted

const PATH := "user://campaign-stage-start.json"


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
