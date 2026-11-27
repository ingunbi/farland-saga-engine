extends RefCounted
# Presentation only. Paths, APD source frames and battle rules remain intact.
static func move_step(cells:int,speed:float) -> float:
	return minf(0.14,1.0/maxi(1,cells))/maxf(1.0,speed)
static func attack_speed(duration:float,impact:float,reaction:float,speed:float,original:bool=false) -> float:
	if original:return maxf(1.0,speed)
	var envelope=maxf(duration,impact+reaction)
	return maxf(1.0,speed)*maxf(1.0,envelope/0.7)

static func magic_speed(duration:float,speed:float,original:bool=false) -> float:
	if original:return maxf(1.0,speed)
	return maxf(1.0,speed)*maxf(2.0,duration/1.6)
static func cast_speed(duration:float,speed:float,original:bool=false) -> float:
	if original:return maxf(1.0,speed)
	return maxf(1.0,speed)*maxf(1.0,duration/0.35)

# Original FS.exe pacing (local_private/analysis/2026-11-24/07_이동_애니메이션_속도_해독.txt).
# APD frames play at their S milliseconds; a frame's displacement is applied only when the frame
# changes (no in-between interpolation); 1-frame actions without displacement show for one tick.
const TICK:=1.0/60.0
const JUMP_HEIGHT:=48.0
const DAMAGE_POP:=0.8      # B_POP/POP number, per digit 0/100/200 ms stagger
const RESULT_HOLD:=1.0     # pause after all numbers, no frame advance
const DEATH_FADE_STEP:=0.101 # 8 alpha steps (+1 to finish) for characterId 10 or > 30
const EXP_GAUGE:=2.0       # ~100 steps of >=20 ms after an ally acts
# Classes whose RACE.DAT +0x3e terrain cost is not 99 move without the jump (fairies, dragons, imps...).
const FLYING_CLASSES:=[8,29,30,36,37,38,39,40,43,44,45,46,53,60,61,65]
static func flies(class_id:int) -> bool:return class_id in FLYING_CLASSES
static func fades_on_death(character_id:int) -> bool:return character_id==10 or character_id>30
static func enemy_rate(original:bool) -> float:return 1.0 if original else 1.35
# Fraction of an action's total time covered by frames that have already finished at time t.
static func stepped_fraction(seq:Dictionary,t:float) -> float:
	var duration=float(seq.get("duration",0))
	if duration<=0:return 1.0
	var timeline:Array=seq.get("timeline",[])
	var done=0.0
	for i in range(timeline.size()):
		var end=float(timeline[i+1].time) if i+1<timeline.size() else duration
		if end<=t+0.000001:done=end
		else:break
	return clampf(done/duration,0,1)
# Seconds an action is visible: 1-frame actions with no displacement last one tick.
static func shown_time(seq:Dictionary,moving:bool) -> float:
	if not moving and seq.get("frames",[]).size()<=1:return TICK
	return maxf(TICK,float(seq.get("duration",0)))
# Ordered phases for a move along `cells` — [action stem, repeats, lift_from, lift_to, moves_cell].
static func move_phases(cells:int,class_id:int,has_jump:bool) -> Array:
	var phases:=[]
	var jump=has_jump and not flies(class_id)
	if jump:
		phases.append(["JUMP1",1,0.0,0.0,false])
		phases.append(["JUMP2",1,0.0,JUMP_HEIGHT/2,false])
		phases.append(["JUMP2",1,JUMP_HEIGHT/2,JUMP_HEIGHT,false])
	var lift=JUMP_HEIGHT if jump else 0.0
	for i in range(cells):phases.append(["RUN1" if i%2==0 else "RUN2",1,lift,lift,true])
	if jump:
		phases.append(["DOWN2",1,JUMP_HEIGHT,JUMP_HEIGHT/2,false])
		phases.append(["DOWN2",1,JUMP_HEIGHT/2,0.0,false])
		phases.append(["DOWN1",1,0.0,0.0,false])
	return phases
