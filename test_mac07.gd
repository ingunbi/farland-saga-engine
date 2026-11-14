extends SceneTree
const Battle=preload("res://battle.gd")
const Animations=preload("res://animation_library.gd")
func _init():
	var b=Battle.new();b.use_stage(2)
	var pam:Dictionary=b.units.filter(func(u):return int(u.characterId)==6)[0]
	var tt:Dictionary=b.units.filter(func(u):return int(u.characterId)==9)[0]
	var leon:Dictionary=b.units.filter(func(u):return int(u.characterId)==1)[0]
	assert(b.learned_magic(pam).map(func(s):return int(s.id))==[40])
	assert(b.learned_magic(tt).map(func(s):return int(s.id))==[32,30])
	var goblin:Dictionary=b.units.filter(func(u):return int(u.classId)==34)[0]
	assert(b.learned_magic(goblin).is_empty(),"Enemies use RACE spell slots, not character 10 mask")
	var fairy:Dictionary=b.units.filter(func(u):return int(u.classId)==29)[0]
	assert(b.learned_magic(fairy).map(func(v):return int(v.id))==[13,40])
	assert(b.learned_magic(leon).is_empty(),"Level 2 cannot use level 12 Slasher")
	assert(pam.mp==int(pam.max_mp/2.0))
	leon.x=pam.x;leon.y=pam.y-1;leon.hp=1
	var heal:Dictionary=b.magic[40];var previous_mp=int(pam.mp)
	assert(b.can_cast(pam,leon,heal));assert(not b.can_cast(pam,tt,heal))
	var expected=mini(int(leon.max-1),int(pam.wisdom))
	assert(b.cast_magic(pam,leon,heal));assert(leon.hp==1+expected and pam.mp==previous_mp-6 and pam.acted)
	assert(not b.cast_magic(pam,leon,heal),"Action cannot be reused")
	assert(b.tt_encounter(leon,tt));assert(not b.tt_encounter(tt,leon))
	b.save_path="user://mac07-unit-fixture.json";assert(b.save_game())
	var saved_mp=int(pam.mp);assert(b.load_game());pam=b.units.filter(func(u):return int(u.characterId)==6)[0]
	assert(pam.mp==saved_mp and int(b.event_flags.battle09)==2)
	b.use_stage(2);tt=b.units.filter(func(u):return int(u.characterId)==9)[0];tt.hp=0;b.check_result()
	assert(b.result=="victory" and b.event_flags.beat09)
	var a=Animations.new()
	var props:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://animations/props.json"))
	assert(props.has("char_10f"))
	var carriage:Dictionary=a.sequence(int(props.char_10f),"run",0);assert(carriage.source=="CHAR_10F.APD")
	var flight:Dictionary=a.sequence(-1005,"f.take_wing",0)
	assert(flight.motionEnd==[0.0,-280.0]);assert(flight.duration>0.6)
	var events:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://events.json"))
	assert(events["2"].begin.any(func(n):return n.type=="graphic" and n.actor==6 and n.suffix=="f"))
	assert(events["2"].begin.any(func(n):return n.type=="walk" and n.actor==6 and n.motion=="run" and n.route.length()==49))
	assert(events["2"].complete.any(func(n):return n.type=="pose" and n.animation=="f.take_wing"))
	print("MAC07_PASS spell learning/MP/healing/action/legacy save; TT first encounter and beat09; carriage variant, route, flight displacement. No campaign played.")
	quit()
