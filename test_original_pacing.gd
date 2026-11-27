extends SceneTree
# Original FS.exe pacing (07_이동_애니메이션_속도_해독): move schedule, frame stepping, result phase.
const Pacing=preload("res://presentation_pacing.gd")
const Library=preload("res://animation_library.gd")
const Settings=preload("res://settings.gd")
func move_time(library,class_id:int,cells:int) -> float:
	var has_jump=library.definitions.get(str(class_id),{}).has("F.JUMP2")
	var total:=0.0
	for phase in Pacing.move_phases(cells,class_id,has_jump):
		var seq=library.sequence(class_id,"F."+str(phase[0]),0)
		total+=Pacing.shown_time(seq,bool(phase[4]) or float(phase[2])!=float(phase[3]))
	return total
func _init():
	var library=Library.new()
	# Common 160 ms RUN / 200 ms JUMP2-DOWN2 class (Leon, class 0): 0.96 / 1.44 / 2.08 s.
	for row in [[1,0.96],[4,1.44],[8,2.08]]:
		var t=move_time(library,0,row[0]);assert(absf(t-row[1])<0.04,"class 0 %d cells: %.3f"%[row[0],t])
	var flyer=Pacing.move_phases(3,37,true);assert(flyer.size()==3 and flyer.all(func(p):return str(p[0]).begins_with("RUN")),"flyers do not jump")
	var ground=Pacing.move_phases(2,0,true).map(func(p):return p[0]);assert(ground==["JUMP1","JUMP2","JUMP2","RUN1","RUN2","DOWN2","DOWN2","DOWN1"],"ground order")
	assert(Pacing.move_phases(2,66,false).size()==2,"classes without JUMP2 just run")
	var run=library.sequence(0,"F.RUN1",0)
	assert(Pacing.stepped_fraction(run,0.05)==0.0 and Pacing.stepped_fraction(run,0.08)==0.5 and Pacing.stepped_fraction(run,0.16)==1.0,"position steps on frame change")
	assert(is_equal_approx(Pacing.shown_time(library.sequence(0,"F.JUMP1",0),false),Pacing.TICK),"1-frame still action shows one tick")
	assert(Pacing.attack_speed(3.0,1.0,1.0,1.0,true)==1.0 and Pacing.attack_speed(3.0,1.0,1.0,2.0,true)==2.0 and Pacing.attack_speed(3.0,1.0,1.0,1.0)>1.0,"original attack at APD speed")
	assert(Pacing.enemy_rate(true)==1.0 and Pacing.enemy_rate(false)==1.35)
	assert(Pacing.fades_on_death(10) and Pacing.fades_on_death(31) and not Pacing.fades_on_death(1) and not Pacing.fades_on_death(30))
	var path="user://original-pacing-settings-fixture.cfg"
	var s=Settings.new();s.path=path;s.tempo="quick";assert(s.save())
	var r=Settings.new();r.load_from(path);assert(r.tempo=="quick")
	var bad=ConfigFile.new();bad.set_value("battle","tempo","warp");bad.save(path);r=Settings.new();r.load_from(path);assert(r.tempo=="original")
	DirAccess.remove_absolute(path)
	print("ORIGINAL_PACING_PASS move 1/4/8 cells = %.2f/%.2f/%.2f s; stepped frames; result phase constants; tempo setting"%[move_time(library,0,1),move_time(library,0,4),move_time(library,0,8)])
	quit()
