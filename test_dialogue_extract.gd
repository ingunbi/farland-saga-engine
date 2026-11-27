extends SceneTree
# Chapters 10-30 re-extracted with the current decoder: victory (complete) and boss sections carry dialogue,
# and every named expression has its portrait. Reads local generated data only; no game started.
func dialogue(nodes:Array) -> Array:return nodes.filter(func(n):return n.type=="dialogue")
func _init():
	var events:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://events.json"))
	var victory_pages:=0
	for chapter in range(10,31):
		var event:Dictionary=events[str(chapter)]
		var pages=dialogue(event.complete).size();victory_pages+=pages
		# Chapters 25 and 28 have no victory dialogue in the original EVENT file.
		if chapter not in [25,28]:assert(pages>0,"chapter %d has victory dialogue"%chapter)
		assert(event.complete.is_empty() or event.complete[-1].type=="end","chapter %d complete ends at op 30"%chapter)
		for part in [event.begin,event.complete]+event.get("sections",{}).values():
			for node in dialogue(part):
				var expression=str(node.portrait).to_lower()
				if int(node.speaker)>0 and expression!="*" and int(node.speaker)<90:
					assert(ResourceLoader.exists("res://portraits/characters/%d_%s.png"%[int(node.speaker),expression]) or ResourceLoader.exists("res://portraits/characters/%d.png"%int(node.speaker)),"portrait %d_%s"%[int(node.speaker),expression])
	for row in [[10,"battle99a"],[11,"battle99a"],[13,"battle16a"],[16,"battle17a"],[20,"battle15a"],[21,"battle17a"],[22,"battle16a"],[23,"battle14a"],[24,"battle13a"]]:
		assert(dialogue(events[str(row[0])].sections.get(row[1],[])).size()>0,"chapter %d %s taunt"%row)
	assert(victory_pages==191,"victory dialogue restored: %d"%victory_pages)
	print("DIALOGUE_EXTRACT_PASS chapters 10-30 victory pages=%d; boss taunts for 9 chapters; portraits present"%victory_pages)
	quit()
