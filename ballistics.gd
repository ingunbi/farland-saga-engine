extends RefCounted
# FS.exe 4355c9. Locals are stored as IEEE float32; x87 intermediates truncate.
func f32(value:float) -> float:
	var bytes=PackedByteArray();bytes.resize(4);bytes.encode_float(0,value);return bytes.decode_float(0)
func samples(dx:int,dy:int,arc:int,count:int) -> Array:
	assert(count>0)
	var vx=f32(float(dx)/count);var vy=f32(float(dy)/count);var curve=f32(float(4*arc)/(count*count));var result:Array=[]
	for i in range(count):
		var half=f32(count/2.0-i)
		result.append(Vector3i(int(i*vx),int(i*vy),int(half*half*curve-arc)))
	result.append(Vector3i(dx,dy,0));return result
# FS.exe 4437ba,443ccf: height delta affects sample count; obstructions select arc.
func plan(from:Vector2i,to:Vector2i,start_height:int,end_height:int,curved:bool) -> Dictionary:
	var distance=f32(Vector2(from).distance_to(Vector2(to)))
	var vertical=int(absi(end_height-start_height)/24.0)
	var count=mini(255,int(sqrt(distance*distance+vertical*vertical)*2.3))
	if curved:count=maxi(11,count)
	count=maxi(1,count)
	var baseline=[]
	var step=f32(float(end_height-start_height)/count);var accumulated=0.0
	for i in range(count):baseline.append(int(accumulated));accumulated=f32(accumulated+step)
	baseline.append(end_height)
	var arc=int(distance*37.0*.7) if curved else 0
	arc-=int(baseline[int(count/2.0)])
	var dx=(to.x-from.x)*32-(to.y-from.y)*32
	var dy=(to.x-from.x+to.y-from.y)*16-(end_height-start_height)
	return {"count":count,"arc":arc,"samples":samples(dx,dy,arc,count)}
# 44428d: float32 accumulation with nearest-integer, ties away from zero.
func grid_path(from:Vector2i,to:Vector2i,count:int) -> Array:
	var step_x=f32(float(to.x-from.x)/count);var step_y=f32(float(to.y-from.y)/count)
	var x=f32(from.x);var y=f32(from.y);var path:Array=[]
	for i in range(count):
		path.append(Vector2i(int(x)+(int(signf(x)) if absf(x-int(x))>=.5 else 0),int(y)+(int(signf(y)) if absf(y-int(y))>=.5 else 0)))
		x=f32(x+step_x);y=f32(y+step_y)
	path.append(to);return path
func height_at(cells:Dictionary,p:Vector2i) -> int:return int(cells.get(p,{"height":0}).height)*8
# actors: cell -> {id,height,state}; height is original sprite bounding height * .7.
func collision_plan(from:Vector2i,to:Vector2i,cells:Dictionary,actors:Dictionary,ignore:int=0) -> Dictionary:
	var first=height_at(cells,from);var last=height_at(cells,to)
	var initial=plan(from,to,first,last,false);var count=int(initial.count)
	var path=grid_path(from,to,count);var curved=false
	if Vector2(from).distance_to(Vector2(to))>=2 or absi(last-first)>16:
		for i in range(1,count):
			var p:Vector2i=path[i]
			if p==from:continue
			var ground=height_at(cells,p)
			if absi(ground-first)>16:curved=true;break
			if p==to:continue
			var actor:Dictionary=actors.get(p,{})
			if not actor.is_empty() and int(actor.id)!=ignore and absi(ground+int(actor.height)-first)>16:curved=true;break
	var trajectory=plan(from,to,first,last,curved);count=int(trajectory.count);path=grid_path(from,to,count)
	var baseline=[];var step=f32(float(last-first)/count);var accumulated=0.0
	for i in range(count):baseline.append(int(accumulated));accumulated=f32(accumulated+step)
	baseline.append(last)
	var hit_index=count;var hit_actor=0;var collision=0
	for i in range(1,count):
		var p:Vector2i=path[i]
		if p==from or p==to:continue
		if i>=2 and path[i-2]==p and path[i-1]==p:continue
		if i+2<path.size() and path[i+2]==p and path[i+1]==p:continue
		var altitude=first+24-int(trajectory.samples[i].z)+int(baseline[i])
		var ground=height_at(cells,p)
		if altitude<ground:collision=1;hit_index=i;break
		var actor:Dictionary=actors.get(p,{})
		if not actor.is_empty() and int(actor.id)!=ignore and altitude<ground+int(actor.height):
			collision=2;hit_index=i;hit_actor=int(actor.id);break
	if collision==0:hit_actor=int(actors.get(path[hit_index],{}).get("id",0))
	var disabled=false
	if hit_actor!=0:
		for actor in actors.values():
			if int(actor.id)==hit_actor and int(actor.get("state",0)) in [4,5]:disabled=true;hit_actor=0
	trajectory.merge({"path":path,"curved":curved,"hit_index":hit_index,"hit_actor":hit_actor,"collision":collision,"disabled":disabled})
	return trajectory
# 4368ad dispatches frame expansion/contraction before attaching flight coordinates.
func animation_indices(source_count:int,target_count:int) -> Array:
	if source_count==target_count:return range(source_count)
	if source_count>target_count:
		var result:Array=[];var stride=int(source_count/float(target_count))+1;var cursor=0;var wrap=0
		for i in range(target_count):
			if cursor>=target_count:wrap+=1;cursor=wrap
			result.append(cursor);cursor+=stride
		result[-1]=source_count-1;result.sort();return result
	return expand_indices(source_count,target_count,0)
func expand_indices(source_count:int,target_count:int,start:int) -> Array:
	var repeats=int(target_count/float(source_count));var result:Array=[]
	if target_count%source_count==0:
		for i in range(source_count):
			for j in range(repeats):result.append(start+i)
	else:
		for i in range(repeats):result.append(start)
		result.append_array(expand_indices(source_count-2,target_count-2*repeats,start+1))
		for i in range(repeats):result.append(start+source_count-1)
	return result
