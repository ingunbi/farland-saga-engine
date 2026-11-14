extends SceneTree
const Battle=preload("res://battle.gd")
const Animations=preload("res://animation_library.gd")
func _init():
	var b=Battle.new()
	var reference:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://rng-reference.json"))
	for row in reference.vectors:
		assert(b.original_random(int(row.modulus))==int(row.value),"Original x86 RNG return value")
		assert(b.rng_words==row.words.map(func(v):return int(v)),"Original x86 RNG state")
	var state=b.rng_words.duplicate();b.use_stage(2);assert(b.rng_words==state,"Chapter changes must not reseed the original global generator")
	var save=b.snapshot();var expected=b.original_random(100);b.restore(save);assert(b.original_random(100)==expected)
	var growth:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://growth-reference.json"))
	for row in growth.vectors:
		b.use_stage(1);b.rng_words=[167,19960,5150]
		var hero:Dictionary=b.units[0];hero.level=1;hero.exp=0;hero.baseStats=row.before.duplicate();hero.growth=growth.growth.duplicate()
		hero.max=int(row.before[0]);hero.atk=int(row.before[2]);hero.defense=int(row.before[3]);hero.agility=int(row.before[6]);hero.hp=1
		b.add_experience(hero,100)
		assert(hero.baseStats==row.after.map(func(v):return int(v)) and b.rng_words==row.rng_words.map(func(v):return int(v)),"Original growth includes separate cap-test and assignment random draws")
		assert(hero.hp==int(row.hp) and hero.mp==int(row.mp))
	var ties:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://ai-tie-reference.json"))
	for row in ties.vectors:
		var current:Dictionary={};var origin=Vector2i(row.origin[0],row.origin[1])
		for c in row.candidates:
			var candidate={"score":c[2],"destination":Vector2i(c[0],c[1])}
			if b.better_ai_plan(candidate,current,origin):current=candidate
		assert(current.destination==Vector2i(row.selected[0],row.selected[1]),"Original score/distance/y/x ordering")
	var physical={"score":50,"destination":Vector2i(12,12)};var magical=physical.duplicate();magical.spell={"id":40}
	assert(not b.better_ai_plan(magical,physical,Vector2i(12,12)),"Exact action tie keeps physical candidate")
	b.use_stage(2);b.combat_stats["16"].enemyMagic=[32,0,30,0]
	var tt:Dictionary=b.units.filter(func(u):return int(u.characterId)==9)[0]
	assert(b.learned_magic(tt)[1].ai_slot==2,"Empty enemy spell slots must retain original AI penalty position")
	var animations=Animations.new()
	assert(is_equal_approx(animations.event_time(0,"attack",0),.2))
	assert(is_equal_approx(animations.event_time(6,"attack",0),.3))
	assert(is_equal_approx(animations.event_time(10,"attack",0),.56))
	b.save_path="user://mac09-fixture.json";assert(b.save_game());state=b.rng_words.duplicate();b.original_random();assert(b.load_game() and b.rng_words==state)
	var legacy=save.duplicate(true);legacy.version=8;legacy.erase("rng_words");b.restore(legacy);assert(b.rng_words==[167,19960,5150])
	print("MAC09_PASS 92 original x86 RNG vectors; 3 original x86 growth cases; 5 original x86 AI tie cases; APD attack tags; RNG save/undo/chapter and legacy migration. No game played.")
	quit()
