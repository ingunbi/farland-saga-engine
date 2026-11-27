extends RefCounted
# Presentation only. Paths, APD source frames and battle rules remain intact.
static func move_step(cells:int,speed:float) -> float:
	return minf(0.14,1.0/maxi(1,cells))/maxf(1.0,speed)
static func attack_speed(duration:float,impact:float,reaction:float,speed:float) -> float:
	var envelope=maxf(duration,impact+reaction)
	return maxf(1.0,speed)*maxf(1.0,envelope/0.7)

static func magic_speed(duration:float,speed:float) -> float:
	return maxf(1.0,speed)*maxf(2.0,duration/1.6)
static func cast_speed(duration:float,speed:float) -> float:
	return maxf(1.0,speed)*maxf(1.0,duration/0.35)
