extends SceneTree
# Original boss-defeat victories (beatNN: FF00/6 retreat, FF00/43 cannons) and defeat rule (state 1/3/4/5/8).
const Battle=preload("res://battle.gd")
func _init():
	var b=Battle.new()
	var report:=[]
	for chapter in b.BOSS_EVENTS:
		assert(b.use_stage(chapter),"stage %d loads"%chapter)
		var rule:Array=b.BOSS_EVENTS[chapter];var boss_id=int(rule[0])
		var bosses=b.units.filter(func(u):return int(u.characterId)==boss_id and u.team!="blue")
		assert(not bosses.is_empty(),"chapter %d has boss %d"%[chapter,boss_id])
		var generic_before=b.living("red").filter(func(u):return int(u.characterId)==10 or int(u.characterId)>30).size()
		for boss in bosses:boss.hp=0
		b.check_result()
		assert(b.result=="","chapter %d: victory waits for the boss event"%chapter)
		var event=b.pending_boss_event();assert(event.get("boss_rule",false) and event.section==b.boss_label(rule),"chapter %d boss event"%chapter)
		b.finish_boss_event();assert(b.pending_boss_event().is_empty())
		if str(rule[1])=="cannons":
			assert(b.units.filter(func(u):return int(u.characterId) in [26,27] and u.hp>0).is_empty(),"chapter 25 cannons stop")
		else:
			assert(b.living("red").filter(func(u):return int(u.characterId)==10 or int(u.characterId)>30).is_empty(),"chapter %d generic units retreat"%chapter)
		assert((b.result=="victory")==b.living("red").is_empty(),"chapter %d victory iff no hostile left"%chapter)
		var flags=b.event_flags.duplicate();b.check_result();assert(b.event_flags==flags,"boss event fires once")
		report.append("%d:%s(%d→%s)"%[chapter,b.result if b.result!="" else "continue",generic_before,b.living("red").size()])
	# First-encounter taunt once per battle (chapter 9 Gant, battle15a).
	b.use_stage(9);var gant=b.units.filter(func(u):return int(u.characterId)==15)[0];var leon=b.by_id(1)
	var first=b.precombat_event(leon,[gant]);assert(first.get("section","")=="battle15a","chapter 9 first encounter")
	assert(b.precombat_event(leon,[gant]).is_empty(),"taunt only once")
	b.use_stage(25);assert(b.precombat_event(b.by_id(1),b.living("red")).is_empty(),"chapter 25 has no battle25 label")
	# Defeat: every ally disabled (sleep/petrify/freeze/paralysis/down) loses; poison or charm keeps going; Leon alone is not a condition.
	b.use_stage(1)
	for u in b.living("blue"):u.state=3
	b.check_result();assert(b.result=="defeat","all allies asleep is a defeat")
	b.use_stage(1);var allies=b.living("blue")
	for u in allies:u.state=4
	allies[1].state=2;b.check_result();assert(b.result=="","a poisoned ally keeps the battle going")
	allies[1].state=7;b.check_result();assert(b.result=="","a charmed ally keeps the battle going")
	b.use_stage(1);b.by_id(1).hp=0;b.check_result();assert(b.result=="","Leon falling alone is not a defeat")
	# Authored defeat rules take over a chapter's boss handling.
	b.use_stage(9);b.authored_triggers.assign([{"when":"defeat","key":"x","actor":1}]);assert(b.boss_rule().is_empty())
	print("BOSS_RULES_PASS "+" ".join(report)+"; defeat by disabled party; taunt once")
	quit()
