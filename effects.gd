extends RefCounted
# Initializer kernels from FS.exe. No cosmetic PRNG: calls consume battle RNG.
func initialize(battle,spell:int,target_count:int=0,target_positions:Array=[]) -> Dictionary:
	var particles:Array=[];var moduli:Array=[];var variants:Array=[]
	var before=battle.rng_words.duplicate()
	var draw=func(n):moduli.append(n);return battle.original_random(n)
	match spell:
		12:
			for i in range(100):particles.append([i+1,0,50+draw.call(400),draw.call(360),10,0])
		19:
			particles.append([1,0,0,0,500,0])
			for i in range(1,100):particles.append([i+1,0,200+draw.call(500),draw.call(360),0,0])
		35:
			for i in range(30):
				var variant=draw.call(8)+1
				var x=draw.call(640);var y=draw.call(480);var speed=draw.call(2)+1
				variants.append(variant);particles.append([i+1,0,x,y,0,speed])
		47:
			particles.append([1,0,0,0,1,0])
			for i in range(1,100):particles.append([i+1,0,0,0,10+draw.call(3000),0])
		58:
			for i in range(target_count):
				var p:Vector2i=target_positions[i] if i<target_positions.size() else Vector2i.ZERO
				particles.append([i+1,0,p.x,p.y,1,0])
			for i in range(40):particles.append([target_count+i+1,0,draw.call(640),draw.call(480),1,draw.call(4)])
		64:
			for i in range(100):particles.append([i+1,0,200+draw.call(500),draw.call(360),1,0])
	return {"spell":spell,"particles":particles,"moduli":moduli,"before":before,"after":battle.rng_words.duplicate(),"targets":target_count,"variants":variants}
# Fixed-point trig table at 452aa8. Cosmetic updates never draw an independent PRNG.
var sine_table:Array=JSON.parse_string(FileAccess.get_file_as_string("res://effect-trig.json"))
func fixed_sin(radius:int,degrees:int) -> int:
	var angle=posmod(degrees,360)
	if angle==90:return radius
	if angle==270:return -radius
	var index=90-absi(angle-90) if angle<=180 else 90-absi(angle-270)
	var value=(radius*int(sine_table[index]))>>16
	return value if angle<=180 else -value
func fixed_cos(radius:int,degrees:int) -> int:return fixed_sin(radius,degrees+90)
# 4116e1: phase-zero Blizzard updates use integer delta shifts, then wrap.
func advance_blizzard(p:Array,delta_ms:int):
	p[2]=int(p[2])+(delta_ms>>1);p[3]=int(p[3])+(delta_ms>>2)
	while p[2]>450:p[2]-=400
	while p[3]>360:p[3]-=360
# Other effect motion remains an approximation until its update callbacks are ported.
func particle_position(p:Array,spell:int,elapsed:float) -> Vector2:
	match spell:
		12:
			return Vector2(fixed_cos(int(p[2]),int(p[3])),-int(fixed_sin(int(p[2]),int(p[3]))/2.0))
		19,64:
			var radius=maxf(0,float(p[2])-elapsed*(100 if spell==12 else 120))
			var angle=deg_to_rad(float(p[3]))
			return Vector2(cos(angle)*radius,sin(angle)*radius*.5-elapsed*20)
		35:return Vector2(float(p[2])-320,float(p[3])-240+elapsed*60*float(p[5]))
		47:return Vector2(0,-maxf(0,elapsed*100-float(p[4])/10.0))
		58:return Vector2(float(p[2])-320,float(p[3])-240+elapsed*(40+int(p[5])*20))
	return Vector2.ZERO
