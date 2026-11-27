extends RefCounted
# Display-only geometry queries. Terrain is immutable between set_scene_map calls.
var board_key:=""
var movement:Dictionary={}
var threat:Dictionary={}
var threat_ready:=false
var path_builds:=0
var threat_builds:=0
func reset():
	board_key="";movement.clear();threat.clear();threat_ready=false
func prepare(battle) -> bool:
	var rows:Array=[]
	for u in battle.units:
		rows.append([u.id,u.x,u.y,u.hp>0,u.get("state",0),u.team,u.mov,u.reach,u.rise,u.drop,u.costs])
	var key=str(battle.stage_no)+str(battle.data.map.get("source",""))+str(battle.cells.size())+JSON.stringify(rows)
	if key==board_key:return false
	reset();board_key=key;return true
func paths(battle,unit:Dictionary) -> Dictionary:
	var id=int(unit.id)
	if not movement.has(id):movement[id]=battle.paths(unit);path_builds+=1
	return movement[id]
func threats(battle) -> Dictionary:
	if not threat_ready:threat=battle.threat_cells("red");threat_ready=true;threat_builds+=1
	return threat
