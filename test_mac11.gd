extends SceneTree
const Battle=preload("res://battle.gd")
const Callbacks=preload("res://effect_callbacks.gd")
const Ballistics=preload("res://ballistics.gd")
const Library=preload("res://animation_library.gd")
func _init():
	var b=Battle.new();var callbacks=Callbacks.new();var trajectories=Ballistics.new();var library=Library.new()
	var reference:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://callback-reference.json"))
	for row in reference.respawns:
		var result=callbacks.respawn(b,row.kind)
		assert(result.moduli==row.moduli.map(func(v):return int(v)))
		assert(result.position==Vector2i(row.position[0],row.position[1]),"Original x86 respawn position")
		assert(b.rng_words==row.words.map(func(v):return int(v)),"Original x86 respawn RNG order/state")
	for row in reference.ballistics:
		var samples=trajectories.samples(int(row.dx),int(row.dy),int(row.arc),int(row.count))
		for i in range(samples.size()):assert(samples[i]==Vector3i(row.samples[i][0],row.samples[i][1],row.samples[i][2]),"Original x87 trajectory sample")
	b.rng_words=[167,19960,5150]
	var quake:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://quake-reference.json"))
	var particles:Array=quake.initial.map(func(row):return row.map(func(v):return int(v)))
	for row in quake.vectors:
		var result=callbacks.quake_update(b,particles,4000-int(row.now),true)
		assert(result.moduli==row.moduli.map(func(v):return int(v)))
		assert(result.shake==Vector2i(row.shake[0],row.shake[1]))
		for i in range(particles.size()):
			assert(result.positions[i]==Vector2i(row.positions[i][0],row.positions[i][1]))
			assert(particles[i]==row.particles[i].map(func(v):return int(v)))
		assert(b.rng_words==row.words.map(func(v):return int(v)),"Original quake wrap-then-shake RNG")
	for id in [19,47,64]:
		b.rng_words=[167,19960,5150]
		var init=b.effect_rules.initialize(b,id,0)
		var state=callbacks.start(init)
		var last_phase=0;var phases=[]
		for ms in range(0,9000,10):
			callbacks.update(b,state,ms,library,-4000-id)
			if state.phase!=last_phase:phases.append([ms,state.phase]);last_phase=state.phase
			if id==47 and ms==3200:assert(state.phase==0,"Elicia appearance uses strict greater-than 320 ticks")
			if state.done:break
		assert(state.done,"Summon finishes without leaving a busy lock")
		if id==47:
			assert(phases[0]==[3210,1] and phases[1]==[3220,2])
			var rings=state.trace.filter(func(row):return row.moduli==[400,360])
			assert(rings.size()==99,"Each star takes radius then angle in particle index order")
			for i in range(99):assert(rings[i].index==i+1)
		print("SUMMON_FIXTURE ",id," done_ms=",state.now," phases=",phases," respawns=",state.trace.size())
	print("MAC11_PASS 4 x86 respawn kernels; 5 x87 complete sample arrays; summon callback fixtures (not combat/game playback).")
	quit()
