extends SceneTree
const Battle=preload("res://battle.gd")
const Animations=preload("res://animation_library.gd")
func fixture(b,spell:Dictionary) -> Array:
	b.use_stage(1);b.cells.clear()
	for x in range(25):
		for y in range(25):b.cells[Vector2i(x,y)]={"height":0,"terrain":0,"flags":256}
	var a:Dictionary=b.units[0].duplicate(true);var t:Dictionary=b.units[1].duplicate(true)
	a.costs=[4,4,4,4,4,4,4,4];a.mov=4;a.rise=8;a.drop=8;a.x=12;a.y=12;a.id=1;a.team="red";a.classId=0;a.characterId=10;a.level=99;a.hp=999;a.max=999;a.mp=999;a.max_mp=999;a.wisdom=50;a.magic_defense=20;a.atk=60;a.defense=20;a.agility=30;a.state=0;a.buffs={};a.acted=false;a.moved=false;a.waited=false;a.charge=false
	t.x=12;t.y=12+maxi(1,int(spell.minimum));t.id=2;t.team="red" if int(spell.target)==1 else "blue";t.hp=10;t.max=100;t.mp=100;t.wisdom=20;t.magic_defense=10;t.state=0;t.buffs={};t.acted=false;t.waited=false;t.charge=false;t.characterId=10
	if int(spell.id) in [41,64]:t.hp=0;t.state=1
	if int(spell.id) in [2,10,13,45]:t.state=5 if int(spell.id)==2 else 2
	b.combat_stats["0"].enemyMagic=[int(spell.id)];b.units=[a,t];b.result="";b.event_flags={}
	return [a,t]
func _init():
	var b=Battle.new();var count=0
	for spell in b.magic:
		if not b.supported_magic(spell):continue
		var pair=fixture(b,spell);var a:Dictionary=pair[0];var t:Dictionary=pair[1]
		var anchor=t
		if int(spell.shape) in [3,4]:anchor=a
		if not b.can_cast(a,anchor,spell):push_error("Cannot cast decoded spell %d %s"%[int(spell.id),spell.name]);quit(2);return
		var previous_mp=int(a.mp)
		assert(b.cast_magic(a,anchor,spell),spell.name)
		assert(a.mp==previous_mp-absi(int(spell.cost)),"Original cost sign selects damage branch, not free MP")
		assert(a.acted or int(spell.id)==25)
		count+=1
	# Learning, level-dependent area and dead-target selection.
	b.use_stage(2)
	var pam:Dictionary=b.units.filter(func(u):return int(u.characterId)==6)[0]
	assert(b.magic_rules.radius(pam,b.magic[40])==0)
	pam.level=11;assert(b.magic_rules.radius(pam,b.magic[40])==1)
	pam.level=21;assert(b.magic_rules.radius(pam,b.magic[40])==2)
	var p=fixture(b,b.magic[41]);var before=int(p[1].hp)
	assert(before==0 and b.magic_anchor(b.pos(p[1]),b.magic[41],p[0]).id==p[1].id)
	assert(b.cast_magic(p[0],p[1],b.magic[41]) and p[1].hp==25)
	p=fixture(b,b.magic[3]);assert(b.cast_magic(p[0],p[1],b.magic[3]));assert(p[1].buffs.atk>0)
	p=fixture(b,b.magic[64]);assert(b.cast_magic(p[0],p[0],b.magic[64]));assert(p[0].hp==0 and p[1].hp>0)
	p=fixture(b,b.magic[63]);assert(b.cast_magic(p[0],p[0],b.magic[63]) and p[0].charge)
	p=fixture(b,b.magic[40]);p[0].hp=999;p[1].hp=100;p[0].mp=100
	var foe:Dictionary=p[1].duplicate(true);foe.id=3;foe.team="blue";foe.x=0;foe.y=0;foe.hp=100;b.units.append(foe)
	p[1].x=12;p[1].y=24;p[1].hp=1;p[0].wisdom=50
	var plan=b.ai_magic(p[0]);assert(not plan.is_empty() and plan.destination!=b.pos(p[0]),"AI must evaluate movement before healing")
	var power=int(p[0].mp);p[0].state=6;assert(not b.can_cast(p[0],p[1],b.magic[40]));assert(p[0].mp==power)
	# Poison tick, incapacitation and serialization are isolated from the user's save.
	p=fixture(b,b.magic[40]);p[0].state=2;var hp=int(p[0].hp);b.magic_rules.begin_phase("red");assert(p[0].hp==hp-100)
	p[0].state=4;p[0].acted=false;p[0].waited=false;b.magic_rules.begin_phase("red");assert(p[0].acted and p[0].waited)
	b.phase="blue";b.save_path="user://mac08-fixture.json";assert(b.save_game());assert(b.load_game());assert(b.units[0].state==4)
	# Enemy scoring uses restored state severity and 10-point spell-slot penalty.
	p=fixture(b,b.magic[13]);b.combat_stats["0"].enemyMagic=[13,40]
	var enemy:Dictionary=p[1].duplicate(true);enemy.id=3;enemy.team="blue";enemy.x=1;enemy.y=1;enemy.hp=100;b.units.append(enemy)
	p[1].state=5;p[1].hp=50
	var cure_plan=b.ai_magic(p[0]);assert(not cure_plan.is_empty() and int(cure_plan.spell.id)==13)
	p[1].hp=1;var heal_plan=b.ai_magic(p[0]);assert(not heal_plan.is_empty() and int(heal_plan.spell.id)==40)
	# A newly learned area spell is a point effect until ten levels above learning.
	p=fixture(b,b.magic[40]);p[0].level=1
	var near:Dictionary=p[1].duplicate(true);near.id=3;near.y+=1;b.units.append(near)
	assert(b.magic_targets(p[0],p[1],b.magic[40]).size()==1)
	p[0].level=11;assert(b.magic_targets(p[0],p[1],b.magic[40]).size()>=2)
	var a=Animations.new();var seq:Dictionary=a.sequence(-1005,"f.take_wing",0)
	assert(seq.timeline.size()==48 and is_equal_approx(float(seq.duration),4.8))
	assert(seq.motionEnd==[0.0,-280.0]);assert(a.sequence(-1005,"f.touch_down",0).duration>4.0)
	for spell in b.magic:
		if b.supported_magic(spell) and spell.effect!="0":
			var props:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://animations/props.json"))
			assert(props.has(str(spell.effect).to_lower()),"Missing original effect "+spell.effect)
	print("MAC08_PASS ",count," decoded spell/special branches; original MP costs; resurrection, buffs, sacrifice, charge; movement-aware magic AI; statuses/save; N48=48 frames/4.8s. No game played.")
	quit()
