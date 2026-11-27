extends RefCounted
# The terrain is static. Sort it once; merge only the changing actors/overlays.
static func less(a:Dictionary,b:Dictionary) -> bool:
	if not is_equal_approx(a.depth,b.depth):return a.depth<b.depth
	if not is_equal_approx(a.x,b.x):return a.x<b.x
	if not is_equal_approx(a.phase,b.phase):return a.phase<b.phase
	return int(a.get("draw_order",0))<int(b.get("draw_order",0))
static func merge_sorted(terrain:Array,transient:Array) -> Array:
	var output:Array=[];var i:=0;var j:=0
	while i<terrain.size() and j<transient.size():
		if less(transient[j],terrain[i]):output.append(transient[j]);j+=1
		else:output.append(terrain[i]);i+=1
	while i<terrain.size():output.append(terrain[i]);i+=1
	while j<transient.size():output.append(transient[j]);j+=1
	return output
