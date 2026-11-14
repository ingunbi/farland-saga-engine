extends SceneTree
const Battle=preload("res://battle.gd")
const OriginalAnimations=preload("res://animation_library.gd")
func _init():
	var b=Battle.new();var animations=OriginalAnimations.new()
	for cl in [0,2,6,34,51]:
		for action in ["idle","run","attack"]:
			for direction in [0,2]:assert(animations.sequence(cl,action,direction).frames.size()>1,"Original action must contain multiple frames")
	b.use_stage(2);assert(b.cells.size()==1936 and b.living("blue").size()==4 and b.living("red").size()==12)
	for u in b.units:assert(b.cells.has(b.pos(u)))
	b.use_stage(1);var legacy=b.snapshot();legacy.version=5;legacy.erase("stage")
	b.save_path="user://campaign-legacy-fixture.json";var f=FileAccess.open(b.save_path,FileAccess.WRITE);f.store_string(JSON.stringify(legacy));f.close()
	b.use_stage(2);assert(b.load_game() and b.stage_no==1)
	b.use_stage(2);b.save_path="user://campaign-stage-fixture.json";assert(b.save_game());b.use_stage(1);assert(b.load_game() and b.stage_no==2)
	print("CAMPAIGN_DATA_PASS original multi-frame actions; map2 cells/roster; legacy v5 and stage2 v6 save/load")
	quit()
