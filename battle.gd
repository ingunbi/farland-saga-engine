extends RefCounted
var projectile_rules=preload("res://ballistics.gd").new()
var projectile_animations=preload("res://animation_library.gd").new()
var last_projectile:Dictionary={}
var projectile_heights:Dictionary={}
var defer_experience:=false
var pending_experience:Dictionary={}
# Party exactly as carried into this battle (saved so restart after load starts from the real start).
var start_party:Array=[]
var staged_checkpoint:Dictionary={}
var rng_trace:Array=[]
var trace_rng:=false
# Original evidence and deliberate limits are recorded in docs/STATUS.md.
const EffectRules=preload("res://effects.gd")
var effect_rules=EffectRules.new()
const MagicRules=preload("res://original_magic.gd")
const CampaignAdditions=preload("res://campaign_additions.gd")
var magic_rules=MagicRules.new(self)
var campaign_additions=CampaignAdditions.new()
var authored_triggers: Array[Dictionary] = []
var last_magic:Dictionary={}
var magic:Array=JSON.parse_string(FileAccess.get_file_as_string("res://magic.json"))
var combat_stats:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://combat-stats.json"))
var event_flags:Dictionary={}
var data: Dictionary
var cells: Dictionary = {}
var units: Array = []
var round_no := 1
var phase := "blue"
var result := ""
var log_lines: Array[String] = []
var history: Array = []
var rng_state:int=1729 # Retained only to read old save schemas.
var rng_words:Array=[167,19960,5150]
var stage_no:=1
var save_path:="user://battle.json"
const DIRS = [Vector2i(0,1),Vector2i(1,0),Vector2i(-1,0),Vector2i(0,-1)]
func _init():
	data = JSON.parse_string(FileAccess.get_file_as_string("res://data.json"))
	for c in data.map.cells: cells[Vector2i(c.x,c.y)] = c
	fresh()
static func read_stage_file(number: int) -> Dictionary:
	if number < 1:
		return {}
	var path := "res://stages/stage%02d.json" % number
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary or not parsed.get("map") is Dictionary:
		return {}
	var map: Dictionary = parsed.map
	if not map.get("cells") is Array or map.cells.is_empty():
		return {}
	return parsed

static func is_battle_data(stage: Dictionary) -> bool:
	return stage.get("units") is Array and not stage.units.is_empty()

func use_stage(number:int,carried:Array=[]) -> bool:
	var loaded := read_stage_file(number)
	if not is_battle_data(loaded):
		return false
	stage_no=number
	data=loaded
	start_party=carried.duplicate(true)
	cells.clear()
	for c in data.map.cells:cells[Vector2i(c.x,c.y)]=c
	fresh()
	for u in living("blue"):
		for previous in carried:
			if u.characterId==previous.characterId:
				for key in ["level","exp","max","atk","defense","agility","baseStats","equipment"]:
					if previous.has(key):u[key]=previous[key].duplicate(true) if previous[key] is Array else previous[key]
				u.hp=u.max;hydrate_magic(u,true)
	return true
func fresh():
	clear_action_state()
	units = data.units.duplicate(true)
	for u in units:
		u.x=int(u.x);u.y=int(u.y);u.id=int(u.id);u.direction=int(u.direction)
		u.moved=false;u.acted=false;u.waited=false;u.exp=maxi(0,(int(u.level)-1)*100)
	event_flags.clear()
	authored_triggers = campaign_additions.triggers(stage_no)
	for u in units:hydrate_magic(u,true)
	round_no=1;phase="blue";result="";history=[];log_lines=[];rng_state=1729
	note("전투 시작")

func clear_action_state() -> void:
	pending_experience.clear()
	last_projectile.clear()
	projectile_heights.clear()
	last_magic.clear()

func pos(u:Dictionary) -> Vector2i: return Vector2i(u.x,u.y)
func living(team:String="") -> Array:
	return units.filter(func(u): return u.hp>0 and (team=="" or u.team==team))
func unit_at(p:Vector2i) -> Dictionary:
	for u in living():
		if pos(u)==p: return u
	return {}
func by_id(id:int) -> Dictionary:
	for u in units:
		if u.id==id:return u
	return {}
func note(t:String):
	log_lines.push_front(t)
	if log_lines.size()>80: log_lines.resize(80)
func face(a:Vector2i,b:Vector2i) -> int:
	var d=b-a
	if abs(d.y)>=abs(d.x): return 0 if d.y>=0 else 3
	return 1 if d.x>=0 else 2
func distance(a:Vector2i,b:Vector2i) -> int:return abs(a.x-b.x)+abs(a.y-b.y)
func paths(u:Dictionary,budget:int=-1) -> Dictionary:
	if int(u.get("state",0)) in [3,4,5,8]:return {"costs":{pos(u):0},"previous":{}}
	if budget<0:budget=int(u.mov*4)
	var start=pos(u)
	var best={start:0}
	var previous={}
	var queue=[start]
	while not queue.is_empty():
		queue.sort_custom(func(a,b):return best[a]<best[b] or (best[a]==best[b] and (a.x<b.x or (a.x==b.x and a.y<b.y))))
		var p:Vector2i=queue.pop_front()
		for d in DIRS:
			var n:Vector2i=p+d
			if not cells.has(n):continue
			var other=unit_at(n)
			if not other.is_empty() and other.id!=u.id:continue
			var c:Dictionary=cells[n]
			if int(c.flags)&255:continue
			var dh=c.height-cells[p].height
			if dh>u.rise or -dh>u.drop:continue
			var terrain=0 if int(c.flags)>>8 else int(c.terrain)
			var cost=int(u.costs[terrain])
			var total=int(best[p])+cost
			if cost>=99 or total>budget or total>=best.get(n,99999):continue
			best[n]=total;previous[n]=p;queue.append(n)
	return {"costs":best,"previous":previous}
func can_attack(a:Dictionary,b:Dictionary,from:Vector2i=Vector2i(-99,-99)) -> bool:
	if int(a.get("state",0)) in [3,4,5,8]:return false
	if a.hp<=0 or b.hp<=0 or magic_rules.same(a,b) or b.team=="npc":return false
	if from.x==-99:from=pos(a)
	var dist=distance(from,pos(b))
	if dist<1 or dist>a.reach:return false
	if a.reach>1 and from.x!=b.x and from.y!=b.y:return false
	return abs(cells[from].height-cells[pos(b)].height)<=4
# Display-only forecast: where unit e could strike next turn (move cells x geometric reach).
# Mirrors paths()/can_attack() geometry and height limits; it does not consume RNG or decide AI.
func unit_threat(e:Dictionary) -> Dictionary:
	var moves:Dictionary=paths(e).costs
	var attack:={}
	if int(e.get("state",0)) in [3,4,5,8] or e.hp<=0:return {"moves":moves,"attack":attack}
	var reach=int(e.reach)
	for from in moves:
		for dx in range(-reach,reach+1):
			for dy in range(-reach,reach+1):
				var d=absi(dx)+absi(dy)
				if d<1 or d>reach or (reach>1 and dx!=0 and dy!=0):continue
				var c:Vector2i=from+Vector2i(dx,dy)
				if not cells.has(c) or absi(int(cells[from].height)-int(cells[c].height))>4:continue
				attack[c]=true
	return {"moves":moves,"attack":attack}
func threat_cells(team:String="red") -> Dictionary:
	var result:={}
	for e in living(team):
		for c in unit_threat(e).attack:result[c]=int(result.get(c,0))+1
	return result
func damage(a:Dictionary,b:Dictionary,from:Vector2i=Vector2i(-99,-99),critical:bool=false) -> int:
	if from.x==-99:from=pos(a)
	var direction=face(from,pos(b))
	var bonus=25 if direction==int(b.direction) else (0 if direction==(int(b.direction)^3) else 15)
	var rate=100+bonus+2*int(cells[from].height-cells[pos(b)].height)+(80 if critical else 0)
	return maxi(1,int(maxi(1,int(magic_rules.stat(a,"atk")-magic_rules.stat(b,"defense")))*rate/100.0))
func move(u:Dictionary,destination:Vector2i) -> Array:
	var origin=pos(u)
	if u.hp<=0 or u.moved or u.waited or destination==origin:return []
	var previous:Dictionary=paths(u).previous
	if not previous.has(destination):return []
	var path=[]
	var p=destination
	while p!=origin:path.push_front(p);p=previous[p]
	checkpoint()
	u.direction=face(path[-2] if path.size()>1 else origin,destination)
	u.x=destination.x;u.y=destination.y;u.moved=true
	note("%s 이동"%u.name)
	return path
func projectile_plan(a:Dictionary,b:Dictionary) -> Dictionary:
	var actors:Dictionary={}
	for u in living():
		if u.get("prop",false):continue
		var seq:Dictionary=projectile_animations.sequence(int(u.classId),"idle",int(u.direction))
		var height=int(seq.frames[0].get("sourceHeight",seq.frames[0].region[3])) if not seq.is_empty() else 44
		actors[pos(u)]={"id":int(u.id),"height":int(float(projectile_heights.get(u.id,height))*.7),"state":int(u.get("state",0))}
	return projectile_rules.collision_plan(pos(a),pos(b),cells,actors,int(a.id))
func flush_experience():
	var deferred=defer_experience;defer_experience=false
	for id in pending_experience:
		var actor=by_id(int(id))
		if not actor.is_empty():add_experience(actor,int(pending_experience[id]))
	pending_experience.clear();defer_experience=deferred
func attack(a:Dictionary,b:Dictionary) -> bool:
	if a.acted or a.waited or not can_attack(a,b):return false
	checkpoint()
	last_projectile={}
	if int(a.reach)>1:
		last_projectile=projectile_plan(a,b)
		last_projectile.aim=pos(b)
		if int(last_projectile.hit_actor)==0:
			a.direction=face(pos(a),pos(b));a.acted=true;note("%s · 투사체 차단 또는 유효 대상 없음"%a.name);return true
		b=by_id(int(last_projectile.hit_actor))
	a.direction=face(pos(a),pos(b))
	if int(b.state)==3:b.state=0
	var charged=bool(a.get("charge",false))
	var critical=false if charged else roll_probability(a,b)
	var missed=false if charged or int(b.state) in [1,4,5,8] else roll_probability(b,a)
	var n=0 if missed else damage(a,b,Vector2i(-99,-99),critical)
	if a.get("charge",false):n*=3;a.charge=false
	if int(b.state)==3:b.state=0
	var actual=mini(int(b.hp),n)
	b.hp=maxi(0,int(b.hp)-n);a.acted=true
	if a.team=="blue":gain_experience(a,b,actual) if not missed else add_experience(a,7)
	note("%s → %s  %d 피해%s"%[a.name,b.name,n," · 격파" if b.hp==0 else (" · 빗나감" if missed else (" · 치명타" if critical else ""))])
	# Normal physical damage mutates only the defender. No invented auto-counter.
	postcombat_targets([b]);check_result()
	return true
func roll_probability(a:Dictionary,b:Dictionary) -> bool:
	var rate=3
	if int(b.get("state",0)) in [1,3,4,5,8]:rate*=3
	elif int(a.direction)==int(b.direction):rate*=2
	elif int(a.direction)!=(int(b.direction)^3):rate+=int(rate/2.0)
	# Agility buffs (spell 21 etc.) count, as they already do for damage and status rolls.
	rate=maxi(1,int(rate*magic_rules.stat(a,"agility")/maxf(1,magic_rules.stat(b,"agility"))))
	return random_percent()<rate
func gain_experience(a:Dictionary,b:Dictionary,actual:int):
	var value=int(float(b.reward)*actual/b.max)
	if b.hp==0:value+=int(b.reward)
	if int(b.characterId)!=10:value*=2
	value=maxi(1,int(value*maxi(10,100+20*(int(b.level)-int(a.level)))/100.0))
	add_experience(a,value)
func add_experience(a:Dictionary,value:int):
	if defer_experience:
		pending_experience[int(a.id)]=int(pending_experience.get(int(a.id),0))+value;return
	a.exp=mini(9899,int(a.exp)+value)
	while a.exp>=a.level*100 and a.level<99:
		a.level+=1
		var previous:Array=a.baseStats.duplicate()
		for i in range(a.baseStats.size()):
			var probe=int(a.baseStats[i])+int(a.growth[i])+original_random(3)-1
			if probe<=999:a.baseStats[i]=int(a.baseStats[i])+int(a.growth[i])+original_random(3)-1
			else:a.baseStats[i]=999
		a.max=int(a.baseStats[0]);a.atk+=int(a.baseStats[2])-int(previous[2]);a.defense+=int(a.baseStats[3])-int(previous[3]);a.agility+=int(a.baseStats[6])-int(previous[6])
		hydrate_magic(a)
		# Award growth without undoing a spell's self-sacrifice.
		if a.hp>0:
			a.hp=a.max
			a.mp=a.max_mp
		note("%s 레벨 %d!"%[a.name,a.level])
func wait_unit(u:Dictionary):
	if u.hp<=0:return
	checkpoint();u.waited=true;u.moved=true;u.acted=true
	note("%s 대기"%u.name)
func postcombat_targets(targets:Array):
	if stage_no!=7 or event_flags.get("retreat14",false):return
	for target in targets:
		if int(target.characterId)==14 and target.team!="blue" and (target.hp<=0 or int(event_flags.get("battle14",0))>=5):
			event_flags.pending_after14=true;return
# Original beatNN/battleNN for chapters without a dedicated handler above, from the decoded flow
# (local_private/analysis/2026-11-24/08_전투이벤트_승패조건_해독.txt §2.6, §3.2):
# [boss characterId, effect, has a battleNN first-encounter label]. "retreat" = FF00/6 (remaining generic
# units id 10 or > 30 leave), "cannons" = FF00/43 (Terra Cannons 26 and 27 drop to 0 HP).
const BOSS_EVENTS:={9:[15,"retreat",true],10:[99,"retreat",true],11:[99,"retreat",true],13:[16,"retreat",true],16:[17,"retreat",true],20:[15,"retreat",true],21:[17,"retreat",true],22:[16,"retreat",true],23:[14,"retreat",true],24:[13,"retreat",true],25:[25,"cannons",false]}
# Defeat (43c6e8 state 8): no party unit left that is alive and not in state 1/3/4/5/8
# (down, sleep, petrify, freeze, paralysis). Poison/silence/charm/hidden units keep the battle going.
const DISABLING_STATES:=[1,3,4,5,8]
func party_defeated() -> bool:
	for u in units:
		if u.team=="blue" and not u.get("prop",false) and int(u.hp)>0 and int(u.get("state",0)) not in DISABLING_STATES:return false
	return true
# User-authored defeat rules (campaign-additions) take over a chapter's boss handling.
func boss_rule() -> Array:
	if authored_triggers.any(func(rule):return str(rule.get("when",""))=="defeat"):return []
	return BOSS_EVENTS.get(stage_no,[])
func boss_label(rule:Array) -> String:return "beat%02d"%int(rule[0])
func retreat_generic_enemies():
	for enemy in living("red"):
		if int(enemy.characterId)==10 or int(enemy.characterId)>30:enemy.hp=0
func pending_boss_event() -> Dictionary:
	var authored := pending_authored_defeat()
	if not authored.is_empty():
		return authored
	if stage_no==8 and event_flags.get("pending_beat09",false):return {"chapter":8,"section":"beat09","actor":9}
	if stage_no==7 and event_flags.get("pending_after14",false):return {"chapter":7,"section":"after14a","actor":14,"scene":true}
	if stage_no==6 and event_flags.get("pending_beat09",false):return {"chapter":6,"section":"beat99","actor":99,"cause":"beat09"}
	if stage_no in [3,4,6] and event_flags.get("pending_beat99",false):return {"chapter":stage_no,"section":"beat99","actor":99}
	var rule:=boss_rule()
	if not rule.is_empty() and event_flags.get("pending_"+boss_label(rule),false):
		return {"chapter":stage_no,"section":boss_label(rule),"actor":int(rule[0]),"boss_rule":true}
	return {}
func prepare_boss_event():
	if not pending_authored_defeat().is_empty():
		return
	if stage_no==6 and event_flags.get("pending_beat09",false):
		for actor in units:
			if int(actor.characterId)==99:actor.hp=0;actor.hidden=true
func finish_boss_event():
	var pending := pending_boss_event()
	if pending.is_empty():return
	if pending.has("key"):
		event_flags[pending.key] = true
		check_result()
		return
	if pending.get("boss_rule",false):
		var rule:=boss_rule();var label:=boss_label(rule)
		event_flags.erase("pending_"+label);event_flags[label]=true
		if str(rule[1])=="cannons":
			for actor in units:
				if int(actor.characterId) in [26,27]:actor.hp=0
			note("보스 격파 · 테라캐논 정지")
		else:
			retreat_generic_enemies();note("보스 격파 · 남은 일반 적 퇴각")
		check_result();return
	if stage_no==8:
		event_flags.erase("pending_beat09");event_flags.beat09=true
		retreat_generic_enemies();note("T.T. 격파 · 남은 일반 적 퇴장");check_result();return
	if stage_no==7:
		event_flags.erase("pending_after14");event_flags.retreat14=true
		for actor in units:
			if int(actor.characterId)==14:actor.hp=0;actor.hidden=true
		note("발가 퇴장 · 숲의 전투 종료");check_result();return
	event_flags.erase("pending_beat99");event_flags.beat99=true
	if stage_no==6:
		event_flags.erase("pending_beat09");event_flags.beat09=true
		for actor in units:
			if int(actor.characterId)==9:actor.hp=0;actor.state=1
	for enemy in living("red"):
		if int(enemy.characterId)==10 or int(enemy.characterId)>30:enemy.hp=0
	note("보스 격파 이벤트 · 남은 일반 적 퇴장")
	check_result()
func check_result():
	if not pending_authored_defeat().is_empty():
		return
	if stage_no==8 and not event_flags.get("beat09",false):
		for actor in units:
			if int(actor.characterId)==9 and actor.hp<=0:event_flags.pending_beat09=true;return
	if stage_no==7 and not event_flags.get("retreat14",false):
		for actor in units:
			if int(actor.characterId)==14 and actor.hp<=0:event_flags.pending_after14=true
		if event_flags.get("pending_after14",false):return
	if stage_no==6 and not event_flags.get("beat99",false):
		for actor in units:
			if int(actor.characterId)==9 and actor.hp<=0:event_flags.pending_beat09=true;return
	if stage_no in [3,4,6] and not event_flags.get("beat99",false):
		for actor in units:
			if int(actor.characterId)==99 and actor.hp<=0:
				event_flags.pending_beat99=true;return
	var rule:=boss_rule()
	if not rule.is_empty() and not event_flags.get(boss_label(rule),false):
		for actor in units:
			if int(actor.characterId)==int(rule[0]) and actor.team!="blue" and actor.hp<=0:
				event_flags["pending_"+boss_label(rule)]=true;return
	if stage_no==2:
		for u in units:
			if int(u.characterId)==9 and u.hp<=0 and not event_flags.get("beat09",false):
				event_flags.beat09=true
				for enemy in living("red"):
					if int(enemy.characterId)==10 or int(enemy.characterId)>30:enemy.hp=0
				note("T.T. 격파 · 남은 일반 적 퇴장")
	# Original order: defeat is judged before victory.
	if party_defeated():result="defeat"
	elif living("red").is_empty():result="victory"
	if result!="":note("전투 승리!" if result=="victory" else "전투 패배 · 다시 도전할 수 있습니다.")
func begin_enemy():
	history.clear();phase="red"
	for u in living("red"):u.moved=false;u.acted=false;u.waited=false
	magic_rules.begin_phase("red")
	note("%d턴 · 적군 차례"%round_no)
func begin_player():
	if result!="":return
	round_no+=1;phase="blue";history.clear()
	for u in living("blue"):u.moved=false;u.acted=false;u.waited=false
	magic_rules.begin_phase("blue")
	note("%d턴 · 아군 차례"%round_no)
func ai_plan(u:Dictionary) -> Dictionary:
	var foes=living().filter(func(t):return t.team!="npc" and not magic_rules.same(u,t))
	if foes.is_empty():return {}
	var candidates=paths(u).costs if not u.moved else {pos(u):0}
	var mode=(5 if u.acted else int(u.originalTeam)) if u.team=="red" else 4
	var best={"score":-99999.0,"destination":pos(u),"target":-1,"distance":999}
	# Port of the first-stage physical subset of 436e98: nearest enemy,
	# AI 2 stationary bonus, AI 6 doubled pursuit and 40 attack score,
	# rear/side 8/4. Spell/escape/status scorer is deliberately excluded.
	var positions=candidates.keys().filter(func(p):return absi(p.x-u.x)<=10 and absi(p.y-u.y)<=10)
	positions.sort_custom(func(a,b):return a.y<b.y or (a.y==b.y and a.x<b.x))
	for p in positions:
		var nearest=999
		for t in foes:nearest=mini(nearest,distance(p,pos(t)))
		var terrain_values=[0,10,15,20,40,15,20,10]
		var base=int(terrain_values[int(cells[p].terrain)]/(5.0 if mode==5 else 10.0))
		var nearby=0
		if mode!=6:
			for t in foes:
				if distance(p,pos(t))<=4:
					base-=int(nearby*3/2.0);nearby+=1
		if mode==5:base+=nearest
		elif nearby==0:base-=nearest*(2 if mode==6 else 1)-4
		if mode==2 and p==pos(u):base+=10
		if mode==5 and p==pos(u) and nearby==0:base+=10
		var target=-1
		var attack_score=0
		if not u.acted:
			for t in foes:
				if can_attack(u,t,p):
					var d=face(p,pos(t))
					var orientation=8 if d==int(t.direction) else (0 if d==(int(t.direction)^3) else 4)
					var value=(40 if mode==6 else 20)+(10 if mode==2 and p==pos(u) else 0)+orientation
					if value>attack_score:attack_score=value;target=t.id
		var score=base+attack_score
		var travel=distance(pos(u),p)
		if score>best.score or (score==best.score and travel<best.distance):
			best={"score":score,"destination":p,"target":target,"distance":travel}
	return best
func snapshot() -> Dictionary:
	return {"version":10,"start_party":start_party.duplicate(true),"events":event_flags.duplicate(true),"stage":stage_no,"rng":rng_state,"rng_words":rng_words.duplicate(),"units":units.duplicate(true),"round":round_no,"phase":phase,"result":result,"log":log_lines.duplicate()}
func checkpoint():
	if phase=="blue":history.append(staged_checkpoint if not staged_checkpoint.is_empty() else snapshot())
	staged_checkpoint={}
# Encounter dialogue counters move before attack()/cast() take their undo point; stage the undo
# point first so undoing the action also undoes the counter (no farming battle14 via undo).
func stage_checkpoint():
	staged_checkpoint=snapshot() if phase=="blue" else {}
func discard_staged_checkpoint():staged_checkpoint={}
func restore(s:Dictionary):
	clear_action_state()
	event_flags=s.get("events",{}).duplicate(true)
	rng_state=int(s.get("rng",1729))
	rng_words=s.get("rng_words",[167,19960,5150]).map(func(v):return int(v))
	units=s.units.duplicate(true)
	for u in units:
		u.x=int(u.x);u.y=int(u.y);u.id=int(u.id);u.direction=int(u.direction);hydrate_magic(u)
	round_no=int(s.round);phase=s.phase;result=s.result;log_lines.assign(s.log)
	if s.has("start_party"):start_party=s.start_party.duplicate(true)
func undo() -> bool:
	if phase!="blue" or history.is_empty():return false
	restore(history.pop_back());return true
func save_game() -> bool:
	if phase!="blue":return false
	var f=FileAccess.open(save_path,FileAccess.WRITE)
	if f==null:return false
	var data=snapshot();data.saved_at=int(Time.get_unix_time_from_system())
	f.store_string(JSON.stringify(data));note("저장했습니다.");return true
func load_game() -> bool:
	if not FileAccess.file_exists(save_path):return false
	var s=JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not s is Dictionary or int(s.get("version",0)) not in [5,6,7,8,9,10] or s.get("phase")!="blue":return false
	if not s.get("units") is Array or not s.get("log") is Array or not s.has("round") or not s.has("result"):
		return false
	if not use_stage(int(s.get("stage",1))):
		return false
	restore(s);history.clear();note("저장한 전투를 불러왔습니다.");return true

# MAGIC.DAT is 54 bytes; 0x42bce5 checks character bit, then required level.
func hydrate_magic(u:Dictionary,reset:bool=false):
	var base:Array=u.get("baseStats",[u.max,0,u.atk,u.defense,0,0,u.agility])
	u.max_mp=int(base[1]);u.wisdom=int(base[4]);u.magic_defense=int(base[5])
	var gear_stats:Dictionary=combat_stats.get(str(int(u.classId)),{}).get("gear",{})
	for item in u.get("equipment",[]):
		var stats:Array=gear_stats.get(str(int(item.id)),[0,0,0,0,0,0])
		u.wisdom+=int(stats[2]);u.magic_defense+=int(stats[3])
	if reset or not u.has("mp"):u.mp=int(u.max_mp/2.0)
	if reset or not u.has("buffs"):u.buffs={}
	if reset or not u.has("status_power"):u.status_power=100 if int(u.state)>1 else 0
	if reset or not u.has("charge"):u.charge=false

func learned_magic(u:Dictionary) -> Array:
	var found:Array=[]
	var assigned: Variant = assigned_magic(u)
	if assigned != null:
		if u.team != "blue":
			return assigned
		return assigned.filter(func(spell): return int(spell.level) <= int(u.level))
	if u.team!="blue":
		var slots:Array=combat_stats.get(str(int(u.classId)),{}).get("enemyMagic",[])
		for index in range(slots.size()):
			if int(slots[index])>0:
				var spell:Dictionary=magic[int(slots[index])].duplicate();spell.ai_slot=index;found.append(spell)
		return found
	return player_magic_options(u).filter(func(spell): return int(spell.level) <= int(u.level))

func player_magic_options(u: Dictionary) -> Array:
	var assigned: Variant = assigned_magic(u)
	if assigned != null:
		return assigned
	var options: Array = []
	for spell in magic:
		if int(spell.level)>0 and (int(spell.mask)&(1<<posmod(int(u.characterId)-1,32)))!=0:
			options.append(spell)
	return options

func assigned_magic(u: Dictionary) -> Variant:
	var ids: Variant = campaign_additions.spell_ids(stage_no, int(u.id))
	if ids == null:
		return null
	var options: Array = []
	for id in ids:
		if id >= magic.size() or not magic[id] is Dictionary:
			continue
		var spell: Dictionary = magic[id].duplicate()
		if int(spell.get("id", 0)) != id or not supported_magic(spell):
			continue
		spell.ai_slot = options.size()
		options.append(spell)
	return options if ids.is_empty() or not options.is_empty() else null
func supported_magic(spell:Dictionary) -> bool:return magic_rules.available(spell)
func can_cast(a:Dictionary,b:Dictionary,spell:Dictionary,from:Vector2i=Vector2i(-99,-99)) -> bool:
	return magic_rules.can_cast(a,b,spell,pos(a) if from.x==-99 else from)
func spell_amount(a:Dictionary,b:Dictionary,spell:Dictionary) -> int:return magic_rules.amount(a,b,spell)
func cast_magic(a:Dictionary,b:Dictionary,spell:Dictionary) -> bool:return magic_rules.cast(a,b,spell)
func magic_targets(a:Dictionary,b:Dictionary,spell:Dictionary,from:Vector2i=Vector2i(-99,-99)) -> Array:
	return magic_rules.targets(a,b,spell,pos(a) if from.x==-99 else from)
func magic_anchor(p:Vector2i,spell:Dictionary,a:Dictionary) -> Dictionary:
	for u in units:
		if pos(u)==p and (u.hp<=0 if int(spell.id) in [41,64] else u.hp>0) and not u.get("prop",false):return u
	return {"id":-1,"characterId":0,"x":p.x,"y":p.y,"team":a.team if int(spell.target)==1 else ("red" if a.team=="blue" else "blue"),"name":"범위 중심","hp":1,"max":1,"classId":0,"wisdom":0,"magic_defense":0,"direction":0}
# Integer recurrence and executable .data initial values from 0x41478d.
func original_random(modulus:int=100) -> int:
	if trace_rng:rng_trace.append({"modulus":modulus,"before":rng_words.duplicate()})
	var divisors=[177,176,178];var multipliers=[171,172,170];var subtractors=[2,35,63];var periods=[30269,30307,30323]
	for i in range(3):
		var value=int(rng_words[i])
		value=int(multipliers[i])*(value%int(divisors[i]))-int(subtractors[i])*int(value/float(divisors[i]))
		if value<0:value+=int(periods[i])
		rng_words[i]=value
	var total=int(rng_words[0])+int(rng_words[1])+int(rng_words[2])
	return total%modulus if modulus>0 else total
func random_percent() -> int:return original_random(100)

func authored_engagements(actor: Dictionary, targets: Array) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	for rule in authored_triggers:
		if rule.when != "engagement" or event_flags.has(rule.key):
			continue
		for target in targets:
			if target.hp <= 0 or actor.hp <= 0 or magic_rules.same(actor, target):
				continue
			var enemy: Dictionary = target if actor.team == "blue" and target.team == "red" else {}
			if actor.team == "red" and target.team == "blue":
				enemy = actor
			if not enemy.is_empty() and int(enemy.id) == rule.actor:
				event_flags[rule.key] = true
				events.append(rule)
				break
	return events

func pending_authored_defeat() -> Dictionary:
	for rule in authored_triggers:
		if rule.when != "defeat" or event_flags.has(rule.key):
			continue
		var target := by_id(rule.actor)
		if not target.is_empty() and target.team == "red" and target.hp <= 0:
			return rule
	return {}

func precombat_event(a:Dictionary,targets:Array) -> Dictionary:
	if stage_no in [2,8]:
		return {"chapter":stage_no,"section":"battle09a","actor":9} if tt_encounter_for_targets(a,targets) else {}
	if stage_no==7 and not event_flags.get("retreat14",false):
		for target in targets:
			if target.team=="npc" or a.team=="npc" or magic_rules.same(a,target):continue
			var speaker=a if target.team=="blue" else target
			if int(speaker.characterId)==14:
				var count=int(event_flags.get("battle14",0))+1;event_flags.battle14=count
				return {"chapter":7,"section":"battle14a","actor":14} if count==1 else {}
		return {}
	var rule:=boss_rule()
	if not rule.is_empty():
		var key:="battle%02d"%int(rule[0])
		if not bool(rule[2]) or int(event_flags.get(key,0))>=1:return {}
		for target in targets:
			if target.team=="npc" or a.team=="npc" or magic_rules.same(a,target):continue
			var speaker=a if target.team=="blue" else target
			if int(speaker.characterId)==int(rule[0]):
				event_flags[key]=1
				return {"chapter":stage_no,"section":key+"a","actor":int(rule[0])}
		return {}
	if stage_no not in [3,4,6] or int(event_flags.get("battle99",0))>=1:return {}
	for target in targets:
		if target.team=="npc" or a.team=="npc" or magic_rules.same(a,target):continue
		var speaker=a if target.team=="blue" else target
		if int(speaker.characterId)==99:
			event_flags.battle99=1
			return {"chapter":stage_no,"section":"battle99a","actor":99}
	return {}
func tt_pair(a:Dictionary,b:Dictionary) -> bool:
	return stage_no in [2,8] and not magic_rules.same(a,b) and ((int(a.characterId)==9 and b.team=="blue" and int(b.characterId)!=10) or (int(b.characterId)==9 and a.team=="blue" and int(a.characterId)!=10))
func tt_encounter_for_targets(a:Dictionary,targets:Array) -> bool:
	for target in targets:
		if tt_pair(a,target):return tt_encounter(a,target)
	return false
func tt_encounter(a:Dictionary,b:Dictionary) -> bool:
	if not tt_pair(a,b):return false
	var count=int(event_flags.get("battle09",0))+1;event_flags.battle09=count
	return count==1
func ai_magic(u:Dictionary) -> Dictionary:
	if u.hp<=0 or u.acted or u.waited:return {}
	var best:Dictionary={};var best_score=0
	var candidates=paths(u).costs if not u.moved else {pos(u):0}
	var positions=candidates.keys().filter(func(p):return absi(p.x-u.x)<=10 and absi(p.y-u.y)<=10);positions.sort_custom(func(a,b):return a.y<b.y or (a.y==b.y and a.x<b.x))
	var learned=learned_magic(u)
	for p in positions:
		for slot in range(learned.size()):
			var spell:Dictionary=learned[slot]
			if not supported_magic(spell) or int(spell.id)==31:continue
			var centers:Dictionary={}
			if int(spell.shape) in [3,4]:centers[p]=true
			else:
				for target in units:
					if target.get("prop",false):continue
					var center=pos(target);centers[center]=true
					if int(spell.shape)==1:
						var radius=magic_rules.radius(u,spell)
						for dx in range(-radius,radius+1):
							for dy in range(-radius,radius+1):
								if absi(dx)+absi(dy)<=radius and cells.has(center+Vector2i(dx,dy)):centers[center+Vector2i(dx,dy)]=true
			var ordered=centers.keys();ordered.sort_custom(func(a,b):return a.y<b.y or (a.y==b.y and a.x<b.x))
			for center in ordered:
				var anchor=magic_anchor(center,spell,u)
				if not can_cast(u,anchor,spell,p):continue
				var score=magic_rules.score(u,anchor,spell,p)-int(spell.get("ai_slot",slot))*10
				if score<=0:continue
				score+=ai_position_score(u,p)
				if p==pos(u) and score>0:score+=5
				if score>best_score or (score==best_score and not best.is_empty() and distance(pos(u),p)<distance(pos(u),best.destination)):
					best_score=score;best={"spell":spell,"target":anchor.id,"center":center,"destination":p,"score":score}
	return best

func ai_position_score(u:Dictionary,p:Vector2i) -> int:
	var foes=living().filter(func(t):return t.team!="npc" and not magic_rules.same(u,t))
	var mode=int(u.originalTeam);var nearest=999;var nearby=0
	var terrain_values=[0,10,15,20,40,15,20,10]
	var base=int(terrain_values[int(cells[p].terrain)]/10.0)
	for t in foes:
		nearest=mini(nearest,distance(p,pos(t)))
		if mode!=6 and distance(p,pos(t))<=4:base-=int(nearby*3/2.0);nearby+=1
	if nearby==0:base-=nearest*(2 if mode==6 else 1)-4
	if mode==2 and p==pos(u):base+=10
	return base

# 438780 scans y then x; replace on higher score or shorter Manhattan distance.
# Equal score, distance and destination keep the first action (physical first).
func better_ai_plan(candidate:Dictionary,current:Dictionary,origin:Vector2i) -> bool:
	if candidate.is_empty():return false
	if current.is_empty():return true
	if int(candidate.score)!=int(current.score):return int(candidate.score)>int(current.score)
	var cd=distance(origin,candidate.destination);var bd=distance(origin,current.destination)
	if cd!=bd:return cd<bd
	if candidate.destination.y!=current.destination.y:return candidate.destination.y<current.destination.y
	if candidate.destination.x!=current.destination.x:return candidate.destination.x<current.destination.x
	return false
func choose_ai_plan(u:Dictionary) -> Dictionary:
	var physical=ai_plan(u);var magical=ai_magic(u)
	return magical if better_ai_plan(magical,physical,pos(u)) else physical
# Save slots. Slot 1 keeps the legacy file (save_path) so existing saves stay loadable.
const SAVE_SLOTS:=5
func slot_path(slot:int,base:String="") -> String:
	if base.is_empty():base=save_path
	return base if slot<=1 else base.get_basename()+"-slot%d.json"%slot
func slot_summary(path:String) -> Dictionary:
	if not FileAccess.file_exists(path):return {}
	var parser=JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path))!=OK:return {"broken":true}
	var s=parser.data
	if not s is Dictionary or int(s.get("version",0)) not in [5,6,7,8,9,10] or s.get("phase")!="blue":return {"broken":true}
	var party:=[]
	for u in s.get("units",[]):
		if str(u.get("team",""))=="blue" and float(u.get("hp",0))>0:party.append(str(u.get("name","")))
	return {"stage":int(s.get("stage",1)),"round":int(s.get("round",1)),"saved_at":int(s.get("saved_at",0)),"party":party}
