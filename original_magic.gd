extends RefCounted
# FS.exe: 43dd20 effect dispatch, 43a92c target geometry, 436e98 AI.
var owner_ref:WeakRef
var battle:
	get:return owner_ref.get_ref()
const CURES={2:5,10:2}
const BUFFS={3:"atk",21:"agility",33:"defense",44:"magic_defense"}
const STATES={5:8,51:8,23:6,24:3,28:6,52:7,88:7,11:5,12:5,72:5,78:5,84:5,34:2,73:2,85:2,53:3,74:8,79:8,82:8,86:8,89:8,50:4,75:4,87:4}
func _init(owner):owner_ref=weakref(owner)
func cost(spell:Dictionary) -> int:return absi(int(spell.cost))
func available(spell:Dictionary) -> bool:return int(spell.id)>0 and spell.name not in ["결번","없음"] and int(spell.id) not in [67,68,69,70]
func effective_team(u:Dictionary) -> String:
	if int(u.get("state",0))==7:return "red" if u.team=="blue" else "blue"
	return str(u.team)
# Original 42b4a9: hostility is decided by the two units' real teams and inverted only when the
# ACTOR (a) is charmed. Callers always pass (actor, target). A charmed target keeps its real side.
func same(a:Dictionary,b:Dictionary) -> bool:return effective_team(a)==str(b.team)
func permitted(a:Dictionary,b:Dictionary,spell:Dictionary) -> bool:
	if b.team=="npc" or b.get("prop",false):return false
	var revive=int(spell.id) in [41,64]
	if (b.hp<=0)!=revive:return false
	return int(spell.target)==2 or (same(a,b)==(int(spell.target)==1))
func radius(a:Dictionary,spell:Dictionary) -> int:
	return mini(2,maxi(0,int((int(a.level)-int(spell.level))/10.0)))
func in_shape(a:Dictionary,center:Vector2i,p:Vector2i,spell:Dictionary,from:Vector2i) -> bool:
	var shape=int(spell.shape)
	var direction=battle.face(from,center) if from!=center else int(a.direction)
	if shape in [3,4,5]:center=from
	var distance=battle.distance(center,p);var include=false
	match shape:
		0:include=p==center
		1:include=distance<=radius(a,spell)
		2:
			var d=p-from
			var forward=battle.DIRS[direction]
			include=(d.x==0 if forward.x==0 else d.y==0) and (d.x*forward.x+d.y*forward.y)>=int(spell.minimum) and (d.x*forward.x+d.y*forward.y)<=int(spell.reach)
			if include and int(spell.id)==60:
				for step in range(1,distance+1):
					var q=from+forward*step
					if not battle.cells.has(q) or battle.cells[q].height!=battle.cells[from].height or int(battle.cells[q].flags)>>8==0:include=false;break
		3:include=distance>=int(spell.minimum) and distance<=int(spell.reach)
		4:include=true
		5:
			var d=p-from;var forward=battle.DIRS[direction]
			include=(d.x==0 if forward.x==0 else d.y==0) and distance>=int(spell.minimum) and distance<=int(spell.reach)
	return include
func affected_cells(a:Dictionary,center:Vector2i,spell:Dictionary,from:Vector2i) -> Array:
	return battle.cells.keys().filter(func(p):return in_shape(a,center,p,spell,from))
func targets(a:Dictionary,b:Dictionary,spell:Dictionary,from:Vector2i) -> Array:
	return battle.units.filter(func(u):return permitted(a,u,spell) and (int(spell.id)!=35 or int(u.costs[0])==99) and in_shape(a,battle.pos(b),battle.pos(u),spell,from))
func aim_cell_allowed(from: Vector2i, center: Vector2i, spell: Dictionary) -> bool:
	if not battle.cells.has(center):
		return false
	var shape := int(spell.shape)
	if shape in [3, 4, 5]:
		return shape != 5 or from != center
	if (int(battle.cells[center].flags) & 255) != 0:
		return false
	var distance: int = battle.distance(from, center)
	if distance < int(spell.minimum) or distance > int(spell.reach):
		return false
	return shape != 2 or from.x == center.x or from.y == center.y

func can_cast(a:Dictionary,b:Dictionary,spell:Dictionary,from:Vector2i) -> bool:
	if a.is_empty() or b.is_empty() or a.hp<=0 or a.acted or a.waited or not available(spell):return false
	if int(a.get("state",0)) in [1,3,4,5,8] or (int(a.get("state",0))==6 and int(spell.cost)>0):return false
	if int(a.mp)<cost(spell) or not battle.learned_magic(a).any(func(s):return int(s.id)==int(spell.id)):return false
	return aim_cell_allowed(from, battle.pos(b), spell) and not targets(a,b,spell,from).is_empty()
func affinity(u:Dictionary,channel:int) -> int:
	var record:Dictionary=battle.combat_stats.get(str(int(u.classId)),{})
	var value=int(record.get("elements",[0,0,0])[channel])
	for item in u.get("equipment",[]):value+=int(record.get("itemElements",{}).get(str(int(item.id)),[0,0,0])[channel])
	return value
func amount(a:Dictionary,b:Dictionary,spell:Dictionary) -> int:
	var id=int(spell.id)
	if CURES.has(id) or BUFFS.has(id) or id in [13,23,24,25,28,31,44,45,50,52,63,75,87,88]:return 0
	if id in [22,32,40]:return mini(int(b.max-b.hp),stat(a,"wisdom"))
	if id in [41,64]:return mini(int(b.max),int(stat(a,"wisdom")/2.0))
	if id==47:return int(b.max-b.hp)
	var magical=int(spell.cost)>0
	var attack=stat(a,"wisdom") if magical else stat(a,"atk")
	var defense=stat(b,"magic_defense") if magical else stat(b,"defense")
	# 440b07 selects the first nonzero spell element, then 440b51 adds its magnitude.
	var power=0
	for element in spell.elements:
		if int(element)!=0:power=absi(int(element));break
	var value=maxi(1,attack+power-defense)
	var selected=-1;var difference=-1
	var own:Array=battle.combat_stats.get(str(int(a.classId)),{}).get("elements",[0,0,0])
	for i in range(3):
		var aa=affinity(a,i);var bb=affinity(b,i)
		if aa==0 or bb==0:continue
		if signi(aa)!=signi(int(own[i])) and signi(aa)!=signi(int(spell.elements[i])):continue
		if absi(aa-bb)>difference:difference=absi(aa-bb);selected=i
	if selected>=0:
		var aa=affinity(a,selected);var bb=affinity(b,selected)
		var rate=100-int((absi(bb)-absi(aa)+100)/4.0) if signi(aa)==signi(bb) else 100+int(absi(bb-aa)/2.0)
		value=maxi(1,int(value*rate/100.0))
	return value
func stat(u:Dictionary,key:String) -> int:return int(u.get(key,0))+int(u.get("buffs",{}).get(key,0))
func state_probability(a:Dictionary,b:Dictionary,spell:Dictionary) -> int:
	var channel=0 if int(spell.id) in [5,51,11,12,72,78,84] else 1 if int(spell.id) in [23,24,31,34,73,74,79,82,85,86,89] else 2
	var base=30+affinity(a,channel)-affinity(b,channel)
	if int(spell.id)==31:base=absi(affinity(a,1)-affinity(b,1))
	base=maxi(1,base)
	var state=int(b.get("state",0))
	if state in [1,3,4,5,8]:base*=3
	elif int(a.direction)==int(b.direction):base*=2
	elif int(a.direction)!=(int(b.direction)^3):base+=int(base/2.0)
	return maxi(1,int(base*maxi(1,stat(a,"wisdom")+stat(a,"agility"))/maxf(1,stat(b,"magic_defense")+stat(b,"agility"))))
func roll(rate:int) -> bool:return battle.random_percent()<rate
func clear_state(u:Dictionary):u.state=0;u.status_power=0
func cast(a:Dictionary,b:Dictionary,spell:Dictionary) -> bool:
	if not can_cast(a,b,spell,battle.pos(a)):return false
	var original_targets=targets(a,b,spell,battle.pos(a));battle.checkpoint()
	if battle.pos(a)!=battle.pos(b):a.direction=battle.face(battle.pos(a),battle.pos(b))
	a.mp-=cost(spell);a.acted=true
	var drain=0;var id=int(spell.id);var records:Array=[]
	for target in original_targets:
		var before=int(target.hp);var text="";var n=amount(a,target,spell)
		if CURES.has(id):
			if int(target.state)==int(CURES[id]):clear_state(target);text="상태 회복"
			else:text="효과 없음"
		elif id in [13,45]:
			var previous_state=state_name(target);var had_state=int(target.state)!=0
			clear_state(target);text="%s 해제"%previous_state if had_state else "해제할 상태 이상 없음"
		elif BUFFS.has(id):
			var key:String=BUFFS[id];var base=int(target[key])
			var previous=int(target.buffs.get(key,0))
			target.buffs[key]=mini(int(base/2.0),previous+int(base/10.0)+1)
			var label={"atk":"공격","agility":"민첩","defense":"방어","magic_defense":"마법 방어"}.get(key,"능력치")
			text="%s +%d"%[label,int(target.buffs[key])-previous]
		elif id==25:target.moved=false;target.acted=false;target.waited=false;text="다시 행동"
		elif id==63:target.charge=true;text="힘 모으기"
		elif id in [22,32,40,41,47,64]:
			target.hp=mini(int(target.max),maxi(0,int(target.hp))+n)
			if id in [41,47,64]:clear_state(target)
			text="%d 회복"%n
		else:
			if id in [1,9,71] and int(target.state)==5:clear_state(target)
			var status_only=id in [23,24,28,31,50,52,75,87,88]
			if not status_only:
				target.hp=maxi(0,int(target.hp)-n);drain+=before-int(target.hp)
				if a.team=="blue" and not same(a,target):battle.gain_experience(a,target,before-int(target.hp))
				text="%d 피해"%(before-int(target.hp))
			if STATES.has(id) and target.hp>0 and (target.team=="blue" or int(target.characterId)==10):
				if int(target.state) not in [1,3,4,5,8] or (id in [5,51] and int(target.state)==3):
					if id==28 or roll(state_probability(a,target,spell)):
						target.state=int(STATES[id]);target.status_power=100;text+=" · "+state_name(target)
			elif id==31 and target.hp>0 and int(target.state) not in [1,3,4,5,8] and roll(state_probability(a,target,spell)):target.direction=a.direction;text="방향 전환"
		if target.hp<=0:target.state=1
		records.append({"id":target.id,"before":before,"after":target.hp,"text":text})
		battle.note("%s · %s → %s  %s"%[a.name,spell.name,target.name,text])
	if id in [55,81]:a.hp=mini(int(a.max),int(a.hp)+drain)
	if id==64:a.hp=0;a.state=1
	if a.team=="blue" and int(spell.target)==1:battle.add_experience(a,1)
	battle.last_magic={"id":id,"targets":records,"center":[b.x,b.y],"fx_init":battle.effect_rules.initialize(battle,id,records.size(),original_targets.map(func(u):return battle.pos(u)))}
	battle.postcombat_targets(original_targets);battle.check_result();return true
func state_name(u:Dictionary) -> String:
	return {0:"정상",1:"전투 불능",2:"독",3:"수면",4:"석화",5:"동결",6:"침묵",7:"매혹",8:"마비"}.get(int(u.get("state",0)),"정상")
func begin_phase(team:String):
	for u in battle.living(team):
		var state=int(u.get("state",0))
		if state==2:
			var n=mini(int(u.hp),int(u.max/10.0)+1);u.hp-=n;battle.note("%s · 독 %d 피해"%[u.name,n])
			if u.hp<=0:u.state=1
		elif state in [3,5,6,7,8]:
			u.status_power=maxi(0,int(u.get("status_power",100))-(15 if state in [3,6] else 10))
			if battle.random_percent()>int(u.status_power):clear_state(u);battle.note(u.name+" · 상태 회복")
		if int(u.state) in [3,4,5,8]:u.moved=true;u.acted=true;u.waited=true
	battle.check_result()
func score(a:Dictionary,b:Dictionary,spell:Dictionary,from:Vector2i) -> int:
	var total=0;var id=int(spell.id)
	for t in targets(a,b,spell,from):
		if id in [22,32,40]:
			if t.hp<t.max:total+=int((t.max-t.hp)*100.0/t.max)+(1 if battle.pos(t)==battle.pos(b) else 0)
		elif id in [13,45]:total+={2:60,3:50,4:80,5:60,6:70,7:0,8:80}.get(int(t.state),0)
		elif id==41:total+=100
		elif id==47:total+=40 if t.hp<=0 else int((t.max-t.hp)*10.0/t.max)
		elif CURES.has(id):total+=60 if int(t.state)==int(CURES[id]) else 0
		elif BUFFS.has(id):total+=10 if int(t.buffs.get(BUFFS[id],0))<int(t[BUFFS[id]]/2.0) else 0
		elif same(a,t):
			if int(spell.target)!=1:total-=30
		else:total+=50 if int(a.originalTeam)==6 else 30
	return total
