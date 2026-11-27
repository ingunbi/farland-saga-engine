extends RefCounted
var definitions:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://animations/animations.json"))
var textures:Dictionary={}
var frame_cache:Dictionary={}
func sequence(class_id:int,action:String,direction:int) -> Dictionary:
	var pack:Dictionary=definitions.get(str(class_id),{})
	for name in pack:
		if name.to_lower()==action.to_lower():return pack[name]
	var prefix="F." if direction<2 else "B."
	var names={"idle":["STAND"],"run":["RUN","RUN1"],"walk":["WALK1","RUN","RUN1"],"walkb":["WALKB1","WALK1","RUN"],"back":["WALKB1","WALK1","RUN"],"roll":["ROLL1","ROLL2"],"eventa":["EVENTA"],"cast":["CAST1A","CAST2A","ATTACK1"],"attack":["ATTACK1","ATTACK"],"defense":["DEFENSE"],"hurt":["MIDDLE_DAMAGE","S/DAMAGE","DOWN_DAMAGE"],"dead":["DEAD","DOWN_DAMAGE"]}.get(action,["STAND"])
	for name in names:
		if pack.has(prefix+name):return pack[prefix+name]
	for key in pack:
		if key.begins_with(prefix+("ATTACK" if action=="attack" else "STAND")):return pack[key]
	return pack.get(prefix+"STAND",pack.values()[0] if not pack.is_empty() else {})
func event_step_action(class_id:int,motion:String,direction:int,step_index:int) -> String:
	var action=("F." if direction<2 else "B.")+motion.to_upper()+str(1+posmod(step_index,2))
	return action if definitions.get(str(class_id),{}).has(action) else motion
func duration(class_id:int,action:String,direction:int) -> float:
	var seq=sequence(class_id,action,direction)
	return float(seq.get("duration",maxf(0.15,float(seq.get("ms",100))*seq.get("frames",[]).size()/1000.0)))
func sample(class_id:int,action:String,direction:int,elapsed:float,locomotion:bool=false) -> Dictionary:
	var seq=sequence(class_id,action,direction)
	if seq.is_empty():return {}
	var frames:Array=seq.frames
	if frames.is_empty():return {}
	var looped=action in ["idle","run","walk","walkb","back","roll"]
	var t=fmod(maxf(0,elapsed),float(seq.get("duration",1))) if looped else maxf(0,elapsed)
	var index=0
	var displacement=Vector2.ZERO
	var timeline:Array=seq.get("timeline",[])
	for i in range(timeline.size()):
		var keyframe:Dictionary=timeline[i]
		if float(keyframe.time)>t:break
		index=int(keyframe.frame)
		var end:Dictionary=timeline[i+1] if i+1<timeline.size() else {"time":seq.duration,"offset":seq.motionEnd}
		var mix=clampf((t-float(keyframe.time))/maxf(.001,float(end.time)-float(keyframe.time)),0,1)
		displacement=Vector2(keyframe.offset[0],keyframe.offset[1]).lerp(Vector2(end.offset[0],end.offset[1]),mix)
	var f:Dictionary=frames[index];var key=f.atlas+str(f.region)
	if not frame_cache.has(key):
		if not textures.has(f.atlas):textures[f.atlas]=load("res://animations/"+f.atlas)
		var atlas_texture=AtlasTexture.new();atlas_texture.atlas=textures[f.atlas];atlas_texture.region=Rect2(f.region[0],f.region[1],f.region[2],f.region[3]);frame_cache[key]=atlas_texture
	return {"texture":frame_cache[key],"offset":Vector2(f.offset[0],f.offset[1])+(Vector2.ZERO if looped or locomotion else displacement),"index":index,"pattern":int(f.get("pattern",index)),"source_height":int(f.get("sourceHeight",f.region[3])),"count":frames.size()}


static func damage_reaction(marker:int,same_direction:bool,damage:int) -> String:
	if damage==0:return "DEFENSE"
	var names=["DEFENSE","MIDDLE_DAMAGE","UP_DAMAGE","DOWN_DAMAGE","UP_DAMAGE"] if same_direction else ["DEFENSE","UP_DAMAGE","MIDDLE_DAMAGE","DOWN_DAMAGE","UP_DAMAGE"]
	return names[clampi(marker,0,4)]
func event_times(class_id:int,action:String,direction:int,codes:Array=[1,2,3,4]) -> Array:
	var times:Array=[]
	for event in sequence(class_id,action,direction).get("events",[]):
		if int(event.code) in codes and not times.has(float(event.time)):times.append(float(event.time))
	if times.is_empty():times.append(duration(class_id,action,direction))
	return times
func event_time(class_id:int,action:String,direction:int,codes:Array=[1,2]) -> float:
	var seq=sequence(class_id,action,direction)
	for event in seq.get("events",[]):
		if int(event.code) in codes:return float(event.time)
	return duration(class_id,action,direction)
