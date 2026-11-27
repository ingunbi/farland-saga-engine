extends RefCounted

const PATH := "user://campaign-additions.json"

var chapters: Dictionary = {}


func _init() -> void:
	if not FileAccess.file_exists(PATH):
		return
	var manifest: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if manifest is Dictionary and manifest.get("chapters") is Dictionary:
		chapters = manifest.chapters
	else:
		push_warning("campaign-additions.json: expected a chapters object")


func chapter(number: int) -> Dictionary:
	var entry: Variant = chapters.get(str(number))
	return entry if entry is Dictionary else {}


static func pages(entries: Variant) -> Array:
	var nodes: Array = []
	if not entries is Array:
		return nodes
	for entry in entries:
		if not entry is Dictionary or not entry.get("text") is String:
			continue
		var line: String = entry.text.strip_edges()
		if line.is_empty():
			continue
		nodes.append({
			"type": "dialogue",
			"name": str(entry.get("name", "")),
			"text": line,
			"speaker": 0,
			"portrait": "*",
		})
	return nodes


func triggers(number: int) -> Array[Dictionary]:
	var rules: Array[Dictionary] = []
	var entries: Variant = chapter(number).get("triggers")
	if not entries is Array:
		return rules
	var keys: Dictionary = {}
	for entry in entries:
		if not entry is Dictionary or not entry.get("id") is String:
			continue
		var key: String = entry.id.strip_edges()
		var when: Variant = entry.get("when")
		if key.is_empty() or keys.has(key) or when not in ["engagement", "defeat"]:
			continue
		var actor: Variant = entry.get("actor")
		if not is_whole_number(actor) or int(actor) < 1:
			continue
		var nodes := pages(entry.get("pages"))
		if nodes.is_empty():
			continue
		keys[key] = true
		rules.append({"key": "author:" + key, "when": when, "actor": int(actor), "nodes": nodes})
	return rules


static func is_whole_number(value: Variant) -> bool:
	if value is int:
		return true
	return value is float and is_finite(value) and absf(value) <= 2147483647.0 and floorf(value) == value


func spell_ids(number: int, unit_id: int) -> Variant:
	var loadouts: Variant = chapter(number).get("spell_ids")
	if not loadouts is Dictionary:
		return null
	var entries: Variant = loadouts.get(str(unit_id))
	if not entries is Array:
		return null
	var ids: Array[int] = []
	for entry in entries:
		if is_whole_number(entry) and int(entry) > 0 and int(entry) not in ids:
			ids.append(int(entry))
	# A deliberately empty loadout removes the menu. An invalid list keeps the default.
	return ids if entries.is_empty() or not ids.is_empty() else null
