extends SceneTree
# Regression checks for the 2026-11-27 review fixes. Detached fixtures only; fixture files are removed.
const Battle=preload("res://battle.gd")
const Checkpoint=preload("res://campaign_checkpoint.gd")
class MenuFixture extends "res://main.gd":
	var ran:=[]
func _init():
	var b=Battle.new();b.use_stage(1)
	var blue={"team":"blue","state":0};var red={"team":"red","state":0}
	var charmed_red={"team":"red","state":7};var charmed_blue={"team":"blue","state":7}
	# Original 42b4a9: real teams decide, inverted only when the actor is charmed.
	assert(not b.magic_rules.same(blue,charmed_red),"a normal ally may attack a charmed enemy")
	assert(not b.magic_rules.same(red,charmed_blue),"enemy AI may attack a charmed ally")
	assert(not b.magic_rules.same(charmed_blue,blue) and b.magic_rules.same(charmed_blue,red),"a charmed ally turns on its own side")
	assert(b.magic_rules.same(blue,blue) and not b.magic_rules.same(blue,red))
	# Undo restores the chapter 7 Varga encounter counter together with the attack.
	b.use_stage(7);var leon=b.by_id(1);var varga=b.by_id(22)
	b.stage_checkpoint();b.precombat_event(leon,[varga]);assert(int(b.event_flags.get("battle14",0))==1)
	b.checkpoint();b.undo();assert(int(b.event_flags.get("battle14",0))==0,"undo also rewinds the encounter counter")
	b.stage_checkpoint();b.discard_staged_checkpoint();b.event_flags.battle14=3;b.checkpoint();b.event_flags.battle14=4;b.undo()
	assert(int(b.event_flags.battle14)==3,"a discarded staged point never leaks into a later undo")
	# The party carried into a battle survives save/load for restarts.
	var carried=[{"characterId":1,"level":9,"exp":800,"max":90,"atk":70,"defense":40,"agility":30}]
	b.use_stage(3,carried);assert(b.start_party.size()==1 and int(b.start_party[0].level)==9)
	b.by_id(1).level=12;b.save_path="user://bugfix-start-party-fixture.json";assert(b.save_game())
	b.use_stage(1);assert(b.start_party.is_empty());assert(b.load_game() and b.stage_no==3 and int(b.start_party[0].level)==9,"restart party = party at battle start")
	DirAccess.remove_absolute(b.save_path)
	# Story resume point after a victory.
	var cp=Checkpoint.new();var path="user://bugfix-story-resume-fixture.json"
	assert(cp.store_story(4,"complete",carried,path));var resume=cp.load_story(path)
	assert(int(resume.chapter)==4 and resume.part=="complete" and int(resume.party[0].level)==9 and int(resume.saved_at)>0)
	assert(not cp.store_story(0,"begin",[],path) and not cp.store_story(4,"battle",[],path),"invalid resume points are refused")
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string("{bad");f.close();assert(cp.load_story(path).is_empty())
	DirAccess.remove_absolute(path)
	# The macOS menu bar is inert behind the title screen except screen-level items and New Game.
	var m=MenuFixture.new();m.title_panel=Control.new();m.title_panel.show();m.turn_dialog=ConfirmationDialog.new();m.restart_dialog=ConfirmationDialog.new()
	m.menu_action(func():m.ran.append("turn"),false);assert(m.ran.is_empty(),"battle commands blocked on the title")
	m.menu_action(func():m.ran.append("settings"),true);assert(m.ran==["settings"],"screen-level items still work")
	m.title_panel.free();m.turn_dialog.free();m.restart_dialog.free();m.free()
	print("BUGFIX_PASS charm per actor; undo rewinds encounter counters; start party saved; story resume; title menu guard. No game started.")
	quit()
