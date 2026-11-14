extends SceneTree
const Ballistics=preload("res://ballistics.gd")
func _init():
	var rules=Ballistics.new()
	var reference:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://planner-reference.json"))
	for row in reference.vectors:
		var cells:Dictionary={};var actors:Dictionary={}
		for c in row.cells:cells[Vector2i(c[0],c[1])]={"height":int(c[2])}
		for a in row.actors:actors[Vector2i(a[0],a[1])]={"id":int(a[2]),"height":int(a[3]),"state":int(a[4])}
		var result=rules.collision_plan(Vector2i(row.start[0],row.start[1]),Vector2i(row.end[0],row.end[1]),cells,actors)
		assert(result.count==int(row.count),str(row.name)+" sample count")
		assert(result.curved==bool(row.curved),str(row.name)+" arc selection")
		assert(result.hit_index==int(row.hit_index),str(row.name)+" hit index")
		assert(result.hit_actor==int(row.hit_actor),str(row.name)+" hit actor")
		assert(result.disabled==bool(row.disabled))
		for i in range(result.path.size()):
			assert(result.path[i]==Vector2i(row.path[i][0],row.path[i][1]),str(row.name)+" cell sample "+str(i))
			assert(result.samples[i]==Vector3i(row.samples[i][0],row.samples[i][1],row.samples[i][2]),str(row.name)+" trajectory sample "+str(i))
	var frame_reference:Array=JSON.parse_string(FileAccess.get_file_as_string("res://projectile-frame-reference.json"))
	for row in frame_reference:
		assert(rules.animation_indices(int(row.source),int(row.target))==row.indices.map(func(v):return int(v)),"Original flight frame expansion/contraction")
	var transition=preload("res://quake_transition.gd").new()
	var state=transition.start()
	var palette_reference:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://quake-transition-reference.json"))
	var cursor=0
	for now in range(0,3090,10):
		transition.advance(state,now)
		if cursor<palette_reference.vectors.size() and now==int(palette_reference.vectors[cursor].now):
			var row=palette_reference.vectors[cursor]
			assert(int(state.phase)==int(row.phase))
			for i in range(112):assert(state.palette[i]==row.palette[i].map(func(v):return int(v)),"Original palette channel state")
			cursor+=1
	assert(cursor==palette_reference.vectors.size() and int(state.phase)==-1)
	transition.advance(state,3090);assert(state.phase==-2 and state.fall_end==7090)
	transition.advance(state,7090);assert(not state.done)
	transition.advance(state,7100);assert(state.done)
	assert(transition.restore_channel(0,255,512)==127 and transition.restore_channel(0,255,1024)==255)
	var library=preload("res://animation_library.gd").new()
	for name in ["F.ARROW1","F.ARROW2","B.ARROW1","B.ARROW2"]:assert(int(library.sequence(-5001,name,0).ms)==10)
	var b=preload("res://battle.gd").new();b.defer_experience=true;b.trace_rng=true
	var hero:Dictionary=b.units[0];hero.exp=99;hero.level=1
	b.add_experience(hero,1);assert(hero.level==1 and b.rng_trace.is_empty())
	b.effect_rules.initialize(b,12,0);assert(b.rng_trace.size()==200)
	b.original_random(0);b.flush_experience()
	assert(hero.level==2 and int(b.rng_trace[200].modulus)==0 and int(b.rng_trace[201].modulus)==3,"Growth RNG follows effect/idle calls")
	var collision_battle=preload("res://battle.gd").new()
	var attacker:Dictionary=collision_battle.units[0].duplicate(true)
	var defender:Dictionary=collision_battle.living("red")[0].duplicate(true)
	attacker.id=1;attacker.x=2;attacker.y=2;attacker.reach=8;attacker.charge=true
	defender.id=2;defender.x=7;defender.y=2;defender.hp=20;defender.max=20
	collision_battle.units=[attacker,defender];collision_battle.cells={}
	for x in range(2,8):collision_battle.cells[Vector2i(x,2)]={"height":0,"terrain":1,"flags":0}
	collision_battle.cells[Vector2i(4,2)].height=100
	assert(collision_battle.attack(attacker,defender) and defender.hp==20 and attacker.acted and collision_battle.last_projectile.collision==1,"Terrain blocks actual damage")
	collision_battle.cells[Vector2i(4,2)].height=0;attacker.acted=false
	var interceptor=defender.duplicate(true);interceptor.id=3;interceptor.x=4;interceptor.hp=20;interceptor.team="blue"
	collision_battle.units.append(interceptor);collision_battle.projectile_heights[3]=300
	assert(collision_battle.attack(attacker,defender) and defender.hp==20 and interceptor.hp<20 and collision_battle.last_projectile.hit_actor==3,"Projectile redirects damage to intercepted actor")
	print("MAC12_PASS 9 full original x86 collision planner fixtures; all cells, trajectory samples and hit results; palette-wave bytes, 10ms source speed, deferred growth and damage interception. No game played.")
	quit()
