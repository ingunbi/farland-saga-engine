extends RefCounted
# FS.exe 41230d, 41246b, 412e31. Index-order traversal is owned by update().
var quake_transition=preload("res://quake_transition.gd").new()
var rules=preload("res://effects.gd").new()
func respawn(battle,kind:String) -> Dictionary:
	if kind=="ring":
		var radius=100+battle.original_random(400)
		var angle=battle.original_random(360)
		return {"position":Vector2i(rules.fixed_cos(radius,angle),rules.fixed_sin(radius,angle)),"moduli":[400,360]}
	var x=battle.original_random(300)-150
	return {"position":Vector2i(320+x,-140-int(absi(x)/3.0)),"moduli":[300]}
func start(init:Dictionary) -> Dictionary:
	var state={"init":init.duplicate(true),"phase":0,"epoch":0,"now":0,"done":false,"items":[],"trace":[]}
	for p in init.particles:
		state.items.append({"position":Vector2.ZERO,"action":"STAR","start":-1,"visible":false})
	if int(init.spell)==35:state.transition=quake_transition.start()
	return state
func set_action(item:Dictionary,action:String,now:int):item.action=action;item.start=now;item.visible=true
func playing(item:Dictionary,now:int,library,cl:int) -> bool:
	return int(item.start)>=0 and now-int(item.start)<int(round(library.duration(cl,str(item.action),0)*1000))
func update(battle,state:Dictionary,now:int,library,cl:int):
	if state.done:return
	state.now=now
	if int(state.init.spell)==35:
		quake_transition.advance(state.transition,now)
		state.done=state.transition.done
		if state.transition.mode!="debris":return
		var quake=quake_update(battle,state.init.particles,int(state.transition.fall_end)-now,true)
		state.shake=quake.shake
		for i in range(state.items.size()):
			var item:Dictionary=state.items[i];item.position=Vector2(quake.positions[i]);item.action="ROCK%d"%int(state.init.variants[i]);item.start=0;item.visible=true
		state.trace.append({"now":now,"moduli":quake.moduli})
		return
	var id=int(state.init.spell);var elapsed=now-int(state.epoch);var clock=int(elapsed/10.0)
	for index in range(state.init.particles.size()):
		var p:Array=state.init.particles[index];var item:Dictionary=state.items[index]
		if int(p[4])!=0:
			if elapsed<int(p[4]):continue
			p[4]=0
			set_action(item,"ACTION1" if id==47 and index==0 else "ACTION" if id==19 and index==0 else "STAR",now)
			if id==47 and index>0:
				var spawn=respawn(battle,"fall");item.position=Vector2(spawn.position)+Vector2(0,clock);state.trace.append({"index":index,"moduli":spawn.moduli})
			if id==64:item.visible=false
			continue # Delayed-start branch does not run regular callback in the same tick.
		if id==47:
			match int(state.phase):
				0:
					if index==0:
						item.position=Vector2(320,clock)
						if clock>320:state.phase=1
					elif not playing(item,now,library,cl):
						var spawn=respawn(battle,"fall");item.position=Vector2(spawn.position)+Vector2(0,clock);set_action(item,"STAR",now);state.trace.append({"index":index,"moduli":spawn.moduli})
				1:
					if index==0:set_action(item,"ACTION2",now);state.phase=2
				2:
					if index==0 and not playing(item,now,library,cl):state.phase=3
				3:
					if index==0:item.visible=false;state.epoch=now-40;clock=4;state.phase=4
					else:
						var spawn=respawn(battle,"ring");p[2]=spawn.position.x;p[3]=spawn.position.y;set_action(item,"STAR",now);state.trace.append({"index":index,"moduli":spawn.moduli})
			if int(state.phase)==4 and index>0:
				var angle=mini(90,int(clock/2.0));item.position=Vector2(320+rules.fixed_sin(int(p[2]),angle),240+rules.fixed_sin(int(p[3]),angle))
		elif id in [19,64]:
			if id==19 and index==0:
				item.position=Vector2(320,240)
				var frame=library.sample(cl,"ACTION",0,maxf(0,now-int(item.start))/1000.0)
				if not frame.is_empty() and int(frame.pattern)>=35 and state.phase==0:state.epoch=now;state.phase=1;clock=0
				continue
			if id==19 and int(state.phase)==0:continue
			if int(item.start)<0:set_action(item,"STAR",now)
			item.visible=true
			p[3]=posmod(int(p[3])+int(clock/4.0),360)
			var radius=rules.fixed_sin(int(p[2]),mini(90,int(clock/4.0)))
			item.position=Vector2(320+rules.fixed_cos(radius,int(p[3])),240+rules.fixed_sin(radius,int(p[3])))
	var any_playing=false
	for index in range(state.items.size()):
		var item:Dictionary=state.items[index]
		if playing(item,now,library,cl) or int(state.init.particles[index][4])>0:any_playing=true
	state.done=not any_playing and (id!=47 or int(state.phase)==4)
# 413456..413595: screen-particle wrap is tested every callback, not only on crossing.
# The two shake draws follow all particle draws and occur only on a render pass.
func quake_update(battle,particles:Array,remaining_ms:int,render_pass:bool) -> Dictionary:
	var positions:Array=[];var moduli:Array=[]
	for p in particles:
		var y=(int(remaining_ms/int(p[5]))+int(p[3]))%600
		positions.append(Vector2i(int(p[2]),y))
		if y>480:p[2]=battle.original_random(640);moduli.append(640)
	var shake=Vector2i.ZERO
	if render_pass:
		var bound=mini(6,int(remaining_ms/100.0))+1
		shake.y=battle.original_random(bound)-3;shake.x=battle.original_random(bound)-3
		moduli.append_array([bound,bound])
	return {"positions":positions,"moduli":moduli,"shake":shake}
