extends RefCounted
# EVENT FF12 / 4182cc: signed pixel step, millisecond interval, stop on divergence.
var step:=Vector2.ZERO
var target:=Vector2.ZERO
var targeted:=false
var interval_ms:=0
var accumulator:=0.0
var previous_distance:float=-1
var active:=false
func configure(dx:int,dy:int,destination:Vector2,has_target:bool,interval:int):
	step=Vector2(dx,dy);target=destination;targeted=has_target;interval_ms=interval;accumulator=0;previous_distance=-1;active=interval>0 and step!=Vector2.ZERO
func advance(center:Vector2,delta:float,bounds:Rect2) -> Vector2:
	if not active:return center
	accumulator+=delta*1000
	if accumulator<=interval_ms:return center
	# Original callback steps once and resets its timestamp; it does not catch up.
	accumulator=0
	var next=(center+step).clamp(bounds.position,bounds.end)
	if next==center:active=false
	if targeted:
		# 41836c measures the pre-step center, after applying the new position.
		var distance=center.distance_squared_to(target)
		if previous_distance>0 and distance>previous_distance:active=false
		previous_distance=distance
	return next
